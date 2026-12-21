# Cenário, etapa 2: as peças comuns e as da Vila murada, em um arquivo só (assets/scenery/pecas.glb).
import bpy, math, os
exec(open("C:/MyProjects/TDVR/tools/art/cenario/molde.py", encoding="utf-8").read())
scene = bpy.data.scenes.get(CENA) or bpy.data.scenes.new(CENA)
bpy.context.window.scene = scene
col = bpy.data.collections.get("Pecas TDVR")
if not col:
    col = bpy.data.collections.new("Pecas TDVR")
    scene.collection.children.link(col)
feitas = {}


def fim(p):
    feitas[p.nome] = p.pronta(col)


def chamine(p, x, y, z, h):
    p.em()
    p.caixa(x, y, z, 0.34, 0.34, h, "pedra", 0.7, 0.9)
    p.caixa(x, y, z + h, 0.44, 0.44, 0.1, "cantaria", 0.8, 0.9, tampa="breu", fundo=True)


# --- Casas -------------------------------------------------------------------------
p = Peca("casa_alta", 11, 0.05)
p.caixa(0, 0, 0, 2.1, 1.9, 0.95, "pedra")
p.caixa(0, -0.05, 0.95, 2.4, 2.2, 1.05, "reboco", 0.75, 0.9, fundo=True)
p.em(gira=90).telhado(-0.05, 0, 2.0, 2.2, 2.4, 1.45)
p.em()
p.placa("porta", -0.4, -0.95, 0, 0.55, 0.85)
p.placa("janela", 0.5, -0.95, 0.3, 0.3, 0.5, brilho=True)
for x in (-0.6, 0.0, 0.6):
    p.placa("janela" if x else "escura", x, -1.15, 1.25, 0.32, 0.55, brilho=bool(x))
p.placa("janela", 0, -1.15, 2.2, 0.3, 0.52, brilho=True)
for s, k in (("direita", 1), ("esquerda", -1)):
    p.placa("janela", k * 1.2, 0.35, 1.25, 0.32, 0.55, s, True)
    p.placa("escura", k * 1.2, -0.5, 1.25, 0.32, 0.55, s)
chamine(p, 0.75, 0.55, 2.0, 1.35)
fim(p)

p = Peca("casa_comprida", 12, 0.05)
p.caixa(0, 0, 0, 3.1, 1.8, 0.35, "pedra")
p.caixa(0, 0, 0.35, 3.0, 1.7, 1.0, "reboco", 0.7, 0.9)
p.telhado(0, 0, 1.35, 3.0, 1.7, 1.25)
p.placa("porta", 0.75, -0.86, 0.02, 0.55, 0.9, fora=0.07)
for x, t in ((-1.05, 1), (-0.35, 0)):
    p.placa("janela" if t else "escura", x, -0.85, 0.6, 0.34, 0.55, brilho=bool(t))
p.placa("janela", 1.5, 0, 0.6, 0.34, 0.55, "direita", True)
p.placa("janela", -1.5, 0, 0.6, 0.34, 0.55, "esquerda", True)
# Trapeira
p.caixa(-0.45, -0.55, 1.5, 0.6, 0.7, 0.55, "reboco", 0.8, 0.9)
p.placa("janela", -0.45, -0.9, 1.56, 0.3, 0.46, brilho=True)
p.em(-0.45, -0.45, 2.05, 90).telhado(0, 0, 0, 0.95, 0.6, 0.42, 0.12, 0)
chamine(p, 1.0, 0.3, 1.7, 1.25)
fim(p)

p = Peca("casa_torre", 13, 0.06)
p.caixa(0, 0, 0, 1.6, 1.6, 1.75, "pedra", 0.5, 0.95, afina=0.06)
p.caixa(0, 0, 1.75, 1.85, 1.85, 0.95, "reboco", 0.7, 0.9, fundo=True)
p.agulha(0, 0, 2.7, 1.32, 1.9, 4, cruz=0.0)
p.placa("porta", 0, -0.78, 0, 0.55, 0.85)
p.placa("janela", 0, -0.75, 1.02, 0.28, 0.48, brilho=True)
for x in (-0.42, 0.42):
    p.placa("janela", x, -0.925, 1.95, 0.32, 0.55, brilho=True)
