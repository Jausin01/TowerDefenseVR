# Lobisomem, etapa 5. Homem: anda, vira, morre. Fera: corre ("anda"), surge, morre.
# Pernas recebem direções no espaço do chão, braços no do peito. A altura sai da malha: o ponto mais baixo encosta no chão.
import bpy, bmesh, math
import numpy as np
from mathutils import Matrix, Vector

exec(open("C:/MyProjects/TDVR/tools/art/lobisomem/formas.py", encoding="utf-8").read())
PREFIX = TUDO[FORMA]["prefixo"]
scene = bpy.data.scenes[CENA]
bpy.context.window.scene = scene
scene.render.fps = 30
rig = bpy.data.objects[FORMA + " ossos"]
REST = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
DIR = {b.name: (b.tail_local - b.head_local).normalized() for b in rig.data.bones}
WOLF = FORMA == "Fera"
LEG = ("coxa", "canela", "jarrete", "pe") if WOLF else ("coxa", "canela", "pe")
ARM = ("braco", "antebraco", "mao")
OUT = {".D": -1, ".E": 1}


def turn(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 3, 'Z') @ Matrix.Rotation(math.radians(y), 3, 'Y')
            @ Matrix.Rotation(math.radians(x), 3, 'X'))


def aim(angle, side=0.0):
    """Direção para baixo, com o ângulo para a frente (-Y) em graus."""
    a = math.radians(angle)
    return Vector((side, -math.sin(a), -math.cos(a)))


def pose(p):
    local = {n: turn(*p.get(n, (0, 0, 0))) for n in ("quadril", "barriga", "peito", "cabeca")}
    chest = local["quadril"] @ local["barriga"] @ local["peito"]
    for s in OUT:
        total = local["quadril"].copy()
        for part in LEG:
            n = part + s
            local[n] = DIR[n].rotation_difference(total.inverted() @ Vector(p[n]).normalized()).to_matrix()
            total = total @ local[n]
        total = Matrix.Identity(3)
        for part in ARM:
            n = part + s
            want = p.get(n)
            local[n] = DIR[n].rotation_difference(total.inverted() @ Vector(want).normalized()).to_matrix() if want else Matrix.Identity(3)
            total = total @ local[n]
    # Pano solto: a gravidade manda.
    base = chest if not WOLF else local["quadril"]
    one, two = p.get("capa", (0, 0))
    local["capa1"] = base.inverted() @ turn(one)
    local["capa2"] = turn(two - one)
    return {n: (REST[n].inverted() @ m @ REST[n]).to_quaternion() for n, m in local.items()}


body = bpy.data.objects[FORMA]
me = body.data
outline = body.modifiers["Contorno"]


def corners(m):
    p = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)


CAPE = {g.index for g in body.vertex_groups if g.name.startswith("capa")}
STIFF = np.array([not any(g.group in CAPE for g in v.groups) for v in me.vertices])
FLOOR = corners(me)[:, 2].min()


def lowest():
    """O ponto mais baixo do corpo nesta pose, sem contar a capa."""
    outline.show_viewport = False
    bpy.context.view_layer.update()
    z = corners(body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data)[STIFF, 2].min()
    return z


