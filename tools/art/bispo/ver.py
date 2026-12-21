# As mesmas folhas de fotos da Incendiária, salvas em build/bispo/.
_s = open("C:/MyProjects/TDVR/tools/art/incendiaria/ver.py", encoding="utf-8").read()
for a, b in (("build/pyro/", "build/bispo/"), ("Incendiaria TDVR", "Bispo TDVR"), ("Incendiaria ossos", "Bispo ossos"), ("inc_", "bis_")):
    _s = _s.replace(a, b)
exec(_s)