for s, k in (("direita", 1), ("esquerda", -1)):
    p.placa("escura", k * 0.925, 0.3, 1.95, 0.32, 0.55, s)
    p.placa("janela", k * 0.925, -0.35, 1.95, 0.32, 0.55, s, True)
fim(p)

p = Peca("casa_canto", 14, 0.05)
p.caixa(0, 0.3, 0, 2.7, 1.6, 1.25, "reboco", 0.55, 0.9)
p.telhado(0, 0.3, 1.25, 2.7, 1.6, 1.15)
p.caixa(-0.6, -0.5, 0, 1.3, 1.3, 1.35, "pedra", 0.5, 0.95)
p.em(-0.6, -0.3, 1.35, 90).telhado(0, 0, 0, 1.7, 1.3, 1.15, 0.18, 0.04)
p.em()
p.placa("porta", -0.6, -1.15, 0, 0.55, 0.88)
p.placa("janela", -0.6, -1.15, 1.42, 0.3, 0.5, brilho=True)
p.placa("janela", 0.75, -0.5, 0.4, 0.34, 0.55, brilho=True)
p.placa("escura", 0.28, -0.5, 0.4, 0.34, 0.55)
p.placa("janela", 1.35, 0.3, 0.4, 0.34, 0.55, "direita", True)
p.caixa(0.95, -0.72, 0, 0.5, 0.4, 0.42, "tabua", 0.6, 1)
chamine(p, 0.8, 0.75, 1.5, 1.3)
fim(p)

# --- Catedral: a fachada olha para -X, de onde vem o caminho -----------------------------
p = Peca("catedral", 21, 0.0)
p.caixa(2.5, 0, 0, 5.0, 4.6, 0.22, "cantaria", 0.6, 0.9)
p.caixa(2.9, 0, 0.22, 3.9, 3.7, 1.35, "pedra", 0.6, 0.95)
p.caixa(2.7, 0, 0.22, 4.1, 2.1, 3.0, "pedra", 0.6, 1.0)
for s in (-1, 1):  # telhado das naves laterais
    a, b, c, d = (1.0, s * 2.0, 1.5), (4.9, s * 2.0, 1.5), (4.9, s * 1.0, 2.15), (1.0, s * 1.0, 2.15)
    p.quad(*((a, b, c, d) if s < 0 else (b, a, d, c)), "telha", 0.8, 1.1)
    for x, k in ((1.0, 0), (4.9, 1)):
        t = [(x, s * 1.85, 1.5), (x, s * 1.0, 1.5), (x, s * 1.0, 2.1)]
        p.tri(*(t if (s < 0) == (k == 0) and False else (t if s * (1 if k else -1) < 0 else [t[1], t[0], t[2]])), "pedra", 0.8, 0.8)
p.telhado(2.75, 0, 3.22, 4.0, 2.1, 1.75, 0.2, 0.0, "pedra")
for x in (1.75, 2.65, 3.55, 4.45):
    for s, l in ((-1, "frente"), (1, "tras")):
        p.placa("janela", x, s * 1.85, 0.5, 0.42, 0.85, l, True)
        p.placa("alta", x, s * 1.05, 2.2, 0.36, 0.95, l, True)
for x in (1.3, 2.2, 3.1, 4.0, 4.85):  # contrafortes
    for s in (-1, 1):
        p.caixa(x, s * 2.0, 0.2, 0.22, 0.42, 1.55, "cantaria", 0.6, 0.95, afina=0.03)
        p.em(x, s * 2.0, 1.75).agulha(0, 0, 0, 0.16, 0.45, 4)
        p.em()
# Torres da fachada
for s in (-1, 1):
    p.caixa(0.75, s * 1.6, 0.2, 1.35, 1.35, 2.6, "pedra", 0.6, 0.95)
    p.caixa(0.75, s * 1.6, 2.8, 1.5, 1.5, 0.16, "cantaria", 0.9, 1, fundo=True)
    p.caixa(0.75, s * 1.6, 2.96, 1.2, 1.2, 1.7, "pedra", 0.8, 1)
    p.caixa(0.75, s * 1.6, 4.66, 1.38, 1.38, 0.16, "cantaria", 0.9, 1, fundo=True)
    for i in (-1, 1):
        for j in (-1, 1):
            p.agulha(0.75 + i * 0.58, s * 1.6 + j * 0.58, 4.82, 0.13, 0.6, 4)
    p.agulha(0.75, s * 1.6, 4.86, 0.72, 2.3, 8, cruz=0.55)
    for l, dx, dy in (("frente", 0, -1), ("tras", 0, 1), ("esquerda", -1, 0), ("direita", 1, 0)):
        p.placa("alta", 0.75 + dx * 0.6, s * 1.6 + dy * 0.6, 3.2, 0.42, 1.25, l, True)
    p.placa("janela", 0.075, s * 1.6, 1.2, 0.4, 0.8, "esquerda", True)
    p.placa("janela", 0.75, s * 2.275, 1.2, 0.4, 0.8, "frente" if s < 0 else "tras", True)
