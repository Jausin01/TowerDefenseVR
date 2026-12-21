# Lobisomem, etapa 4: ossos e pesos. O peso vem da distância até cada osso andando por dentro do corpo,
# então a mão não puxa a coxa que está ao lado dela. A capa é separada pela cor.
import bpy, bmesh
import numpy as np
from mathutils import Vector

exec(open("C:/MyProjects/TDVR/tools/art/lobisomem/formas.py", encoding="utf-8").read())
OSSOS = {  # nome: (pai, começo, fim)
    "Homem": {
        "quadril": (None, (0.04, -0.08, 0.02), (0.05, -0.08, 0.17)),
        "barriga": ("quadril", (0.05, -0.08, 0.17), (0.05, -0.06, 0.33)),
        "peito": ("barriga", (0.05, -0.06, 0.33), (0.05, 0.02, 0.62)),
        "cabeca": ("peito", (0.05, 0.02, 0.66), (0.05, 0.01, 0.90)),
        "braco.D": ("peito", (-0.17, 0.02, 0.50), (-0.23, 0.03, 0.24)),
        "antebraco.D": ("braco.D", (-0.23, 0.03, 0.24), (-0.25, 0.00, 0.02)),
        "mao.D": ("antebraco.D", (-0.25, 0.00, 0.02), (-0.25, -0.04, -0.12)),
        "braco.E": ("peito", (0.23, 0.02, 0.50), (0.32, 0.01, 0.21)),
        "antebraco.E": ("braco.E", (0.32, 0.01, 0.21), (0.36, -0.04, 0.02)),
        "mao.E": ("antebraco.E", (0.36, -0.04, 0.02), (0.36, -0.04, -0.12)),
        "coxa.D": ("quadril", (-0.06, -0.07, 0.00), (-0.14, -0.05, -0.33)),
        "canela.D": ("coxa.D", (-0.14, -0.05, -0.33), (-0.20, 0.03, -0.84)),
        "pe.D": ("canela.D", (-0.20, 0.03, -0.84), (-0.33, -0.13, -0.93)),
        "coxa.E": ("quadril", (0.13, -0.09, 0.00), (0.20, -0.05, -0.36)),
        "canela.E": ("coxa.E", (0.20, -0.05, -0.36), (0.25, -0.03, -0.84)),
        "pe.E": ("canela.E", (0.25, -0.03, -0.84), (0.31, -0.22, -0.93)),
        "capa1": ("peito", (0.04, 0.13, 0.42), (0.04, 0.15, -0.05)),
        "capa2": ("capa1", (0.04, 0.15, -0.05), (0.04, 0.18, -0.70)),
    },
    "Fera": {
        "quadril": (None, (0.00, 0.05, 0.02), (0.00, 0.06, 0.15)),
        "barriga": ("quadril", (0.00, 0.06, 0.15), (0.00, 0.12, 0.30)),
        "peito": ("barriga", (0.00, 0.12, 0.30), (0.00, 0.17, 0.56)),
        "cabeca": ("peito", (0.01, 0.15, 0.60), (0.08, -0.02, 0.80)),
        "braco.D": ("peito", (-0.28, 0.18, 0.50), (-0.46, 0.21, 0.17)),
        "antebraco.D": ("braco.D", (-0.46, 0.21, 0.17), (-0.52, 0.12, 0.01)),
        "mao.D": ("antebraco.D", (-0.52, 0.12, 0.01), (-0.48, 0.09, -0.26)),
        "braco.E": ("peito", (0.28, 0.18, 0.50), (0.42, 0.08, 0.20)),
        "antebraco.E": ("braco.E", (0.42, 0.08, 0.20), (0.55, -0.02, 0.02)),
        "mao.E": ("antebraco.E", (0.55, -0.02, 0.02), (0.60, -0.16, -0.26)),
        "coxa.D": ("quadril", (-0.13, 0.05, 0.00), (-0.30, 0.02, -0.42)),
        "canela.D": ("coxa.D", (-0.30, 0.02, -0.42), (-0.33, 0.17, -0.62)),
        "jarrete.D": ("canela.D", (-0.33, 0.17, -0.62), (-0.40, 0.11, -0.86)),
        "pe.D": ("jarrete.D", (-0.40, 0.11, -0.86), (-0.58, -0.08, -0.93)),
        "coxa.E": ("quadril", (0.14, 0.02, 0.00), (0.32, -0.06, -0.42)),
        "canela.E": ("coxa.E", (0.32, -0.06, -0.42), (0.28, 0.17, -0.61)),
        "jarrete.E": ("canela.E", (0.28, 0.17, -0.61), (0.37, 0.05, -0.86)),
        "pe.E": ("jarrete.E", (0.37, 0.05, -0.86), (0.54, -0.15, -0.93)),
        "capa1": ("quadril", (-0.06, 0.15, 0.02), (-0.06, 0.16, -0.30)),
        "capa2": ("capa1", (-0.06, 0.16, -0.30), (-0.07, 0.17, -0.60)),
    },
}[FORMA]
# Abaixo daqui o braço solta do tronco, e as pernas se separam.
AXILA, VIRILHA = {"Homem": (0.36, -0.06), "Fera": (0.33, -0.08)}[FORMA]
CELL = 0.0125