def make(name, keys, length):
    old = bpy.data.actions.get(PREFIX + name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(PREFIX + name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    last = {}
    for frame, p in keys:
        for n, q in pose(p).items():
            b = rig.pose.bones[n]
            b.rotation_mode = 'QUATERNION'
            if n in last and last[n].dot(q) < 0:
                q = -q
            last[n] = q
            b.rotation_quaternion = q
            b.keyframe_insert("rotation_quaternion", frame=frame)
        x, y, z = p.get("lugar", (0, 0, 0))
        b = rig.pose.bones["quadril"]
        b.location = REST["quadril"].inverted() @ Vector((x, y, 0))
        b.location = REST["quadril"].inverted() @ Vector((x, y, z + FLOOR - lowest()))
        b.keyframe_insert("location", frame=frame)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, length


def ease(t):
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    """Entre duas poses."""
    out = {}
    for k in set(a) | set(b):
        u, v = a.get(k), b.get(k)
        if u is None or v is None:
            u = v = u if v is None else v
            if k in ("quadril", "barriga", "peito", "cabeca", "capa", "lugar"):
                u, v = a.get(k, (0,) * len(u)), b.get(k, (0,) * len(v))
        out[k] = tuple(m + (n - m) * t for m, n in zip(u, v))
    return out


def blend(marks, every=2):
    """Poses marcadas em alguns quadros viram um movimento suave."""
    keys = []
    for (f0, a), (f1, b) in zip(marks, marks[1:]):
        for f in range(f0, f1, every):
            keys.append((f, mix(a, b, ease((f - f0) / (f1 - f0)))))
    keys.append(marks[-1])
    return keys


def leg(s, thigh, knee, ankle=0.0, hock=45.0, spread=0.06):
    x = OUT[s] * spread
    p = {"coxa" + s: tuple(aim(thigh, x)), "canela" + s: tuple(aim(thigh - knee, x * 0.4))}
    if WOLF:
        p["jarrete" + s] = tuple(aim(thigh - knee + hock, x * 0.4))
    # O pé fica no chão, com a ponta para a frente; ankle positivo levanta a ponta.
    a = math.radians(ankle - (17 if WOLF else 24))
    p["pe" + s] = (OUT[s] * 0.14, -math.cos(a), math.sin(a))
    return p


def cycle(t, swing, bend, low_bend, push):
    """Uma perna: 60% do tempo no chão, indo para trás; 40% no ar, voltando dobrada."""
    t %= 1
    if t < 0.6:
        u = t / 0.6
        return swing * (1 - 2 * u), low_bend + 6 * math.sin(math.pi * u), (12 * max(0, 1 - u * 5) - push * max(0, (u - 0.7) / 0.3))
    u = (t - 0.6) / 0.4
    return -swing + 2 * swing * ease(u), low_bend + bend * math.sin(math.pi * min(1, u * 1.1)) ** 1.2, -push * max(0, 1 - u * 2) + 12 * max(0, u * 2 - 1)


if not WOLF:
    # --- Anda: devagar, ombros caídos, olhando por baixo do cabelo --------------------
    def walk(t):
        p = {}
        for s, off in ((".D", 0.0), (".E", 0.5)):
            th, kn, an = cycle(t + off, 15, 42, 7, 30)
            p.update(leg(s, th, kn, an))
        w = math.cos(2 * math.pi * t)
        p.update({"quadril": (3, 1.5 * w, 5 * w), "barriga": (3, 0, -4 * w), "peito": (7, -1.5 * w, -7 * w), "cabeca": (3, 0, 5 * w),
                  "lugar": (0.012 * math.sin(2 * math.pi * t), 0, 0)})
        for s, k in ((".D", -1), (".E", 1)):
            a = 5 + 13 * w * k
            p["braco" + s] = tuple(aim(a, OUT[s] * 0.30))
            p["antebraco" + s] = tuple(aim(a + 20 + 8 * w * k, OUT[s] * 0.10))
            p["mao" + s] = tuple(aim(a + 26, OUT[s] * 0.02))
        p["capa"] = (7 + 3 * math.sin(4 * math.pi * t), 13 + 5 * math.sin(4 * math.pi * t - 1.2))
        return p
    make("anda", [(f, walk(f / 32)) for f in range(0, 33, 2)], 32)

    # --- Vira: a dor começa no peito, ele se dobra, treme e cai agachado ---------------
    stand = {**leg(".D", 6, 14), **leg(".E", -6, 10), "barriga": (3, 0, 0), "peito": (6, 0, 0), "capa": (4, 6),
             "braco.D": tuple(aim(8, -0.3)), "antebraco.D": tuple(aim(28, -0.1)), "braco.E": tuple(aim(8, 0.3)), "antebraco.E": tuple(aim(28, 0.1))}
    clutch = {**leg(".D", 24, 50, spread=0.16), **leg(".E", 8, 42, spread=0.16), "quadril": (8, 0, 0), "barriga": (20, 0, 0), "peito": (22, 0, 5), "cabeca": (18, 0, 0),
              "braco.D": (-0.45, -0.55, -0.70), "antebraco.D": (0.72, -0.62, 0.30), "mao.D": (0.85, -0.35, 0.40),
              "braco.E": (0.45, -0.55, -0.70), "antebraco.E": (-0.72, -0.62, 0.20), "mao.E": (-0.85, -0.35, 0.30), "capa": (-6, -4)}
    arch = {**leg(".D", 30, 62, spread=0.20), **leg(".E", 12, 55, spread=0.20), "quadril": (2, 0, 0), "barriga": (-14, 0, 0), "peito": (-20, 0, -4), "cabeca": (-34, 0, 0),
            "braco.D": (-0.88, 0.10, -0.45), "antebraco.D": (-0.55, -0.75, 0.10), "mao.D": (-0.40, -0.85, 0.35),
            "braco.E": (0.88, 0.10, -0.45), "antebraco.E": (0.55, -0.75, 0.10), "mao.E": (0.40, -0.85, 0.35), "capa": (14, 24)}
    crouch = {**leg(".D", 62, 112, spread=0.24), **leg(".E", 42, 108, -14, spread=0.24), "quadril": (22, 0, 0), "barriga": (24, 0, 0), "peito": (26, 0, 0), "cabeca": (16, 0, 0),
              "braco.D": (-0.50, -0.45, -0.75), "antebraco.D": (-0.10, -0.45, -0.88), "mao.D": (0.0, -0.75, -0.65),
              "braco.E": (0.50, -0.45, -0.75), "antebraco.E": (0.10, -0.45, -0.88), "mao.E": (0.0, -0.75, -0.65), "capa": (10, 4)}
    make("vira", blend([(0, stand), (6, clutch), (8, {**clutch, "peito": (18, 6, -6)}), (14, arch), (21, crouch)], 1), 21)

    # --- Morre: joelhos no chão, depois de bruços -------------------------------------
    knees = {**leg(".D", 8, 96, -70, spread=0.14), **leg(".E", 0, 92, -70, spread=0.14), "quadril": (4, 0, 0), "barriga": (6, 0, 0), "peito": (12, 0, 6), "cabeca": (22, 0, 8),
             "lugar": (0, -0.04, 0), "capa": (6, 20), "braco.D": tuple(aim(4, -0.3)), "braco.E": tuple(aim(4, 0.3)), "antebraco.D": tuple(aim(12, -0.1)), "antebraco.E": tuple(aim(12, 0.1))}
    prone = {"coxa.D": (-0.16, 0.97, -0.10), "canela.D": (-0.05, 0.99, 0.05), "pe.D": (-0.1, 0.92, -0.30), "coxa.E": (0.20, 0.97, -0.10), "canela.E": (0.05, 0.99, 0.05), "pe.E": (0.1, 0.92, -0.30),
             "quadril": (82, 0, 6), "barriga": (4, 0, 0), "peito": (2, 0, 4), "cabeca": (-12, 0, 28), "lugar": (0, -0.38, 0), "capa": (84, 84),
             "braco.D": (-0.75, -0.10, 0.62), "antebraco.D": (0.10, -0.05, 0.98), "braco.E": (0.80, 0.0, -0.55), "antebraco.E": (0.45, 0.0, -0.88)}
    hurt = {**stand, "barriga": (-6, 0, 0), "peito": (-12, 0, 10), "cabeca": (-14, 0, 0), "capa": (10, 16)}
    make("morre", blend([(0, stand), (4, hurt), (13, knees), (17, {**knees, "peito": (18, 0, 6)}), (27, prone), (30, prone)], 1), 30)
else:
    # --- Corre: curvado, garras abertas, passadas longas -------------------------------
    def run(t):
        p = {}
        for s, off in ((".D", 0.0), (".E", 0.5)):
            u = (t + off) % 1
            th, kn, an = cycle(u * 0.6 / 0.44 if u < 0.44 else 0.6 + (u - 0.44) * 0.4 / 0.56, 29, 56, 46, 40)
            p.update(leg(s, th + 16, kn, an, 44 + 14 * math.sin(math.pi * u), 0.10))
        w = math.cos(2 * math.pi * t)
        fly = 0.05 * max(0, math.sin(4 * math.pi * t - 1.9))
        p.update({"quadril": (16, 2 * w, 8 * w), "barriga": (12, 0, -6 * w), "peito": (15, -2 * w, -12 * w), "cabeca": (-30, 0, 8 * w - 16), "lugar": (0, 0, fly)})
        for s, k in ((".D", -1), (".E", 1)):
            a = 12 + 44 * w * k
            p["braco" + s] = tuple(aim(a, OUT[s] * 0.55))
            p["antebraco" + s] = tuple(aim(a + 52 + 14 * w * k, OUT[s] * 0.15))
            p["mao" + s] = tuple(aim(a + 66, OUT[s] * -0.05))
        p["capa"] = (26 + 7 * math.sin(4 * math.pi * t), 44 + 12 * math.sin(4 * math.pi * t - 1.0))
        return p
    make("anda", [(f, run(f / 22)) for f in range(0, 23, 1)], 22)

    # --- Surge: levanta do chão, abre os braços e uiva -----------------------------------
    crouch = {**leg(".D", 78, 118, hock=70, spread=0.30), **leg(".E", 66, 114, hock=74, spread=0.30), "quadril": (26, 0, 0), "barriga": (22, 0, 0), "peito": (24, 0, 0), "cabeca": (4, 0, -12),
              "braco.D": (-0.50, -0.55, -0.68), "antebraco.D": (-0.10, -0.55, -0.83), "mao.D": (0.05, -0.80, -0.60),
              "braco.E": (0.50, -0.55, -0.68), "antebraco.E": (0.10, -0.55, -0.83), "mao.E": (-0.05, -0.80, -0.60), "capa": (12, 6)}
    howl = {**leg(".D", 34, 56, spread=0.34), **leg(".E", 24, 54, spread=0.34), "quadril": (-2, 0, 0), "barriga": (-10, 0, 0), "peito": (-16, 0, 0), "cabeca": (-42, 0, -14),
            "braco.D": (-0.88, 0.05, -0.38), "antebraco.D": (-0.62, -0.62, 0.30), "mao.D": (-0.30, -0.75, 0.55),
            "braco.E": (0.88, 0.05, -0.38), "antebraco.E": (0.62, -0.62, 0.30), "mao.E": (0.30, -0.75, 0.55), "capa": (10, 18)}
    make("surge", blend([(0, crouch), (7, howl), (9, {**howl, "cabeca": (-46, 0, -10)}), (12, howl), (15, run(0.0))], 1), 15)

    # --- Morre: recua, dobra os joelhos e tomba de bruços ---------------------------------
    hurt = {**howl, "cabeca": (-24, 0, 14), "peito": (-20, 0, 16), "lugar": (0, 0.06, 0)}
    knees = {**leg(".D", 40, 128, -50, 62, 0.28), **leg(".E", 30, 122, -50, 60, 0.28), "quadril": (18, 0, 0), "barriga": (18, 0, 0), "peito": (22, 0, 8), "cabeca": (20, 0, -6),
             "lugar": (0, -0.05, 0), "capa": (14, 26), "braco.D": tuple(aim(20, -0.45)), "braco.E": tuple(aim(20, 0.45)), "antebraco.D": tuple(aim(42, -0.1)), "antebraco.E": tuple(aim(42, 0.1))}
    prone = {"coxa.D": (-0.42, 0.88, -0.14), "canela.D": (-0.10, 0.98, 0.04), "jarrete.D": (0.0, 0.99, -0.06), "pe.D": (-0.1, 0.92, -0.25),
             "coxa.E": (0.60, 0.72, -0.14), "canela.E": (0.05, 0.98, 0.04), "jarrete.E": (0.0, 0.99, -0.06), "pe.E": (0.1, 0.92, -0.25),
             "quadril": (80, 0, -8), "barriga": (4, 0, 0), "peito": (0, 0, -6), "cabeca": (-26, 0, 20), "lugar": (0, -0.42, 0), "capa": (84, 88),
             "braco.D": (-0.72, -0.15, 0.62), "antebraco.D": (-0.10, -0.05, 0.98), "braco.E": (0.86, 0.0, -0.42), "antebraco.E": (0.50, 0.05, -0.85)}
    make("morre", blend([(0, run(0.25)), (5, hurt), (14, knees), (17, {**knees, "peito": (28, 0, 8)}), (26, prone), (30, prone)], 1), 30)

# --- Conferência: nenhum triângulo pode esticar em nenhum quadro. Os poucos que esticam são trapos presos a duas partes. ---
tri = np.array([list(p.vertices) for p in me.polygons])
P = corners(me)
rest = np.stack([np.linalg.norm(P[tri[:, i]] - P[tri[:, i - 1]], axis=1) for i in range(3)], 1)
bad = np.zeros(len(tri), bool)
for a in [a for a in bpy.data.actions if a.name.startswith(PREFIX)]:
    rig.animation_data.action = a
    for f in range(0, int(a.frame_end) + 1, 2):
        scene.frame_set(f)
        Q = corners(body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data)
        now = np.stack([np.linalg.norm(Q[tri[:, i]] - Q[tri[:, i - 1]], axis=1) for i in range(3)], 1)
        bad |= ((now > 2.4 * rest) & (now > 0.07) & (now - rest > 0.05)).any(1)
parts = np.empty(len(me.vertices), dtype=np.int32)
me.attributes["parte"].data.foreach_get("value", parts)
mixed = (parts[tri] != parts[tri[:, :1]]).any(1)
inside = int((bad & ~mixed).sum())  # dentro de uma parte só, dobra é dobra: fica (na fera, eram só os dentes do colar)
if not WOLF:
    bad &= mixed
bm = bmesh.new()
bm.from_mesh(me)
bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(bad)[0]], context='FACES')
# Retalhos de capa que sobraram soltos no ar; no homem, também os que ficaram perto dos braços.
LOOSE = (5,) if WOLF else (1, 2, 5)
seen, scraps = set(), []
for f in bm.faces:
    if f in seen:
        continue
    island, stack = [], [f]
    seen.add(f)
    while stack:
        g = stack.pop()
        island.append(g)
        for v in g.verts:
            for h in v.link_faces:
                if h not in seen:
                    seen.add(h)
                    stack.append(h)
    if len(island) < 45 and any(v[bm.verts.layers.int["parte"]] in LOOSE for g in island for v in g.verts):
        scraps += island
bmesh.ops.delete(bm, geom=scraps, context='FACES')
bm.to_mesh(me)
bm.free()
outline.show_viewport = True

rig.animation_data.action = bpy.data.actions[PREFIX + "anda"]
# Quanto o pé anda para trás enquanto está no chão: é o que o corpo deve avançar por ciclo, para não escorregar.
length = int(rig.animation_data.action.frame_end)
track = []
for f in range(length + 1):
    scene.frame_set(f)
    b = rig.pose.bones["pe.D"]
    track.append((b.head.y, b.head.z))
low = min(z for _, z in track)
speeds = [b[0] - a[0] for a, b in zip(track, track[1:]) if max(a[1], b[1]) < low + 0.035 and b[0] > a[0]]
scene.frame_set(0)
result = {"animacoes": [a.name for a in bpy.data.actions if a.name.startswith(PREFIX)], "passada": round(sorted(speeds)[len(speeds) // 2] * length, 3), "quadros_no_chao": len(speeds), "esticados": int(bad.sum()), "dobras": inside, "retalhos": len(scraps)}
