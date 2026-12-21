# Padre, etapa 4: ossos e pesos. As pernas não têm osso: as botas ficam no chão e a batina esconde o resto.
import bpy, bmesh
from mathutils import Matrix, Vector

BONES = {  # nome: (pai, começo, fim)
    "raiz": (None, (0, 0, -1.0), (0, 0, -0.85)),
    "quadril": ("raiz", (0, 0.02, 0.18), (0, 0.02, 0.30)),
    "barriga": ("quadril", (0, 0.02, 0.30), (0, 0.02, 0.48)),
    "peito": ("barriga", (0, 0.02, 0.48), (0, 0.02, 0.76)),
    "cabeca": ("peito", (0.012, -0.01, 0.77), (0.012, -0.01, 1.06)),
    "braco.D": ("peito", (-0.20, 0.03, 0.62), (-0.30, 0.05, 0.28)),
    "antebraco.D": ("braco.D", (-0.30, 0.05, 0.28), (-0.345, -0.03, 0.06)),
    "mao.D": ("antebraco.D", (-0.345, -0.03, 0.06), (-0.368, -0.05, -0.078)),
    "estaca": ("mao.D", (-0.368, -0.05, -0.078), (-0.42, -0.30, -0.25)),
    "braco.E": ("peito", (0.22, 0.03, 0.62), (0.31, 0.05, 0.28)),
    "antebraco.E": ("braco.E", (0.31, 0.05, 0.28), (0.36, -0.06, 0.09)),
    "mao.E": ("antebraco.E", (0.36, -0.06, 0.09), (0.355, -0.10, -0.06)),
    "saia.F": ("quadril", (0, -0.15, 0.12), (0, -0.28, -0.75)),
    "saia.T": ("quadril", (0, 0.15, 0.12), (0, 0.30, -0.75)),
}
ANKLES = (Vector((-0.24, 0.09, 0)), Vector((0.26, 0.01, 0)))


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def along(p, a, b):
    """Quanto do trecho a-b já passou, e a distância até ele."""
    a, b = Vector(a), Vector(b)
    t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
    return t, (p - a.lerp(b, t)).length


body = bpy.data.objects["Padre"]
col = bpy.data.collections["Padre TDVR"]
for name in ("Padre ossos",):
    old = bpy.data.objects.get(name)
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
data = bpy.data.armatures.new("Padre ossos")
rig = bpy.data.objects.new("Padre ossos", data)
col.objects.link(rig)
rig.show_in_front = True
data.display_type = 'STICK'
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, (parent, head, tail) in BONES.items():
    b = data.edit_bones.new(name)
    b.head, b.tail = head, tail
    if parent:
        b.parent = data.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')

stake_group = body.vertex_groups["Estaca"].index
stake = {v.index for v in body.data.vertices if any(g.group == stake_group and g.weight > 0.5 for g in v.groups)}


def arm_of(p):
    """Lado do braço em que o vértice está, abaixo da capa, ou nada."""
    side = "D" if p.x < 0 else "E"
    if abs(p.x) < 0.2 or p.z > 0.42 or p.z < -0.17:
        return None
    # Por fora do corpo só existe a mão.
    if p.z > (-0.18 if side == "D" else -0.12) and abs(p.x) > (0.285 if side == "D" else 0.335) and p.z < 0.2:
        return side
    # As bolsas ficam encostadas por dentro: a folga para dentro do corpo é menor.
    best = 9.0
    for part, room in (("braco", 0.105), ("antebraco", 0.10), ("mao", 0.095)):
        _, a, b = BONES[part + "." + side]
        t, d = along(p, a, b)
        near = Vector(a).lerp(Vector(b), t)
        if abs(p.x) < abs(near.x):
            room *= 0.72
        best = min(best, d / room)
    return side if best < 1.0 else None


arms = {v.index: arm_of(v.co) for v in body.data.vertices if v.index not in stake}
# Tira pontos perdidos: segue a maioria dos vizinhos.
links = {i: [] for i in arms}
for e in body.data.edges:
    a, b = e.vertices
    if a in links and b in links:
        links[a].append(b)
        links[b].append(a)
for _ in range(4):
    new = dict(arms)
    for i, near in links.items():
        if len(near) < 3:
            continue
        votes = [arms[n] for n in near]
        top = max(set(votes), key=votes.count)
        if votes.count(top) > len(votes) * 0.6 and body.data.vertices[i].co.z < 0.38:
            new[i] = top
    arms = new