scene = bpy.data.scenes[CENA]
bpy.context.window.scene = scene
body = bpy.data.objects[FORMA]
# Esta etapa e a próxima cortam a malha: guarda a inteira, para poder repetir.
if body.data.get("cortada"):
    body.data = bpy.data.meshes[FORMA + " limpa"].copy()
else:
    spare = bpy.data.meshes.get(FORMA + " limpa")
    if spare:
        bpy.data.meshes.remove(spare)
    spare = body.data.copy()
    spare.name = FORMA + " limpa"
    spare.use_fake_user = True
body.data["cortada"] = True
detail = bpy.data.objects[FORMA + " detalhe"]
col = bpy.data.collections[FORMA + " TDVR"]
old = bpy.data.objects.get(FORMA + " ossos")
if old:
    bpy.data.objects.remove(old, do_unlink=True)
data = bpy.data.armatures.new(FORMA + " ossos")
rig = bpy.data.objects.new(FORMA + " ossos", data)
col.objects.link(rig)
data.display_type = 'STICK'
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, (parent, a, b) in OSSOS.items():
    e = data.edit_bones.new(name)
    e.head, e.tail = a, b
    if parent:
        e.parent = data.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def points(me):
    p = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


def is_cape(p, rgb):
    """Pano vermelho solto atrás do corpo."""
    # O vermelho do pano é puro; a pele também é avermelhada, mas clara.
    red = np.where((rgb[:, 0] > 1.7 * rgb[:, 1:].max(1)) & (rgb[:, 1:].max(1) < 0.3), rgb[:, 0], 0)
    pure = rgb[:, 0] > 2.6 * rgb[:, 1:].max(1)
    x, y, z = p.T
    if FORMA == "Homem":
        side = np.maximum(x - 0.30, -0.24 - x)
        # Bem atrás do corpo tudo é capa, mesmo onde ela é quase preta.
        return (z < 0.34) & (((red > 0.03) & ((y > 0.055) | ((side > 0) & (z < 0.22) & pure))) | ((y > 0.125) & (z > -0.75)))
    return (red > 0.03) & (z < 0.02) & (y > 0.10) & (abs(x + 0.06) < 0.17)


# --- Cor de cada vértice da versão detalhada ------------------------------------
tex = [n for n in detail.data.materials[0].node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0].inputs["Base Color"].links[0].from_node.image
W, H = tex.size
px = np.empty(W * H * 4, dtype=np.float32)
tex.pixels.foreach_get(px)
px = px.reshape(H, W, 4)
dm = detail.data
uv = np.empty(len(dm.loops) * 2)
dm.uv_layers[0].data.foreach_get("uv", uv)
uv = uv.reshape(-1, 2) % 1
lv = np.empty(len(dm.loops), dtype=np.int64)
dm.loops.foreach_get("vertex_index", lv)
DP = points(dm)
rgb = np.zeros((len(DP), 3))
rgb[lv] = px[(uv[:, 1] * (H - 1)).astype(int), (uv[:, 0] * (W - 1)).astype(int), :3]
del px
dcape = is_cape(DP, rgb)

# --- Corpo em cubinhos, cheio por dentro -----------------------------------------
lo = DP.min(0) - 3 * CELL
shape = tuple(np.ceil((DP.max(0) + 3 * CELL - lo) / CELL).astype(int))


def cell(p):
    return tuple(np.clip(((p - lo) / CELL).astype(int), 0, np.array(shape) - 1).T)


