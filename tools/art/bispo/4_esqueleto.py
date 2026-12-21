# Bispo, etapa 4: ossos e pesos, na mesma ideia do Padre. O sino e a fita têm osso próprio, para balançar.
import bpy, bmesh, math
from mathutils import Vector

BONES = {  # nome: (pai, começo, fim)
    "raiz": (None, (0.03, 0.10, -0.95), (0.03, 0.10, -0.80)),
    "quadril": ("raiz", (0.06, 0.09, 0.10), (0.06, 0.09, 0.20)),
    "barriga": ("quadril", (0.06, 0.09, 0.20), (0.07, 0.09, 0.36)),
    "peito": ("barriga", (0.07, 0.09, 0.36), (0.077, 0.09, 0.62)),
    "cabeca": ("peito", (0.077, 0.08, 0.64), (0.077, 0.07, 0.92)),
    "braco.D": ("peito", (-0.13, 0.10, 0.48), (-0.205, 0.05, 0.215)),
    "antebraco.D": ("braco.D", (-0.205, 0.05, 0.215), (-0.275, -0.03, 0.09)),
    "mao.D": ("antebraco.D", (-0.275, -0.03, 0.09), (-0.292, -0.058, -0.012)),
    "sino": ("mao.D", (-0.292, -0.058, -0.012), (-0.25, -0.18, -0.42)),
    "fita": ("mao.D", (-0.335, -0.02, -0.02), (-0.40, 0.02, -0.65)),
    "braco.E": ("peito", (0.28, 0.12, 0.48), (0.345, 0.12, 0.19)),
    "antebraco.E": ("braco.E", (0.345, 0.12, 0.19), (0.357, 0.07, 0.01)),
    "mao.E": ("antebraco.E", (0.357, 0.07, 0.01), (0.352, 0.04, -0.11)),
    "saia.F": ("quadril", (0.05, -0.05, 0.08), (0.05, -0.12, -0.80)),
    "saia.T": ("quadril", (0.05, 0.22, 0.08), (0.05, 0.30, -0.75)),
}
# Folga em volta de cada trecho; as mangas são largas.
ROOM = {"D": (0.115, 0.115, 0.075), "E": (0.115, 0.105, 0.085)}
MIDDLE = 0.06


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def along(p, a, b):
    a, b = Vector(a), Vector(b)
    t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
    return t, (p - a.lerp(b, t)).length


body = bpy.data.objects["Bispo"]
col = bpy.data.collections["Bispo TDVR"]
old = bpy.data.objects.get("Bispo ossos")
if old:
    bpy.data.objects.remove(old, do_unlink=True)
data = bpy.data.armatures.new("Bispo ossos")
rig = bpy.data.objects.new("Bispo ossos", data)
col.objects.link(rig)
rig.show_in_front = True
data.display_type = 'STICK'
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, (parent, a, b) in BONES.items():
    e = data.edit_bones.new(name)
    e.head, e.tail = a, b
    if parent:
        e.parent = data.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')

names = {g.index: g.name for g in body.vertex_groups}


def pieces():
    out = {}
    for v in body.data.vertices:
        for g in v.groups:
            if names[g.group].startswith("peca_") and g.weight > 0.5:
                out[v.index] = names[g.group][5:]
    return out


def arm_of(p):
    """1 braço direito, 2 esquerdo, 3 fita, 0 o resto."""
    if p.x < -0.30 - 0.05 * smooth(-0.3, -0.7, p.z) and p.z < -0.035 or (p.x < -0.25 and -0.60 < p.z < -0.035 and p.y < 0.08):
        return 3
    side = "D" if p.x < MIDDLE else "E"
    # Por fora do manto só existem as mãos.
    if side == "D" and p.x < -0.225 and -0.20 < p.z < 0.14:
        return 1
    if side == "E" and p.x > 0.318 and -0.215 < p.z < 0.10:
        return 2
    if p.z > 0.36 or p.z < (-0.17 if side == "D" else -0.23):
        return 0
    best = 9.0
    for part, room in zip(("braco", "antebraco", "mao"), ROOM[side]):
        _, a, b = BONES[part + "." + side]
        t, dist = along(p, a, b)
        near = Vector(a).lerp(Vector(b), t)
        if abs(p.x - MIDDLE) < abs(near.x - MIDDLE):
            room *= 0.80
        best = min(best, dist / room)
    return (1 if side == "D" else 2) if best < 1.0 else 0


kind = pieces()
arms = {v.index: arm_of(v.co) for v in body.data.vertices if v.index not in kind}
links = {i: [] for i in arms}
for e in body.data.edges:
    a, b = e.vertices
    if a in links and b in links:
        links[a].append(b)
        links[b].append(a)
