# Padre, etapa 5: quatro animações, a 30 quadros por segundo.
# parado (volta), pronto (volta, estaca erguida), arremesso (começa e termina em pronto), panico (volta).
import bpy, math
from mathutils import Matrix, Quaternion, Vector

rig = bpy.data.objects["Padre ossos"]
bpy.context.scene.render.fps = 30
REST = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
DIR = {b.name: (b.tail_local - b.head_local).normalized() for b in rig.data.bones}
# O modelo olha para -Y; a direita dele é -X. x inclina para a frente, y para o lado, z gira.
TURNS = ("quadril", "barriga", "peito", "cabeca", "saia.F", "saia.T")
CHAIN = {"D": ("braco.D", "antebraco.D", "mao.D"), "E": ("braco.E", "antebraco.E", "mao.E")}


def turn(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 3, 'Z') @ Matrix.Rotation(math.radians(y), 3, 'Y')
            @ Matrix.Rotation(math.radians(x), 3, 'X'))


def swing(rest, wanted):
    return rest.rotation_difference(Vector(wanted).normalized()).to_matrix()


def pose(p):
    """Um dicionário de pose vira rotações locais. Braços e estaca recebem direções, no espaço do peito."""
    local = {n: turn(*p.get(n, (0, 0, 0))) for n in TURNS}
    for side, names in CHAIN.items():
        total = Matrix.Identity(3)
        for n in names:
            want = p.get(n)
            if want is None:
                local[n] = Matrix.Identity(3)
                continue
            local[n] = swing(DIR[n], total.inverted() @ Vector(want))
            total = total @ local[n]
        if side == "D":
            local["estaca"] = swing(DIR["estaca"], total.inverted() @ Vector(p["estaca"])) if "estaca" in p else Matrix.Identity(3)
    return {n: (REST[n].inverted() @ m @ REST[n]).to_quaternion() for n, m in local.items()}


def make(name, keys, length):
    act = bpy.data.actions.get(name)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new(name)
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
        b = rig.pose.bones["estaca"]
        b.scale = (p.get("tamanho", 1),) * 3
        b.keyframe_insert("scale", frame=frame)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, length
    act.use_cyclic = keys[0][1] is keys[-1][1]


def mix(base, **more):
    return {**base, **{k.replace("_", "."): v for k, v in more.items()}}


# --- Parado: respira, a cabeça vigia de um lado e do outro -------------------
REST_ARM = {"braco.D": tuple(DIR["braco.D"]), "antebraco.D": tuple(DIR["antebraco.D"]), "mao.D": tuple(DIR["mao.D"]),
            "braco.E": tuple(DIR["braco.E"]), "antebraco.E": tuple(DIR["antebraco.E"]), "mao.E": tuple(DIR["mao.E"])}
a = dict(REST_ARM)
b = mix(REST_ARM, peito=(-3, 0, 2), barriga=(-1, 0, 0), cabeca=(2, 0, 12), lugar=(0, 0, 0.012), saia_F=(-1.5, 0, 0), saia_T=(2, 0, 0))
b["braco.D"] = (-0.36, 0.04, -0.93)
b["braco.E"] = (0.34, 0.04, -0.94)
c = mix(REST_ARM, peito=(1, 0, -1), cabeca=(1, 0, -10), saia_F=(2, 0, 0), saia_T=(-2, 0, 0))
make("parado", [(0, a), (22, b), (44, c), (66, mix(b, cabeca=(0, 0, -6))), (90, a)], 90)

# --- Pronto: estaca erguida atrás da cabeça, a outra mão mira ----------------
ready = {"lugar": (0, 0.03, -0.05), "quadril": (3, 0, -14), "barriga": (0, 0, -10), "peito": (-7, 4, -14), "cabeca": (4, 0, 34),
         "braco.D": (-0.80, 0.42, 0.42), "antebraco.D": (-0.10, 0.22, 0.97), "mao.D": (0.05, -0.10, 1.0), "estaca": (0.42, -0.88, 0.05),
         "braco.E": (0.34, -0.80, -0.32), "antebraco.E": (-0.25, -0.95, 0.12), "mao.E": (-0.25, -0.95, 0.05),
         "saia.F": (-5, 0, 0), "saia.T": (5, 0, 0)}