tri = lv.reshape(-1, 3)
shell, cape = np.zeros(shape, bool), np.zeros(shape, bool)
for wa in np.linspace(0, 1, 5):
    for wb in np.linspace(0, 1 - wa, 5):
        p = DP[tri[:, 0]] * wa + DP[tri[:, 1]] * wb + DP[tri[:, 2]] * (1 - wa - wb)
        shell[cell(p)] = True
        c = dcape[tri].sum(1) >= 2
        cape[cell(p[c])] = True


def grow(a, diagonal=False):
    out = a.copy()
    for ax in range(3):
        src = out if diagonal else a
        up, down = [slice(None)] * 3, [slice(None)] * 3
        up[ax], down[ax] = slice(1, None), slice(None, -1)
        add = np.zeros_like(a)
        add[tuple(up)] |= src[tuple(down)]
        add[tuple(down)] |= src[tuple(up)]
        out = out | add
    return out


air = np.zeros(shape, bool)
air[0], air[-1], air[:, 0], air[:, -1], air[:, :, 0], air[:, :, -1] = (True,) * 6
air &= ~shell
while True:
    new = grow(air) & ~shell
    if new.sum() == air.sum():
        break
    air = new
solid = ~air & ~cape

names = [n for n in OSSOS if not n.startswith("capa")]
centers = np.stack(np.nonzero(solid), 1) * CELL + lo + CELL / 2
far = {}
for n in names:
    a, b = np.array(OSSOS[n][1]), np.array(OSSOS[n][2])
    t = np.clip((centers - a) @ (b - a) / ((b - a) @ (b - a)), 0.06, 0.94)
    away = np.linalg.norm(centers - (a + t[:, None] * (b - a)), axis=1)
    front = np.zeros(shape, bool)
    front[cell(centers[away <= max(away.min() + CELL, 0.022)])] = True
    dist = np.full(shape, 9.0, dtype=np.float32)
    dist[front] = 0
    for k in range(1, 90):
        new = grow(front, k % 2 == 0) & solid & ~front
        if not new.any():
            break
        dist[new] = k * CELL * 1.18
        front |= new
    far[n] = dist

# --- Pesos nos vértices do modelo reduzido ----------------------------------------
me = body.data
P = points(me)


def sample(p):
    out = []
    base = ((p - lo) / CELL).astype(int)
    for n in names:
        best = np.full(len(p), 9.0)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    q = np.clip(base + (dx, dy, dz), 0, np.array(shape) - 1)
                    best = np.minimum(best, far[n][tuple(q.T)] + CELL * 0.5 * (abs(dx) + abs(dy) + abs(dz)))
        out.append(best)
    return np.stack(out, 1)


from mathutils.kdtree import KDTree
kd = KDTree(len(DP))
for i, p in enumerate(DP):
    kd.insert(p, i)
kd.balance()
near = np.array([[k for _, k, _ in kd.find_n(p, 5)] for p in P])
vcape = dcape[near].mean(1) >= 0.5
w = 1 / (sample(P) + 0.012) ** 5
w /= w.sum(1, keepdims=True)
LIMB = np.array([{"braco": 1, "antebraco": 1, "mao": 1, "coxa": 3, "canela": 3, "jarrete": 3, "pe": 3}.get(n.split(".")[0], 0)
                 + (1 if n.endswith(".E") else 0) for n in names])  # 0 tronco, 1/2 braços, 3/4 pernas, 5 capa
part = np.stack([w[:, LIMB == k].sum(1) for k in range(5)], 1)
group = np.where(vcape, 5, part.argmax(1))
# Pano que encosta no braço: basta um pouco de vermelho puro para ser capa.
if FORMA == "Homem":
    pure = (rgb[:, 0] > 2.6 * rgb[:, 1:].max(1)) & (rgb[:, 0] > 0.03)
    group = np.where((pure[near].mean(1) >= 0.2) & (P[:, 2] < 0.25) & ((group == 1) | (group == 2)), 5, group)
    # Abaixo da ponta dos dedos não há mão: são tiras do cinto, que seguem a coxa.
    group = np.where((P[:, 2] < -0.15) & ((group == 1) | (group == 2)), group + 2, group)
# Abaixo do quadril não há tronco: o que sobrou é cano de bota e barra de calça.
group = np.where((group == 0) & (P[:, 2] < -0.3), 3 + (part[:, 4] > part[:, 3]), group)
# Vizinhos decidem as pontas soltas.
edges = np.empty(len(me.edges) * 2, dtype=np.int64)
me.edges.foreach_get("vertices", edges)
edges = edges.reshape(-1, 2)
for _ in range(3):
    votes = np.zeros((len(P), 6))
    np.add.at(votes, (edges[:, 0], group[edges[:, 1]]), 1)
    np.add.at(votes, (edges[:, 1], group[edges[:, 0]]), 1)
    top = votes.argmax(1)
    group = np.where(votes.max(1) > votes.sum(1) * 0.7, top, group)