# Fachada
p.caixa(0.7, 0, 0.2, 1.0, 1.9, 3.5, "pedra", 0.6, 1)
p.telhado(0.72, 0, 3.7, 0.95, 1.9, 1.35, 0.08, 0, "pedra")
p.placa("portal", 0.2, 0, 0.0, 1.35, 1.9, "esquerda", True, fora=0.06)
p.placa("rosa", 0.2, 0, 2.15, 1.25, 1.25, "esquerda", True, fora=0.05)
p.cruz(0.3, 0, 5.05, 0.6)
p.agulha(3.6, 0, 4.75, 0.3, 1.5, 6, cruz=0.4)
fim(p)

# --- Muralha -----------------------------------------------------------------------
def ameias(p, x0, x1, y, z, lado=0.3, passo=0.62):
    n = max(2, round((x1 - x0) / passo))
    for i in range(n):
        p.caixa(x0 + (i + 0.5) * (x1 - x0) / n, y, z, (x1 - x0) / n * 0.56, 0.2, lado, "cantaria", 0.8, 1.05)


p = Peca("muro", 31, 0.02)
p.caixa(0, 0, 0, 3.0, 0.8, 1.5, "pedra", 0.5, 0.95, afina=0.05)
p.caixa(0, 0, 1.5, 3.0, 0.92, 0.14, "cantaria", 0.75, 0.9, fundo=True)
ameias(p, -1.5, 1.5, -0.34, 1.64)
ameias(p, -1.5, 1.5, 0.34, 1.64)
fim(p)

p = Peca("torre", 32, 0.03)
p.tubo(0, 0, 0, 2.5, 0.98, 0.86, 8, "pedra", 0.5, 0.95, gira=0.5)
p.tubo(0, 0, 2.5, 2.75, 0.86, 1.04, 8, "cantaria", 0.6, 0.9, gira=0.5, topo=True)
p.tubo(0, 0, 2.75, 3.15, 1.04, 1.04, 8, "cantaria", 0.9, 1.05, gira=0.5, tampa="breu")
p.agulha(0, 0, 3.2, 1.05, 1.7, 8, cruz=0.0)
p.placa("janela", 0, -0.86, 1.3, 0.34, 0.6, brilho=True, fora=0.02)
p.placa("janela", 0.86, 0, 1.3, 0.34, 0.6, "direita", True, fora=0.02)
fim(p)

p = Peca("portao", 33, 0.0)  # o caminho passa em X
for s in (-1, 1):
    p.tubo(0, s * 2.0, 0, 3.1, 0.95, 0.85, 8, "pedra", 0.5, 0.95, gira=0.5)
    p.tubo(0, s * 2.0, 3.1, 3.35, 0.85, 1.05, 8, "cantaria", 0.6, 0.9, gira=0.5, topo=True)
    p.tubo(0, s * 2.0, 3.35, 3.7, 1.05, 1.05, 8, "cantaria", 0.9, 1.05, gira=0.5)
    p.agulha(0, s * 2.0, 3.75, 1.06, 1.9, 8, cruz=0.4)
    for l, dx, dy in (("frente", 0, -1), ("direita", 1, 0), ("esquerda", -1, 0)):
        p.placa("janela", dx * 0.87, s * 2.0 + dy * 0.87, 1.7, 0.34, 0.65, l, True, fora=0.02)
arco = [(-1.15, 0), (-1.15, 1.2), (-0.98, 1.75), (-0.6, 2.2), (0, 2.5), (0.6, 2.2), (0.98, 1.75), (1.15, 1.2), (1.15, 0)]
for (y0, z0), (y1, z1) in zip(arco, arco[1:]):
    if y0 != y1:
        p.quad((0.45, y0, z0), (0.45, y1, z1), (0.45, y1, 3.0), (0.45, y0, 3.0), "pedra", 0.8, 1)
        p.quad((-0.45, y1, z1), (-0.45, y0, z0), (-0.45, y0, 3.0), (-0.45, y1, 3.0), "pedra", 0.8, 1)
        p.quad((-0.45, y0, z0), (-0.45, y1, z1), (0.45, y1, z1), (0.45, y0, z0), "cantaria", 0.35, 0.35)
