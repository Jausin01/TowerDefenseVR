# Condessa: "anda" (desliza, com o vestido ondulando) e "morre" (abre os braços e some na fumaça de onde saem os morcegos).
# Morcego: "anda" (voa) e "morre" (fecha as asas e cai).
import bpy, math
from mathutils import Matrix, Vector

exec(open("C:/MyProjects/TDVR/tools/art/vampira/formas.py", encoding="utf-8").read())
PREFIX = TUDO[FORMA]["prefixo"]
scene = bpy.data.scenes[CENA]
bpy.context.window.scene = scene
scene.render.fps = 30
rig = bpy.data.objects[FORMA + " ossos"]
REST = {b.name: b.matrix_local.to_3x3() for b in rig.data.bones}


def turn(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 3, 'Z') @ Matrix.Rotation(math.radians(y), 3, 'Y')
            @ Matrix.Rotation(math.radians(x), 3, 'X'))


def make(name, keys, length):
    """Cada pose: osso -> giro em graus nos eixos do mundo (X positivo inclina para a frente); "lugar" e "tamanho" valem para o corpo todo."""
    old = bpy.data.actions.get(PREFIX + name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(PREFIX + name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    for frame, p in keys:
        for b in rig.pose.bones:
            b.rotation_mode = 'QUATERNION'
            r = REST[b.name]
            b.rotation_quaternion = (r.inverted() @ turn(*p.get(b.name, (0, 0, 0))) @ r).to_quaternion()
            b.keyframe_insert("rotation_quaternion", frame=frame)
        b = rig.pose.bones["quadril"]
        b.location = REST["quadril"].inverted() @ Vector(p.get("lugar", (0, 0, 0)))
        b.keyframe_insert("location", frame=frame)
        b.scale = (p.get("tamanho", 1),) * 3
        b.keyframe_insert("scale", frame=frame)
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, length


def mix(a, b, t):
    t = t * t * (3 - 2 * t)
    out = {}
    for k in set(a) | set(b):
        if k == "tamanho":
            out[k] = a.get(k, 1) + (b.get(k, 1) - a.get(k, 1)) * t
        else:
            out[k] = tuple(m + (n - m) * t for m, n in zip(a.get(k, (0, 0, 0)), b.get(k, (0, 0, 0))))
    return out


def blend(marks):
    keys = []
    for (f0, a), (f1, b) in zip(marks, marks[1:]):
        keys += [(f, mix(a, b, (f - f0) / (f1 - f0))) for f in range(f0, f1)]
    return keys + [marks[-1]]


if FORMA == "Vampira":
    def glide(t):
        s = lambda phase=0.0, k=1: math.sin(2 * math.pi * (k * t + phase))
        return {
            "lugar": (0.012 * s(), 0, 0.035 + 0.012 * s(0.1, 2)),
            "quadril": (3, 1.5 * s(), 4 * s(0.25)), "barriga": (1, -1.5 * s(), -2 * s(0.25)), "peito": (2 + 1.5 * s(0.0, 2), 0, -3 * s(0.25)),
            "cabeca": (-4 + 1.5 * s(0.1, 2), 0, 1 * s(0.25)),
            "braco.D": (5 * s(0.25), 3, 0), "antebraco.D": (-6 + 4 * s(0.15), 0, 0), "mao.D": (-5 + 6 * s(0.05), 0, 0),
            "braco.E": (-2 * s(0.25), -2, 0), "antebraco.E": (4 * s(0.05), 0, 3 * s(0.1)), "mao.E": (6 * s(-0.1), 0, 6 * s(-0.05)),
            "coxa": (6 - 9 * s(0.25), 0, 0), "canela": (4 + 7 * s(0.10), 0, 0), "pe": (6 * s(0.0), 0, 0),
            # O vestido atrasa em relação ao corpo, e a barra atrasa mais.
            "saiaF1": (3 - 6 * s(0.18), 0, 0), "saiaF2": (5 - 7 * s(0.02), 0, 0),
            "saiaD1": (4 + 3 * s(0.0, 2), 3 + 3 * s(-0.1), 0), "saiaD2": (6 + 4 * s(-0.12, 2), 3 + 5 * s(-0.25), 0),
            "saiaE1": (4 + 3 * s(0.3, 2), -3 + 3 * s(-0.1), 0), "saiaE2": (6 + 4 * s(0.18, 2), -3 + 5 * s(-0.25), 0),
            "saiaT1": (7 + 3 * s(-0.1, 2), 3 * s(-0.1), 0), "saiaT2": (9 + 5 * s(-0.25, 2), 5 * s(-0.25), 0),
        }
    make("anda", [(f, glide(f / 40)) for f in range(0, 41, 2)], 40)
    burst = {"lugar": (0, 0, 0.22), "quadril": (-8, 0, 0), "barriga": (-10, 0, 0), "peito": (-14, 0, 0), "cabeca": (-26, 0, 0),
             "braco.D": (-10, 58, 0), "antebraco.D": (-20, 20, 0), "mao.D": (-20, 0, 0), "braco.E": (-10, -50, 0), "antebraco.E": (15, -45, 0), "mao.E": (10, -10, 0),
             "coxa": (10, 0, 0), "canela": (25, 0, 0), "saiaF1": (-10, 0, 0), "saiaF2": (-8, 0, 0), "saiaD1": (0, 14, 0), "saiaD2": (0, 12, 0),
             "saiaE1": (0, -14, 0), "saiaE2": (0, -12, 0), "saiaT1": (14, 0, 0), "saiaT2": (14, 0, 0)}
    gone = {**burst, "lugar": (0, 0, 0.75), "tamanho": 0.02, "quadril": (-8, 0, 150)}
    make("morre", blend([(0, glide(0)), (7, burst), (10, {**burst, "cabeca": (-32, 0, 0)}), (16, gone)]), 16)
else:
    def fly(t):
        s = lambda phase=0.0, k=1: math.sin(2 * math.pi * (k * t + phase))
        beat = 26 + 40 * s(0.25)  # graus para baixo: começa embaixo
        lag = 14 + 34 * s(0.08)
        return {
            "lugar": (0, 0, 0.55 + 0.07 * s(-0.02)),
            "quadril": (26 + 5 * s(0.0), 0, 0), "cabeca": (-42 - 5 * s(0.0), 0, -34),
            "asa1.D": (0, -beat, 0), "asa2.D": (0, -lag, 0), "asa1.E": (0, beat, 0), "asa2.E": (0, lag, 0),
            "perna.D": (28 + 8 * s(-0.1), 0, 0), "perna.E": (34 + 8 * s(-0.2), 0, 0), "capa": (12 + 12 * s(-0.15), 0, 0),
        }
    make("anda", [(f, fly(f / 16)) for f in range(17)], 16)
    hit = {**fly(0.5), "quadril": (-20, 0, 30), "cabeca": (-35, 0, -20)}
    fold = {"lugar": (0, 0, 0.30), "quadril": (60, 30, 120), "cabeca": (10, 0, -20), "asa1.D": (0, -70, 20), "asa2.D": (0, -60, 0), "asa1.E": (0, 70, -20), "asa2.E": (0, 60, 0),
            "perna.D": (-20, 0, 0), "perna.E": (-10, 0, 0)}
    down = {**fold, "lugar": (0, 0, -0.45), "quadril": (86, 0, 200), "asa1.D": (0, -50, 0), "asa2.D": (0, -10, 0), "asa1.E": (0, 40, 0), "asa2.E": (0, 20, 0), "perna.D": (0, 0, 0), "perna.E": (0, 0, 0)}
    make("morre", blend([(0, fly(0)), (3, hit), (9, fold), (15, down), (18, down)]), 18)
rig.animation_data.action = bpy.data.actions[PREFIX + "anda"]
scene.frame_set(0)
result = {"animacoes": [a.name for a in bpy.data.actions if a.name.startswith(PREFIX)]}
