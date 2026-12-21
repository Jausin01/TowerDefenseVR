# Condessa e morcego, etapa 4: ossos e pesos. Os movimentos são curtos, então os pesos vêm da distância a cada osso,
# com o corpo dividido em partes que se soltam umas das outras (braço, perna e vestido).
import bpy, bmesh
import numpy as np

exec(open("C:/MyProjects/TDVR/tools/art/vampira/formas.py", encoding="utf-8").read())
OSSOS = {  # nome: (pai, começo, fim)
    "Vampira": {
        "quadril": (None, (0.00, -0.10, 0.08), (0.00, -0.12, 0.22)),
        "barriga": ("quadril", (0.00, -0.12, 0.22), (0.00, -0.13, 0.36)),
        "peito": ("barriga", (0.00, -0.13, 0.36), (0.00, -0.10, 0.62)),
        "cabeca": ("peito", (0.00, -0.09, 0.67), (0.00, -0.11, 0.90)),
        "braco.D": ("peito", (-0.17, -0.10, 0.54), (-0.23, -0.13, 0.27)),
        "antebraco.D": ("braco.D", (-0.23, -0.13, 0.27), (-0.29, -0.16, 0.04)),
        "mao.D": ("antebraco.D", (-0.29, -0.16, 0.04), (-0.31, -0.18, -0.12)),
        "braco.E": ("peito", (0.17, -0.08, 0.53), (0.22, -0.10, 0.33)),
        "antebraco.E": ("braco.E", (0.22, -0.10, 0.33), (0.20, -0.27, 0.46)),
        "mao.E": ("antebraco.E", (0.20, -0.27, 0.46), (0.19, -0.30, 0.62)),
        "coxa": ("quadril", (-0.09, -0.18, 0.05), (-0.04, -0.33, -0.35)),
        "canela": ("coxa", (-0.04, -0.33, -0.35), (-0.01, -0.41, -0.80)),
        "pe": ("canela", (-0.01, -0.41, -0.80), (0.00, -0.50, -0.93)),
        "saiaF1": ("quadril", (0.05, -0.24, 0.06), (0.07, -0.27, -0.35)),
        "saiaF2": ("saiaF1", (0.07, -0.27, -0.35), (0.10, -0.28, -0.90)),
        "saiaD1": ("quadril", (-0.13, -0.05, 0.06), (-0.22, 0.02, -0.40)),
        "saiaD2": ("saiaD1", (-0.22, 0.02, -0.40), (-0.38, 0.05, -0.90)),
        "saiaE1": ("quadril", (0.14, -0.05, 0.06), (0.24, 0.02, -0.40)),
        "saiaE2": ("saiaE1", (0.24, 0.02, -0.40), (0.38, 0.05, -0.90)),
        "saiaT1": ("quadril", (0.00, 0.08, 0.06), (0.00, 0.22, -0.40)),
        "saiaT2": ("saiaT1", (0.00, 0.22, -0.40), (0.00, 0.34, -0.90)),
    },
    "Morcego": {
        "quadril": (None, (0.00, 0.03, -0.10), (0.00, 0.03, 0.10)),
        "cabeca": ("quadril", (0.02, 0.00, 0.18), (0.05, -0.15, 0.34)),
        "asa1.D": ("quadril", (-0.13, 0.08, 0.26), (-0.37, 0.13, 0.55)),
        "asa2.D": ("asa1.D", (-0.37, 0.13, 0.55), (-0.90, 0.15, 0.38)),
        "asa1.E": ("quadril", (0.15, 0.05, 0.26), (0.43, 0.06, 0.52)),
        "asa2.E": ("asa1.E", (0.43, 0.06, 0.52), (0.92, 0.05, 0.35)),
        "perna.D": ("quadril", (-0.12, 0.03, -0.12), (-0.35, 0.05, -0.50)),
        "perna.E": ("quadril", (0.09, 0.03, -0.12), (0.18, 0.03, -0.42)),
        "capa": ("quadril", (0.00, 0.12, -0.05), (0.00, 0.14, -0.45)),
    },
}[FORMA]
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
me = body.data
names = list(OSSOS)