tense = mix(ready, lugar=(0, 0.04, -0.065), peito=(-9, 4, -17), saia_F=(-3, 0, 0), saia_T=(3, 0, 0))
make("pronto", [(0, ready), (15, tense), (30, ready)], 30)

# --- Arremesso: a estaca sai no quadro 2; o jogo desenha a que voa --------------
release = {"lugar": (0, -0.08, -0.07), "quadril": (8, 0, 12), "barriga": (8, 0, 12), "peito": (14, -4, 20), "cabeca": (-14, 0, -30),
           "braco.D": (-0.30, -0.92, 0.25), "antebraco.D": (0.05, -0.99, 0.02), "mao.D": (0.05, -0.95, -0.25), "estaca": (0, -1, 0),
           "braco.E": (0.62, 0.40, -0.66), "antebraco.E": (0.45, 0.25, -0.85), "mao.E": (0.4, 0.1, -0.9),
           "saia.F": (-14, 0, 0), "saia.T": (14, 0, 0)}
follow = mix(release, lugar=(0, -0.10, -0.10), quadril=(10, 0, 18), barriga=(12, 0, 14), peito=(20, -4, 24), cabeca=(-24, 0, -38),
             braco_D=(0.10, -0.80, -0.58), antebraco_D=(0.50, -0.72, -0.48), mao_D=(0.5, -0.5, -0.7), saia_F=(4, 0, 0), saia_T=(22, 0, 0), tamanho=0.001)
# Busca outra estaca na bolsa da cintura, do lado esquerdo.
fetch = mix(follow, lugar=(0, -0.02, -0.05), quadril=(4, 0, 2), barriga=(4, 0, 4), peito=(6, 0, 6), cabeca=(2, 0, -6),
            braco_D=(-0.18, -0.52, -0.83), antebraco_D=(0.86, -0.50, -0.05), mao_D=(0.9, -0.4, -0.2), estaca=(0.6, -0.5, -0.6),
            braco_E=(0.45, 0.1, -0.88), antebraco_E=(0.2, -0.45, -0.86), mao_E=(0.1, -0.5, -0.85), saia_F=(5, 0, 0), saia_T=(-4, 0, 0))
lift = mix(ready, tamanho=1.0, lugar=(0, 0.01, -0.03), quadril=(2, 0, -8), barriga=(0, 0, -4), peito=(-2, 2, -6), cabeca=(2, 0, 16),
           braco_D=(-0.72, -0.35, 0.10), antebraco_D=(0.15, -0.45, 0.88), mao_D=(0.1, -0.4, 0.9), estaca=(0.3, -0.7, 0.64))
make("arremesso", [(0, ready), (2, mix(release, tamanho=1.0)), (3, mix(release, tamanho=0.001)), (5, follow), (9, fetch), (10, mix(fetch, tamanho=1.0)), (13, lift), (16, ready)], 16)

# --- Pânico: larga a estaca, encolhido, braços na cabeça, tremendo ------------------------------
fear = {"lugar": (0, 0.05, -0.16), "quadril": (6, 0, 0), "barriga": (16, 0, 0), "peito": (20, 0, 0), "cabeca": (16, 0, 0),
        "braco.D": (-0.60, -0.50, 0.55), "antebraco.D": (0.72, 0.15, 0.62), "mao.D": (0.85, 0.45, 0.10), "tamanho": 0.001,
        "braco.E": (0.60, -0.50, 0.55), "antebraco.E": (-0.72, 0.15, 0.62), "mao.E": (-0.85, 0.45, 0.10),
        "saia.F": (-10, 0, 0), "saia.T": (8, 0, 0)}
left = mix(fear, cabeca=(18, 4, 16), peito=(21, 3, 4), lugar=(0.012, 0.05, -0.165))
right = mix(fear, cabeca=(18, -4, -16), peito=(21, -3, -4), lugar=(-0.012, 0.05, -0.165))
keys = [(0, left)]
for i, f in enumerate(range(3, 24, 3)):
    keys.append((f, right if i % 2 == 0 else mix(left, cabeca=(20, 2, 8))))
keys.append((24, left))
make("panico", keys, 24)
rig.animation_data.action = bpy.data.actions["parado"]
bpy.context.scene.frame_set(0)
result = {"animacoes": [a.name for a in bpy.data.actions]}
