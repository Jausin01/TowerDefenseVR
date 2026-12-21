# Bispo, etapa 5: as quatro animações dos heróis. O "arremesso" dele é a badalada, porque ele não ataca.
import bpy, math
from mathutils import Matrix, Vector

rig = bpy.data.objects["Bispo ossos"]
bpy.data.scenes["TDVR Bispo"].render.fps = 30
REST = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
DIR = {b.name: (b.tail_local - b.head_local).normalized() for b in rig.data.bones}
TURNS = ("quadril", "barriga", "peito", "cabeca", "saia.F", "saia.T")
CHAIN = {"D": ("braco.D", "antebraco.D", "mao.D"), "E": ("braco.E", "antebraco.E", "mao.E")}
PREFIX = "bis_"


def turn(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 3, 'Z') @ Matrix.Rotation(math.radians(y), 3, 'Y')
            @ Matrix.Rotation(math.radians(x), 3, 'X'))


def swing(a, b):
    return a.rotation_difference(Vector(b).normalized()).to_matrix()


def pose(p):
    """Braços recebem direções; sino e fita recebem quanto balançam em relação à vertical."""
    local = {n: turn(*p.get(n, (0, 0, 0))) for n in TURNS}
    body = local["quadril"] @ local["barriga"] @ local["peito"]
    for side, names in CHAIN.items():
        total = Matrix.Identity(3)
        for n in names:
            want = p.get(n)
            local[n] = swing(DIR[n], total.inverted() @ Vector(want)) if want else Matrix.Identity(3)
            total = total @ local[n]
        if side == "D":
            # Pendurados: a gravidade manda, não a mão.
            for n in ("sino", "fita"):
                local[n] = (body @ total).inverted() @ turn(*p.get(n, (0, 0, 0)))
    return {n: (REST[n].inverted() @ m @ REST[n]).to_quaternion() for n, m in local.items()}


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
        b = rig.pose.bones["quadril"]
        b.location = REST["quadril"].inverted() @ Vector(p.get("lugar", (0, 0, 0)))
        b.keyframe_insert("location", frame=frame)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, length


def mix(base, **more):
    return {**base, **{k.replace("_", "."): v for k, v in more.items()}}


ARMS = {n: tuple(DIR[n]) for names in CHAIN.values() for n in names}
# --- Parado: solene, respira devagar; o sino oscila de leve -----------------------
a = dict(ARMS)
b = mix(ARMS, peito=(-2.5, 0, 2), barriga=(-1, 0, 0), cabeca=(3, 0, 10), lugar=(0, 0, 0.010), sino=(5, 2, 0), fita=(4, 0, 0), saia_F=(-1.5, 0, 0), saia_T=(2, 0, 0))
c = mix(ARMS, peito=(1, 0, -1), cabeca=(4, 0, -9), sino=(-4, -2, 0), fita=(-4, 1, 0), saia_F=(2, 0, 0), saia_T=(-2, 0, 0))
make("parado", [(0, a), (22, b), (44, c), (66, mix(b, cabeca=(1, 0, -4), sino=(3, -1, 0))), (90, a)], 90)

# --- Pronto: sino à frente, a outra mão abençoa ------------------------------------
ready = {"lugar": (0, -0.01, -0.01), "peito": (-3, 0, 6), "cabeca": (2, 0, -6),
         "braco.D": (-0.42, -0.62, -0.66), "antebraco.D": (-0.22, -0.90, 0.38), "mao.D": (-0.10, -0.97, 0.20),
         "braco.E": (0.40, -0.45, -0.80), "antebraco.E": (0.12, -0.72, 0.68), "mao.E": (0.0, -0.35, 0.94),
         "sino": (13, -4, 0), "saia.F": (-3, 0, 0), "saia.T": (3, 0, 0)}
sway = mix(ready, lugar=(0, -0.01, -0.018), sino=(21, -4, 0), fita=(7, 3, 0), peito=(-4, 0, 5))
back = mix(ready, sino=(5, -4, 0), fita=(-6, -3, 0))
make("pronto", [(0, ready), (8, sway), (22, back), (30, ready)], 30)

# --- Badalada: levanta, desce com força e o sino passa do ponto duas vezes ----------
lift = mix(ready, lugar=(0, 0.02, 0.012), barriga=(-4, 0, 0), peito=(-9, 0, 12), cabeca=(-8, 0, -8), sino=(30, -4, 0), fita=(18, 0, 0),
           braco_D=(-0.46, -0.80, 0.10), antebraco_D=(-0.10, -0.62, 0.78), mao_D=(-0.05, -0.75, 0.65), saia_F=(3, 0, 0), saia_T=(-3, 0, 0))
strike = mix(ready, lugar=(0, -0.03, -0.045), quadril=(3, 0, 0), barriga=(5, 0, 0), peito=(7, 0, -2), cabeca=(-6, 0, 2), sino=(-42, -4, 0), fita=(-34, 0, 0),
             braco_D=(-0.36, -0.72, -0.60), antebraco_D=(-0.16, -0.98, 0.10), mao_D=(-0.08, -0.98, -0.15), saia_F=(-9, 0, 0), saia_T=(9, 0, 0))
swing_back = mix(strike, lugar=(0, -0.02, -0.03), sino=(44, -4, 0), fita=(20, 0, 0), peito=(3, 0, 2), saia_F=(-2, 0, 0), saia_T=(3, 0, 0))
again = mix(ready, sino=(-16, -4, 0), fita=(-20, 0, 0))
make("arremesso", [(0, ready), (6, lift), (11, strike), (17, swing_back), (24, again), (31, mix(ready, sino=(26, -4, 0), fita=(9, 0, 0))), (38, ready)], 38)

# --- Pânico: curvado, agarra a mitra com a mão livre, o sino treme --------------------
fear = {"lugar": (0, 0.03, -0.11), "quadril": (5, 0, 0), "barriga": (13, 0, 0), "peito": (18, 0, 0), "cabeca": (14, 0, 0),
        "braco.D": (-0.40, -0.40, -0.82), "antebraco.D": (0.30, -0.92, 0.10), "mao.D": (0.35, -0.90, 0.0),
        "braco.E": (0.42, -0.82, 0.38), "antebraco.E": (-0.52, 0.12, 0.85), "mao.E": (-0.62, 0.55, 0.55),
        "saia.F": (-9, 0, 0), "saia.T": (8, 0, 0)}
left = mix(fear, cabeca=(16, 4, 14), peito=(19, 3, 4), lugar=(0.012, 0.03, -0.115), sino=(12, 14, 0), fita=(8, 8, 0))
right = mix(fear, cabeca=(16, -4, -14), peito=(19, -3, -4), lugar=(-0.012, 0.03, -0.115), sino=(-10, -14, 0), fita=(-6, -8, 0))
make("panico", [(f, left if (f // 3) % 2 == 0 else right) for f in range(0, 25, 3)], 24)
rig.animation_data.action = bpy.data.actions[PREFIX + "parado"]
bpy.context.scene.frame_set(0)
result = {"animacoes": [x.name for x in bpy.data.actions if x.name.startswith(PREFIX)]}