# Onde o braço está colado na bolsa ou na batina, a malha é cortada, para não esticar.
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
tag = bm.verts.layers.int.new("braco")
for i, side in arms.items():
    bm.verts[i][tag] = {None: 0, "D": 1, "E": 2}[side]
cut = []
for f in bm.faces:
    kinds = {v[tag] for v in f.verts}
    if len(kinds) > 1 and max(v.co.z for v in f.verts) < 0.36:
        votes = [v[tag] for v in f.verts]
        cut.append((f, max(set(votes), key=votes.count)))
side_of = {f: f.verts[0][tag] for f in bm.faces if len({v[tag] for v in f.verts}) == 1}
side_of.update(dict(cut))
edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.link_faces[0] in side_of and e.link_faces[1] in side_of
         and side_of[e.link_faces[0]] != side_of[e.link_faces[1]]]
bmesh.ops.split_edges(bm, edges=edges)
bm.verts.ensure_lookup_table()
for f, side in side_of.items():
    for v in f.verts:
        if all(side_of.get(g) == side for g in v.link_faces):
            v[tag] = side
arm_tag = [v[tag] for v in bm.verts]
bm.verts.index_update()
bm.to_mesh(body.data)
bm.free()
layer = body.data.attributes.get("braco")
if layer:
    body.data.attributes.remove(layer)


def torso(p):
    """Do quadril ao peito, com a saia pendurada no quadril."""
    w = {}
    head = smooth(0.755, 0.82, p.z) * (1.0 if abs(p.x) < 0.14 else 0.0)
    chest = smooth(0.38, 0.56, p.z)
    belly = smooth(0.20, 0.36, p.z) * (1 - chest)
    w["cabeca"] = head
    w["peito"] = chest * (1 - head)
    w["barriga"] = belly * (1 - head)
    rest = max(0.0, 1 - head - (chest + belly) * (1 - head))
    cloth = 1 - smooth(-0.75, 0.10, p.z)
    front = smooth(0.0, 0.14, abs(p.y))
    w["saia.F" if p.y < 0 else "saia.T"] = rest * cloth * front
    w["quadril"] = rest * (1 - cloth * front)
    return w


def weights(i, p):
    if i in stake_now:
        return {"estaca": 1.0}
    if p.z < -0.6:
        near = min((Vector((p.x, p.y, 0)) - a).length for a in ANKLES)
        if p.z < -0.8 or near < 0.1:
            fixed = 1 - smooth(-0.80, -0.62, p.z)
            w = {k: v * (1 - fixed) for k, v in torso(p).items()}
            w["raiz"] = fixed
            return w
    if arm_tag[i]:
        s = "." + ("D" if arm_tag[i] == 1 else "E")
        elbow = 1 - smooth(0.22, 0.34, p.z)
        wrist = 1 - smooth(0.02, 0.09, p.z)
        return {"braco" + s: 1 - elbow, "antebraco" + s: elbow * (1 - wrist), "mao" + s: elbow * wrist}
    # A capa e o ombro acompanham o braço aos poucos.
    if p.z > 0.34 and p.z < 0.76:
        s = ".D" if p.x < 0 else ".E"
        pull = smooth(0.13, 0.27, abs(p.x)) * smooth(0.34, 0.40, p.z)
        w = {k: v * (1 - pull) for k, v in torso(p).items()}
        w["braco" + s] = pull
        return w
    return torso(p)


stake_now = {v.index for v in body.data.vertices if any(g.group == stake_group and g.weight > 0.5 for g in v.groups)}
for name in BONES:
    g = body.vertex_groups.get(name)
    if g:
        body.vertex_groups.remove(g)
    body.vertex_groups.new(name=name)
for v in body.data.vertices:
    w = {k: x for k, x in weights(v.index, v.co).items() if x > 0.01}
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    total = sum(x for _, x in top)
    for k, x in top:
        body.vertex_groups[k].add([v.index], x / total, 'REPLACE')
body.vertex_groups.remove(body.vertex_groups["menos"])

for m in [m for m in body.modifiers if m.type == 'ARMATURE']:
    body.modifiers.remove(m)
mod = body.modifiers.new("Ossos", 'ARMATURE')
mod.object = rig
body.modifiers.move(len(body.modifiers) - 1, 0)
body.parent = rig
result = {"ossos": len(BONES), "bracos": [arm_tag.count(1), arm_tag.count(2)], "cortes": len(edges), "tris": len(body.data.polygons)}