def points():
    p = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def far(p, n):
    a, b = np.array(OSSOS[n][1]), np.array(OSSOS[n][2])
    t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * (b - a)), axis=1)


def spread(p, keys, power):
    """Pesos entre alguns ossos, pela distância."""
    w = np.stack([1 / (far(p, n) + 0.01) ** power for n in keys], 1)
    return dict(zip(keys, (w / w.sum(1, keepdims=True)).T))


# --- Partes: 0 tronco e vestido, 1 e 2 braços, 3 perna -------------------------------
P = points()
part = np.zeros(len(P), dtype=np.int64)
if FORMA == "Vampira":
    x, y, z = P.T
    arm = np.minimum(far(P, "braco.D") / 0.12, np.minimum(far(P, "antebraco.D") / np.where(z > 0.16, 0.13, 0.075), far(P, "mao.D") / 0.075))
    part[(arm < 1) & (x < -0.13 - 0.05 * step(0.5, 0.3, z)) & ((y < -0.06) | (z > 0.2))] = 1
    arm = np.minimum(far(P, "braco.E") / 0.12, np.minimum(far(P, "antebraco.E") / 0.075, far(P, "mao.E") / 0.10))
    part[(arm < 1) & (x > 0.13) & (z < 0.68)] = 2
    leg = np.minimum(far(P, "coxa") / 0.095, np.minimum(far(P, "canela") / 0.085, far(P, "pe") / 0.10))
    part[(leg < 1) & (z < 0.02) & (y < -0.20 - 0.10 * step(-0.2, -0.6, z))] = 3
    # A coxa inteira vai junto: pele se conhece pela cor, clara no meio do vestido escuro.
    img = bpy.data.images[TUDO[FORMA]["tinta"]]
    side_px = img.size[0]
    px = np.empty(side_px * side_px * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(side_px, side_px, 4)
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers["Tinta"].data.foreach_get("uv", uv)
    uv = np.clip(uv.reshape(-1, 2), 0, 0.9999)
    lv = np.empty(len(me.loops), dtype=np.int64)
    me.loops.foreach_get("vertex_index", lv)
    light = np.zeros(len(P))
    np.maximum.at(light, lv, px[(uv[:, 1] * side_px).astype(int), (uv[:, 0] * side_px).astype(int), 1])
    part[(light > 0.45) & (far(P, "coxa") < 0.15) & (z < 0.04) & (z > -0.45) & (x < 0.04)] = 3
    edges = np.empty(len(me.edges) * 2, dtype=np.int64)
    me.edges.foreach_get("vertices", edges)
    edges = edges.reshape(-1, 2)
    for _ in range(3):
        votes = np.zeros((len(P), 4))
        np.add.at(votes, (edges[:, 0], part[edges[:, 1]]), 1)
        np.add.at(votes, (edges[:, 1], part[edges[:, 0]]), 1)
        part = np.where(votes.max(1) > votes.sum(1) * 0.6, votes.argmax(1), part)
    # Solta uma parte da outra, menos no ombro e na cintura, onde o peso faz a passagem.
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    tag = bm.verts.layers.int.new("parte")
    for v in bm.verts:
        v[tag] = int(part[v.index])
    side = {f: max((v[tag] for v in f.verts), key=[v[tag] for v in f.verts].count) for f in bm.faces}
    cut = [e for e in bm.edges if len(e.link_faces) == 2 and side[e.link_faces[0]] != side[e.link_faces[1]]
           and e.verts[0].co.z < (0.36 if 3 not in (side[e.link_faces[0]], side[e.link_faces[1]]) else -0.03)]
    bmesh.ops.split_edges(bm, edges=cut)
    for v in bm.verts:
        g = {side[f] for f in v.link_faces}
        if len(g) == 1:
            v[tag] = g.pop()
    part = np.array([v[tag] for v in bm.verts])
    bm.to_mesh(me)
    bm.free()
    P = points()

# --- Pesos --------------------------------------------------------------------------
W = {n: np.zeros(len(P)) for n in names}
x, y, z = P.T
if FORMA == "Vampira":
    trunk = spread(P, ["quadril", "barriga", "peito"], 5)
    head = step(0.68, 0.75, z) * (np.hypot(x, y + 0.10) < 0.16)
    skirt = 1 - step(-0.05, 0.14, z)
    ring = spread(P, ["saiaF1", "saiaD1", "saiaE1", "saiaT1"], 2.5)
    low = spread(P, ["saiaF2", "saiaD2", "saiaE2", "saiaT2"], 2.5)
    down = 1 - step(-0.60, -0.20, z)
    for n, w in trunk.items():
        W[n] += w * (1 - skirt) * (1 - head)
    W["cabeca"] += head * (1 - skirt)
    for k in "FDET":
        W["saia%s1" % k] += ring["saia%s1" % k] * skirt * (1 - down)
        W["saia%s2" % k] += low["saia%s2" % k] * skirt * down
    for k, s in ((1, ".D"), (2, ".E")):
        mine = part == k
        limb = spread(P, ["braco" + s, "antebraco" + s, "mao" + s], 6)
        # O ombro ainda é metade peito.
        join = step(0.10, 0.22, abs(x)) * (1 - 0.6 * step(0.46, 0.60, z)) if k == 1 else step(0.10, 0.20, x) * np.where(y > -0.16, 1 - 0.6 * step(0.42, 0.56, z), 1)
        for n in names:
            W[n] = np.where(mine, W[n] * (1 - join), W[n])
        for n, w in limb.items():
            W[n] = np.where(mine, w * join, W[n])
    mine = part == 3
    limb = spread(P, ["coxa", "canela", "pe"], 6)
    top = step(-0.04, 0.08, z)
    for n in names:
        W[n] = np.where(mine, W[n] * top, W[n])
    for n, w in limb.items():
        W[n] = np.where(mine, w * (1 - top), W[n])
else:
    # Na ponta a asa desce mais, e ali já não há manto.
    floor = -0.17 - 0.12 * step(0.32, 0.42, abs(x))
    wing = step(0.13, 0.27, abs(x)) * np.clip((z - floor) / 0.08, 0, 1)
    head = step(0.10, 0.20, z) * (abs(x - 0.04) < 0.25) * step(0.10, 0.02, y) * (1 - wing)
    for s, k in ((".D", -1), (".E", 1)):
        mine = x * k > 0
        outer = step(0.30, 0.52, abs(x)) * wing
        W["asa1" + s] = np.where(mine, wing - outer, 0)
        W["asa2" + s] = np.where(mine, outer, 0)
        W["perna" + s] = np.where(mine, (far(P, "perna" + s) < 0.12) * step(-0.14, -0.26, z) * (1 - wing), 0)
    rest = 1 - sum(W.values()) - head
    W["cabeca"] = head
    W["capa"] = rest * step(-0.05, -0.30, z)
    W["quadril"] = rest - W["capa"]
body.vertex_groups.clear()
for n in names:
    body.vertex_groups.new(name=n)
M = np.stack([W[n] for n in names], 1)
for i in range(len(P)):
    top = np.argsort(-M[i])[:4]
    total = M[i, top].sum()
    for k in top:
        if M[i, k] > 0.01 * total:
            body.vertex_groups[k].add([i], float(M[i, k] / total), 'REPLACE')
for m in [m for m in body.modifiers if m.type == 'ARMATURE']:
    body.modifiers.remove(m)
mod = body.modifiers.new("Ossos", 'ARMATURE')
mod.object = rig
body.modifiers.move(len(body.modifiers) - 1, 0)
body.parent = rig
result = {"ossos": len(names), "partes": np.bincount(part, minlength=4).tolist(), "sem_peso": int((M.sum(1) < 0.5).sum())}
