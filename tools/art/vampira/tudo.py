# Refaz a Condessa e o morcego. No console do Blender: exec(open(".../vampira/tudo.py").read())
# As etapas 1, 2, 3 e 6 são as do Lobisomem.
D = "C:/MyProjects/TDVR/tools/art/"
result = {}
for forma in ("Vampira", "Morcego"):
    for name in ("lobisomem/1_forma", "lobisomem/2_tinta", "lobisomem/3_pintura", "vampira/4_esqueleto", "vampira/5_animacao", "lobisomem/6_exporta"):
        g = {"CRIATURA": "vampira", "FORMA": forma}
        exec(compile(open(D + name + ".py", encoding="utf-8").read(), name, "exec"), g)
        result[forma + " " + name] = g["result"]