for _ in range(4):
    new = dict(arms)
    for i, near in links.items():
        if len(near) >= 3:
            votes = [arms[n] for n in near]
            top = max(set(votes), key=votes.count)
            if votes.count(top) > len(votes) * 0.6 and body.data.vertices[i].co.z < 0.33:
                new[i] = top
    arms = new

# Onde o braço encosta no manto a malha é cortada, para não esticar.
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
tag = bm.verts.layers.int.new("braco")
for i, side in arms.items():
    bm.verts[i][tag] = side
side_of = {}
for f in bm.faces:
    votes = [v[tag] for v in f.verts]
    if len(set(votes)) == 1:
        side_of[f] = votes[0]
    elif max(v.co.z for v in f.verts) < 0.31 or 3 in votes:
        side_of[f] = max(set(votes), key=votes.count)
edges = [e for e in bm.edges if len(e.link_faces) == 2 and all(f in side_of for f in e.link_faces)
         and side_of[e.link_faces[0]] != side_of[e.link_faces[1]] and {side_of[f] for f in e.link_faces} != {1, 3}]
bmesh.ops.split_edges(bm, edges=edges)
for f, side in side_of.items():
    for v in f.verts:
        if all(side_of.get(g) == side for g in v.link_faces):
            v[tag] = side
bm.verts.index_update()
arm_tag = [v[tag] for v in bm.verts]
bm.to_mesh(body.data)
bm.free()
body.data.attributes.remove(body.data.attributes["braco"])


def torso(p):
    w = {}
    chest = smooth(0.28, 0.46, p.z)
    belly = smooth(0.12, 0.28, p.z) * (1 - chest)
    rest = 1 - chest - belly
    # A frente e as costas do manto se abrem a partir do meio do corpo.
    cloth = (1 - smooth(-0.75, 0.06, p.z)) * smooth(0.0, 0.13, abs(p.y - 0.09))
    w["peito"], w["barriga"] = chest, belly
    w["saia.F" if p.y < 0.09 else "saia.T"] = rest * cloth
    w["quadril"] = rest * (1 - cloth)
    return w


def weights(i, p):
    k = kind.get(i)
    if k == "sino":
        return {"sino": 1.0}
    if k == "cabeca" or (p.z > 0.70 and math.hypot(p.x - 0.077, p.y - 0.07) < 0.10 and p.y < 0.19 and p.z > 0.75):
        neck = smooth(0.655, 0.70, p.z)
        return {"cabeca": neck, "peito": 1 - neck}
    if p.z < -0.78:
        fixed = 1 - smooth(-0.86, -0.78, p.z)
        w = {n: x * (1 - fixed) for n, x in torso(p).items()}
        w["raiz"] = fixed
        return w
    if arm_tag[i] == 3:
        a = 1 - smooth(-0.09, -0.03, p.z)
        return {"fita": a, "mao.D": 1 - a}
    if arm_tag[i]:
        s = ".D" if arm_tag[i] == 1 else ".E"
        elbow = 1 - (smooth(0.16, 0.27, p.z) if s == ".D" else smooth(0.13, 0.25, p.z))
        wrist = 1 - (smooth(0.05, 0.11, p.z) if s == ".D" else smooth(-0.03, 0.03, p.z))
        # A ponta solta da manga fica com o antebraço, não com a mão.
        if s == ".D" and p.x > -0.215:
            wrist = 0.0
        return {"braco" + s: 1 - elbow, "antebraco" + s: elbow * (1 - wrist), "mao" + s: elbow * wrist}
    if 0.28 < p.z < 0.62:
        s = ".D" if p.x < MIDDLE else ".E"
        far = abs(p.x - 0.075)
        pull = smooth(0.13, 0.24, far) * smooth(0.28, 0.35, p.z) * (1 - 0.5 * smooth(0.48, 0.62, p.z))
        w = {n: x * (1 - pull) for n, x in torso(p).items()}
        w["braco" + s] = pull
        return w
    return torso(p)


kind = pieces()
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
for g in [g for g in body.vertex_groups if g.name.startswith("peca_")]:
    body.vertex_groups.remove(g)
for m in [m for m in body.modifiers if m.type == 'ARMATURE']:
    body.modifiers.remove(m)
mod = body.modifiers.new("Ossos", 'ARMATURE')
mod.object = rig
body.modifiers.move(len(body.modifiers) - 1, 0)
body.parent = rig
result = {"ossos": len(BONES), "partes": [arm_tag.count(k) for k in range(4)], "cortes": len(edges)}
