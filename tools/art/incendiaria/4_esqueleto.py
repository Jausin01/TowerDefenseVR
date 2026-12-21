# Incendiária, etapa 4: ossos e pesos. Mãos e arma são uma peça só, presa aos ombros; as pernas cedem do quadril até o chão.
import bpy, math
from mathutils import Vector

BONES = {  # nome: (pai, começo, fim)
    "raiz": (None, (-0.03, 0.05, -0.95), (-0.03, 0.05, -0.80)),
    "quadril": ("raiz", (-0.06, 0.05, 0.12), (-0.06, 0.05, 0.24)),
    "barriga": ("quadril", (-0.06, 0.05, 0.24), (-0.07, 0.05, 0.40)),
    "peito": ("barriga", (-0.07, 0.05, 0.40), (-0.09, 0.05, 0.68)),
    "cabeca": ("peito", (-0.10, 0.045, 0.70), (-0.10, 0.045, 0.98)),
    "arma": ("peito", (-0.08, 0.01, 0.56), (0.08, -0.12, 0.25)),
    "capa": ("quadril", (-0.10, 0.12, 0.18), (-0.14, 0.24, -0.60)),
}
ARMS = {  # ombro, cotovelo, punho, mão
    "D": ((-0.23, 0.06, 0.58), (-0.31, 0.03, 0.40), (-0.16, -0.10, 0.31), (-0.05, -0.15, 0.27)),
    "E": ((0.05, 0.08, 0.56), (0.09, 0.03, 0.39), (0.17, -0.07, 0.24), (0.24, -0.14, 0.17)),
}


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def along(p, a, b):
    a, b = Vector(a), Vector(b)
    t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
    return t, (p - a.lerp(b, t)).length


scene = bpy.data.scenes["TDVR Incendiaria"]
col = bpy.data.collections["Incendiaria TDVR"]
body = bpy.data.objects["Incendiaria"]
old = bpy.data.objects.get("Incendiaria ossos")
if old:
    bpy.data.objects.remove(old, do_unlink=True)
data = bpy.data.armatures.new("Incendiaria ossos")
rig = bpy.data.objects.new("Incendiaria ossos", data)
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

names = {g.index: g.name for g in body.vertex_groups}
piece = {}
for v in body.data.vertices:
    for g in v.groups:
        if names[g.group].startswith("peca_") and g.weight > 0.5:
            piece[v.index] = names[g.group][5:]

# Vermelho na textura = pano: não é braço, mesmo encostado nele.
img = bpy.data.images["incendiaria_tinta"]
size = img.size[0]
import numpy as np
px = np.empty(size * size * 4, dtype=np.float32)
img.pixels.foreach_get(px)
px = px.reshape(size, size, 4)
cloth = {}
uv = body.data.uv_layers["Tinta"].data
for l in body.data.loops:
    u, v = uv[l.index].uv
    c = px[min(size - 1, int(v * size)), min(size - 1, int(u * size))]
    cloth.setdefault(l.vertex_index, []).append(float(c[0] - max(c[1], c[2])) > 0.15 and c[1] < 0.35)


cloth = {i: sum(c) * 2 > len(c) for i, c in cloth.items()}
beside = {}
for e in body.data.edges:
    a, b = e.vertices
    beside.setdefault(a, []).append(b)
    beside.setdefault(b, []).append(a)
# As pontas gastas e as dobras pretas da capa também são pano: vale a maioria dos vizinhos.
for _ in range(3):
    cloth = {i: (sum(cloth.get(k, False) for k in beside.get(i, [])) + cloth[i]) * 2 > len(beside.get(i, [])) for i in cloth}


def arm_pull(i, p):
    """0 no tronco, 1 na mão: quanto o ponto acompanha a arma."""
    if cloth.get(i):
        return 0.0
    best, pull = 9.0, 0.0
    for shoulder, elbow, wrist, hand in ARMS.values():
        for a, b, w0, w1, room in ((shoulder, elbow, 0.0, 0.62, 0.085), (elbow, wrist, 0.62, 1.0, 0.085), (wrist, hand, 1.0, 1.0, 0.095)):
            t, d = along(p, a, b)
            if d / room < best:
                best, pull = d / room, w0 + (w1 - w0) * t
    return pull if best < 1.0 else 0.0


def torso(p):
    chest = smooth(0.34, 0.50, p.z)
    belly = smooth(0.16, 0.30, p.z) * (1 - chest)
    hips = (1 - chest - belly) * smooth(-0.88, 0.05, p.z)
    return {"peito": chest, "barriga": belly, "quadril": hips, "raiz": max(0.0, 1 - chest - belly - hips)}


pulls = {v.index: arm_pull(v.index, v.co) for v in body.data.vertices if v.index not in piece}
near = {i: [] for i in pulls}
for e in body.data.edges:
    a, b = e.vertices
    if a in near and b in near:
        near[a].append(b)
        near[b].append(a)
for _ in range(2):
    pulls = {i: (pulls[i] + sum(pulls[k] for k in ks) / len(ks)) / 2 if ks else pulls[i] for i, ks in near.items()}


def weights(i, p):
    kind = piece.get(i)
    if kind == "arma":
        return {"arma": 1.0}
    if kind == "tanque":
        return {"peito": 1.0}
    if kind == "mangueira":
        a = smooth(-0.48, -0.12, p.x) * (1 - smooth(0.30, 0.60, p.z))
        return {"arma": a, "peito": 1 - a}
    if kind == "cabeca":
        a = smooth(0.665, 0.735, p.z) if p.z < 0.735 else 1.0
        return {"cabeca": a, "peito": 1 - a}
    pull = pulls[i]
    base = torso(p)
    # Barra da capa: só o pano, mais solto quanto mais baixo.
    if cloth.get(i) and p.z < 0.2:
        sway = 1 - smooth(-0.55, 0.18, p.z)
        base = {"quadril": 1 - sway, "capa": sway}
    w = {k: x * (1 - pull) for k, x in base.items()}
    w["arma"] = pull
    return w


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
result = {"ossos": len(BONES), "braco": sum(1 for x in pulls.values() if x > 0.5)}
