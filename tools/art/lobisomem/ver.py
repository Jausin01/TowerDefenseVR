# As mesmas folhas de fotos da Incendiária, salvas em build/lobisomem/. Recebe FORMA.
exec(open("C:/MyProjects/TDVR/tools/art/" + globals().get("CRIATURA", "lobisomem") + "/formas.py", encoding="utf-8").read())
_s = open("C:/MyProjects/TDVR/tools/art/incendiaria/ver.py", encoding="utf-8").read()
for a, b in (("C:/MyProjects/TDVR/build/pyro/", OBRA), ("Incendiaria TDVR", FORMA + " TDVR"), ("Incendiaria ossos", FORMA + " ossos"), ("inc_parado", TUDO[FORMA]["prefixo"] + "anda")):
    _s = _s.replace(a, b)
exec(_s)