def apart(a, b, z):
    """Partes que se tocam no modelo mas não podem andar juntas."""
    a, b = min(a, b), max(a, b)
    if a == b:
        return False
    if b == 5:
        return z < (0.28 if FORMA == "Homem" else -0.03)
    if a == 0:
        return z < (AXILA if b < 3 else -0.3)
    return z < VIRILHA if a == 3 else True


bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
tag = bm.verts.layers.int.new("parte")
src = bm.verts.layers.int.new("origem")
for v in bm.verts:
    v[tag], v[src] = int(group[v.index]), v.index
side = {}
for f in bm.faces:
    g = [v[tag] for v in f.verts]
    side[f] = max(set(g), key=g.count) if len(set(g)) < 3 else min(g)
cut = [e for e in bm.edges if len(e.link_faces) == 2
       and apart(side[e.link_faces[0]], side[e.link_faces[1]], (e.verts[0].co.z + e.verts[1].co.z) / 2)]
bmesh.ops.split_edges(bm, edges=cut)
for v in bm.verts:
    g = {side[f] for f in v.link_faces if f in side}
    if len(g) == 1:
        v[tag] = g.pop()
bm.verts.index_update()
group = np.array([v[tag] for v in bm.verts])
origin = np.array([v[src] for v in bm.verts])
bm.to_mesh(me)
bm.free()
me.attributes.remove(me.attributes["origem"])
me.attributes["parte"].data.foreach_set("value", group.astype(np.int32))  # a etapa 5 usa
P = points(me)
w = w[origin]
for k in range(5):
    for other in range(5):
        if other == k:
            continue
        ban = np.array([group[i] == k and apart(k, other, P[i, 2] - 0.02) for i in range(len(P))])
        w[np.ix_(ban, LIMB == other)] = 0
w /= np.maximum(w.sum(1, keepdims=True), 1e-12)
# Alisa os pesos dentro de cada parte: a bota dobra no joelho em vez de rasgar.
ends = np.empty(len(me.edges) * 2, dtype=np.int64)
me.edges.foreach_get("vertices", ends)
ends = ends.reshape(-1, 2)
ends = ends[group[ends[:, 0]] == group[ends[:, 1]]]
for _ in range(4):
    total, count = w.copy(), np.ones(len(P))
    for a, b in (ends.T, ends.T[::-1]):
        np.add.at(total, a, w[b])
        np.add.at(count, a, 1)
    w = total / count[:, None]
allw = {n: w[:, i] * (group != 5) for i, n in enumerate(names)}
z = P[:, 2]
if FORMA == "Homem":
    low, mid = 1 - step(-0.25, 0.05, z), 1 - step(0.20, 0.36, z)
    allw["peito"] = np.where(group == 5, 1 - mid, allw["peito"])
else:
    low, mid = 1 - step(-0.42, -0.18, z), 1 - step(-0.10, 0.0, z)
    allw["quadril"] = np.where(group == 5, 1 - mid, allw["quadril"])
allw["capa1"] = np.where(group == 5, mid * (1 - low), 0)
allw["capa2"] = np.where(group == 5, mid * low, 0)
body.vertex_groups.clear()
for n in OSSOS:
    body.vertex_groups.new(name=n)
order = list(OSSOS)
M = np.stack([allw[n] for n in order], 1)
for i in range(len(P)):
    top = np.argsort(-M[i])[:4]
    total = M[i, top].sum()
    for k in top:
        if M[i, k] > 0.01 * total:
            body.vertex_groups[order[k]].add([i], float(M[i, k] / total), 'REPLACE')
for m in [m for m in body.modifiers if m.type == 'ARMATURE']:
    body.modifiers.remove(m)
mod = body.modifiers.new("Ossos", 'ARMATURE')
mod.object = rig
body.modifiers.move(len(body.modifiers) - 1, 0)
body.parent = rig
result = {"ossos": len(OSSOS), "partes": np.bincount(group, minlength=6).tolist(), "cortes": len(cut), "sem_peso": int((M.sum(1) < 0.5).sum())}
