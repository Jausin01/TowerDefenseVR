# Refaz o Bispo inteiro. No console do Blender: exec(open(".../bispo/tudo.py").read())
import bpy
D = "C:/MyProjects/TDVR/tools/art/bispo/"
result = {}
for name in ("1_forma", "2_tinta", "3_pintura", "4_esqueleto", "5_animacao", "6_exporta"):
    g = {}
    exec(compile(open(D + name + ".py", encoding="utf-8").read(), name, "exec"), g)
    result[name] = g["result"]