p.caixa(0, 0, 3.0, 1.05, 2.5, 0.14, "cantaria", 0.8, 0.95, fundo=True)
p.em(gira=90)
ameias(p, -1.15, 1.15, -0.42, 3.14)
ameias(p, -1.15, 1.15, 0.42, 3.14)
p.em()
for y in (-0.8, -0.4, 0, 0.4, 0.8):  # grade erguida
    top = 2.35 - abs(y) * 0.45
    p.caixa(0, y, top - 0.75, 0.07, 0.07, 0.8, "ferro", 1, 1, fundo=True)
p.caixa(0, 0, 1.75, 0.08, 1.9, 0.08, "ferro", 1, 1, fundo=True)
fim(p)

# --- Miudezas ----------------------------------------------------------------------
def galho(p, a, d, comp, r, nivel, g):
    """Galho torto de cinco lados que se divide."""
    a, d = Vector(a), Vector(d).normalized()
    b = a + d * comp
    side = d.cross(Vector((0.3, 1, 0.2))).normalized()
    up = d.cross(side)
    n = 5 if nivel > 1 else 4
    ring = lambda c, k: [c + (side * math.cos(t) + up * math.sin(t)) * k for t in (2 * math.pi * i / n for i in range(n))]
    r1 = r * 0.62
    A, B = ring(a, r), ring(b, r1 if nivel else 0.012)
    for i in range(n):
        j = (i + 1) % n
        # A casca corre ao longo do galho.
        p.quad(A[j], B[j], B[i], A[i], "casca", 0.8, 0.8)
    if nivel:
        for k in range(3 if nivel > 1 else 2):
            t = g.uniform(0, 6.28)
            novo = (d + (side * math.cos(t + k * 2.1) + up * math.sin(t + k * 2.1)) * g.uniform(0.55, 0.95) + Vector((0, 0, 0.18))).normalized()
            galho(p, b - d * r1 * 0.4, novo, comp * g.uniform(0.6, 0.85), r1, nivel - 1, g)


for nome, s, inc in (("arvore_a", 5, (0.12, -0.05, 1)), ("arvore_b", 9, (-0.22, 0.05, 1))):
    p = Peca(nome, s, 0.04)
    galho(p, (0, 0, -0.05), inc, 1.15, 0.2, 3, np.random.default_rng(s))
    for t in (0.4, 2.5, 4.4):  # raízes
        galho(p, (0, 0, 0.16), (math.cos(t), math.sin(t), -0.35), 0.5, 0.11, 0, p.rng)
    fim(p)

p = Peca("tumulos", 41, 0.02)
for x, y, g, t in ((-0.7, 0.1, 6, -4), (0.15, -0.15, -8, 5)):
    p.em(x, y, 0, g, t)
    p.caixa(0, 0, 0, 0.62, 0.3, 0.12, "cantaria", 0.6, 0.8)
    p.caixa(0, 0, 0.1, 0.46, 0.13, 0.6, "lapide", 1, 1)
    p.caixa(0, 0, 0.7, 0.3, 0.13, 0.1, "cantaria", 0.9, 0.9)
p.em(0.9, 0.12, 0, 10, 0, 6)
p.caixa(0, 0, 0, 0.42, 0.34, 0.16, "cantaria", 0.6, 0.8)
p.cruz(0, 0, 0.14, 0.85, "cantaria", 0.13)
fim(p)

p = Peca("cerca", 42)
for i in range(7):
    x = -0.9 + 0.3 * i
    h = 0.72 if i % 6 else 0.9
    p.caixa(x, 0, 0, 0.05, 0.05, h, "ferro", 1, 1)
    p.tubo(x, 0, h, h + 0.14, 0.06, 0, 4, "casca", 0.6, 0.6)
for z in (0.18, 0.58):
    p.caixa(0, 0, z, 1.85, 0.04, 0.05, "ferro", 1, 1, fundo=True)
fim(p)

