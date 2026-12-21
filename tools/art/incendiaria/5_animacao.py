# Incendiária, etapa 5: as mesmas quatro animações do Padre (o "arremesso" dela é o jato de fogo), a 30 quadros por segundo.
import bpy, math
from mathutils import Matrix, Vector

rig = bpy.data.objects["Incendiaria ossos"]
bpy.data.scenes["TDVR Incendiaria"].render.fps = 30
REST = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}
# Para onde a arma aponta: a frente dela no jogo.
AIM = math.radians(68.7)
G = Vector((math.sin(AIM), -math.cos(AIM), 0))
SIDE = Vector((0, 0, 1)).cross(G)
PREFIX = "inc_"


def turn(lean=0, roll=0, yaw=0):
    """lean inclina para a frente, roll para o lado, yaw gira."""
    return (Matrix.Rotation(math.radians(yaw), 3, 'Z') @ Matrix.Rotation(math.radians(roll), 3, G)
            @ Matrix.Rotation(math.radians(lean), 3, SIDE))


def make(name, keys, length):
    old = bpy.data.actions.get(PREFIX + name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(PREFIX + name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    for frame, p in keys:
        for n in ("quadril", "barriga", "peito", "cabeca", "arma", "capa"):
            b = rig.pose.bones[n]
            b.rotation_mode = 'QUATERNION'
            b.rotation_quaternion = (REST[n].inverted() @ turn(*p.get(n, (0, 0, 0))) @ REST[n]).to_quaternion()
            b.keyframe_insert("rotation_quaternion", frame=frame)
        for n, key in (("quadril", "lugar"), ("arma", "coice")):
            fwd, side, high = p.get(key, (0, 0, 0))
            rig.pose.bones[n].location = REST[n].inverted() @ (G * fwd + SIDE * side + Vector((0, 0, high)))
            rig.pose.bones[n].keyframe_insert("location", frame=frame)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, length


# --- Parada: arma baixa, respira e vigia -----------------------------------
a = {"arma": (7, 0, -4), "cabeca": (0, 0, 0), "peito": (0, 0, 0)}
b = {"arma": (4, 0, -3), "cabeca": (-2, 0, 16), "peito": (-3, 0, 2), "barriga": (-1, 0, 0), "lugar": (0, 0, 0.010), "capa": (3, 0, 0)}
c = {"arma": (8, 0, -5), "cabeca": (1, 0, -12), "peito": (1, 0, -2), "capa": (-3, 1, 0)}
make("parado", [(0, a), (22, b), (44, c), (66, {**b, "cabeca": (0, 0, -4)}), (90, a)], 90)
# --- Pronta: cano na horizontal, corpo jogado para a frente ------------------
ready = {"lugar": (0.03, 0, -0.035), "quadril": (3, 0, 0), "barriga": (4, 0, 0), "peito": (5, 0, 0), "cabeca": (-4, 0, 24), "arma": (-28, 0, 0), "capa": (6, 0, 0)}
tense = {**ready, "lugar": (0.035, 0, -0.045), "arma": (-26, 0, 2), "peito": (6, 0, 1), "capa": (3, 0, 0)}
make("pronto", [(0, ready), (15, tense), (30, ready)], 30)
# Com todas as melhorias ela atira a cada 0,35 s: o disparo tem de caber em 10 quadros.
# --- Fogo: o coice joga para trás e ela segura o jato, tremendo -----------------
kick = {"lugar": (-0.045, 0, -0.03), "quadril": (-2, 0, 0), "barriga": (-5, 0, 0), "peito": (-7, 0, -4), "cabeca": (8, 0, 22), "arma": (-24, 0, 0), "coice": (-0.045, 0, 0.012), "capa": (9, 0, 0)}
hold = {"lugar": (-0.01, 0, -0.05), "quadril": (3, 0, 0), "barriga": (3, 0, 2), "peito": (4, 0, 3), "cabeca": (0, 0, 22), "arma": (-29, 0, 4), "coice": (-0.015, 0, 0), "capa": (13, 0, 0)}
shake = [{**hold, "arma": (-29 + s * 1.6, 0, 4 - i * 2), "coice": (-0.015 - 0.010 * (i % 2), 0, 0.006 * s), "capa": (12 - 3 * i, 0, 0)} for i, s in enumerate((1, -1, 1))]
make("arremesso", [(0, ready), (2, kick), (4, hold), (5, shake[0]), (7, shake[1]), (8, shake[2]), (10, ready)], 10)
# --- Pânico: encolhe atrás da arma e vira o rosto ------------------------------
fear = {"lugar": (-0.05, 0, -0.10), "quadril": (4, 0, 0), "barriga": (12, 0, 0), "peito": (17, 0, -8), "cabeca": (20, 0, -26), "arma": (4, 0, -14), "coice": (-0.03, 0, 0.03), "capa": (-10, 0, 0)}
left = {**fear, "cabeca": (22, 4, -18), "peito": (18, 3, -5), "arma": (2, 3, -12), "lugar": (-0.05, 0.012, -0.105)}
right = {**fear, "cabeca": (22, -4, -34), "peito": (18, -3, -11), "arma": (6, -3, -16), "lugar": (-0.05, -0.012, -0.105)}
make("panico", [(f, left if (f // 3) % 2 == 0 else right) for f in range(0, 25, 3)], 24)
rig.animation_data.action = bpy.data.actions[PREFIX + "parado"]
result = {"animacoes": [a.name for a in bpy.data.actions]}
