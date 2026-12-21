# Bispo, etapa 6: arquivo do jogo, com os pés no zero, e uma cópia da cena do Blender.
_s = open("C:/MyProjects/TDVR/tools/art/incendiaria/6_exporta.py", encoding="utf-8").read()
# Mesmos passos da Incendiária; só muda o nome, e ele já olha para a frente.
for a, b in (("models/pyro.glb", "models/bishop.glb"), ("build/pyro/pyro.blend", "build/bispo/bispo.blend"), ("incendiaria_tinta", "bispo_tinta"),
             ("Incendiaria ossos", "Bispo ossos"), ('objects["Incendiaria"]', 'objects["Bispo"]'), ("inc_", "bis_"),
             ('"pyro"', '"bishop"'), ('"Pyro"', '"Bishop"'), ("68.7", "0.0"), # 12% maior: com a mitra ele fica um pouco acima do Padre.
             ("location.z = -low", "scale = (1.12,) * 3\nrig.location.x, rig.location.z = -0.067, -low * 1.12"),
             ("rig.location.z = 0\n", "rig.location = (0, 0, 0)\nrig.scale = (1, 1, 1)\n")):
    assert a in _s, a
    _s = _s.replace(a, b)
exec(_s)