p = Peca("tocha", 43)
p.caixa(0, 0, 0, 0.26, 0.26, 0.12, "cantaria", 0.6, 0.9)
p.tubo(0, 0, 0.1, 1.25, 0.06, 0.05, 5, "casca", 0.8, 1)
p.tubo(0, 0, 1.2, 1.42, 0.07, 0.17, 6, "ferro", 1, 1, tampa="breu")
n = len(p.c)
p.tubo(0, 0, 1.40, 1.56, 0.10, 0.13, 5, "chama")
x0, y0, w, h = CELULAS["chama"]
for i in range(5):
    a, b = 2 * math.pi * i / 5, 2 * math.pi * (i + 1) / 5
    p.face([(0.13 * math.cos(a), 0.13 * math.sin(a), 1.56), (0.13 * math.cos(b), 0.13 * math.sin(b), 1.56), (0.03, 0, 1.92)],
           [(x0 + 10, y0 + 50), (x0 + 50, y0 + 50), (x0 + 30, y0 + 10)], [1] * 3)
for f in range(n, len(p.c)):
    p.c[f] = [(1, 1, 1, 0.0)] * len(p.c[f])
fim(p)

p = Peca("carroca", 44, 0.02)
p.caixa(0, 0, 0.42, 1.5, 0.75, 0.1, "tabua", 0.5, 0.8, fundo=True)
for y in (-0.36, 0.36):
    p.caixa(0, y, 0.5, 1.5, 0.06, 0.34, "tabua", 0.8, 1)
p.caixa(-0.72, 0, 0.5, 0.06, 0.7, 0.34, "tabua", 0.8, 1)
p.caixa(0, 0, 0.5, 1.3, 0.62, 0.42, "palha", 0.7, 1.1, afina=0.12)
for y in (-0.26, 0.26):
    p.em(0.7, y, 0.44, 0, 0, 100).caixa(0, 0, 0, 0.07, 0.07, 0.95, "tabua", 0.8, 0.9)
for y in (-0.48, 0.48):  # rodas
    p.em(-0.15, y, 0.42, 0, 90)
    p.tubo(0, 0, -0.05, 0.05, 0.42, 0.42, 10, "tabua", 0.6, 0.6, tampa="ferro")
    p.em(-0.15, y, 0.42, 0, -90)
    p.tubo(0, 0, -0.05, 0.06, 0.34, 0.34, 10, "tabua", 0.8, 0.8, tampa="tabua")
fim(p)

p = Peca("barris", 45, 0.0)
for x, y in ((-0.35, 0.1), (0.22, 0.22)):
    p.em(x, y)
    p.tubo(0, 0, 0, 0.32, 0.2, 0.27, 9, "tabua", 0.5, 0.9)
    p.tubo(0, 0, 0.32, 0.64, 0.27, 0.2, 9, "tabua", 0.9, 1, tampa="tabua")
p.em(0.15, -0.3, 0, 14).caixa(0, 0, 0, 0.46, 0.46, 0.42, "tabua", 0.55, 1)
fim(p)

p = Peca("poco", 46, 0.02)
p.tubo(0, 0, 0, 0.55, 0.62, 0.56, 9, "pedra", 0.55, 0.95, tampa="breu")
for x in (-0.55, 0.55):
    p.caixa(x, 0, 0, 0.1, 0.1, 1.5, "tabua", 0.6, 0.9)
p.telhado(0, 0, 1.45, 1.15, 0.8, 0.5, 0.12, 0.02, "tabua")
fim(p)

# --- Arquivo do jogo ---------------------------------------------------------------
mat = bpy.data.materials.get("cenario") or bpy.data.materials.new("cenario")
bpy.ops.object.select_all(action='DESELECT')
for i, nome in enumerate(feitas):
    ob = bpy.data.objects[nome]
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    ob.select_set(True)
GAME = "C:/MyProjects/TDVR/assets/scenery/pecas.glb"
bpy.ops.export_scene.gltf(filepath=GAME, use_selection=True, use_active_scene=True, export_animations=False, export_vertex_color='ACTIVE',
                          export_all_vertex_colors=False, export_image_format='NONE')
bpy.ops.wm.save_as_mainfile(filepath="C:/MyProjects/TDVR/build/cenario/cenario.blend", copy=True, compress=True)
result = {"pecas": feitas, "mb": round(os.path.getsize(GAME) / 1e6, 2)}
