# Refaz as duas formas do Lobisomem. No console do Blender: exec(open(".../lobisomem/tudo.py").read())
D = "C:/MyProjects/TDVR/tools/art/lobisomem/"
result = {}
for forma in ("Homem", "Fera"):
    for name in ("1_forma", "2_tinta", "3_pintura", "4_esqueleto", "5_animacao", "6_exporta"):
        g = {"FORMA": forma}
        exec(compile(open(D + name + ".py", encoding="utf-8").read(), name, "exec"), g)
        result[forma + " " + name] = g["result"]
