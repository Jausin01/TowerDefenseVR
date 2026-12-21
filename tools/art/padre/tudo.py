# Refaz o Padre inteiro e fotografa. No console do Blender: exec(open(".../tudo.py").read())
import bpy
D = "C:/MyProjects/TDVR/tools/art/padre/"
P = "C:/MyProjects/TDVR/build/padre/"
steps = globals().get("STEPS", ("1_forma", "2_tinta", "3_pintura", "4_esqueleto", "5_animacao", "6_exporta", "fotos"))
result = {}
for name in steps:
    g = {}
    try:
        exec(compile(open(D + name + ".py", encoding="utf-8").read(), name, "exec"), g)
    finally:
        bpy.context.scene.render.engine = 'BLENDER_EEVEE'
    result[name] = g.get("result")
g["fotos"](P + "d_", {
    "frente": (-30, 6, (0, 0, .03), 2.2, 640, 1280), "costas": (160, 8, (0, 0, .03), 2.2, 640, 1280),
    "rosto": (-25, 5, (0, 0, .85), .55, 700, 700)}, ["Padre TDVR"])

if bpy.data.objects.get("Meshy_Padre"):
    g["lado_a_lado"](P + "comparacao_")
g["fotos"](P + "d_", {"cima": (-25, 55, (0, 0, 0), 2.3, 640, 800), "mao": (-50, 10, (-.3, -.2, -.1), .9, 600, 600),
    "mao_fora": (-100, 5, (-.3, -.1, -.1), .9, 600, 600), "mao_tras": (150, 10, (-.3, -.1, -.1), .9, 600, 600)}, ["Padre TDVR"])
