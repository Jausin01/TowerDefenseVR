# Cenário: ferramentas para montar peças com a textura única. 1 unidade = 1 casa do jogo. Frente = -Y.
# Cor do vértice: RGB escurece (sombra pintada), A = 0 quer dizer aceso.
import bpy, math
import numpy as np
from mathutils import Matrix, Vector

FAIXAS = {"pedra": (0, 512), "telha": (512, 384), "reboco": (896, 192), "tabua": (1088, 256), "cantaria": (1344, 128), "casca": (1472, 64)}
CELULAS = {"janela": (0, 1536, 128, 224), "escura": (128, 1536, 128, 224), "alta": (256, 1536, 128, 448), "porta": (384, 1536, 160, 256),
           "portal": (544, 1536, 320, 448), "rosa": (864, 1536, 256, 256), "ferro": (1152, 1536, 64, 64), "chama": (1216, 1536, 64, 64),
           "ouro": (1280, 1536, 64, 64), "osso": (1344, 1536, 64, 64), "breu": (1408, 1536, 64, 64), "palha": (1472, 1536, 128, 128),
           "lapide": (1600, 1536, 128, 192)}
CENA = "TDVR Cenario"
PX, T = 128, 2048


class Peca:
    def __init__(self, nome, semente=1, torto=0.0):
        self.nome, self.torto = nome, torto
        self.v, self.f, self.uv, self.c = [], [], [], []
        self.rng = np.random.default_rng(semente)
        self.M = Matrix()

    def em(self, x=0, y=0, z=0, gira=0, inclina=0, tomba=0):
        """Muda o lugar das próximas peças."""
        self.M = (Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(gira), 4, 'Z')
                  @ Matrix.Rotation(math.radians(inclina), 4, 'X') @ Matrix.Rotation(math.radians(tomba), 4, 'Y'))
        return self

    def face(self, pts, uvs, cores, aceso=False):
        base = len(self.v)
        self.v += [tuple(self.M @ Vector(p)) for p in pts]
        self.f.append(tuple(range(base, base + len(pts))))
        self.uv.append([(u / T, 1 - v / T) for u, v in uvs])
        self.c.append([(k, k, k, 0.0 if aceso else 1.0) for k in cores])

    def quad(self, a, b, c, d, tex, s0=1.0, s1=1.0, escala=1.0, topo=False):
        """a-b embaixo, d-c em cima, visto de fora no sentido anti-horário."""
        a, b, c, d = map(Vector, (a, b, c, d))
        if tex in CELULAS:
            x, y, w, h = CELULAS[tex]
            q = 6
            uvs = [(x + q, y + h - q), (x + w - q, y + h - q), (x + w - q, y + q), (x + q, y + q)]
        else:
            y, h = FAIXAS[tex]
            axis = (b - a).normalized() if (b - a).length > 1e-4 else (c - d).normalized()
            k = PX * escala
            alto = max((d - a).length, (c - b).length) * k
            if alto > h - 6:
                k *= (h - 6) / alto
            u0 = self.rng.uniform(0, T)
            up = (d - a) - axis * (d - a).dot(axis)
            up = up.normalized() if up.length > 1e-5 else Vector((0, 0, 1))
            uvs = [(u0 + (p - a).dot(axis) * k, (p - a).dot(up) * k) for p in (a, b, c, d)]
            high = max(v for _, v in uvs)
            uvs = [(u, (y + 3 + high - v) if topo else (y + h - 3 - v)) for u, v in uvs]
        self.face([a, b, c, d], uvs, [s0, s0, s1, s1])

    def tri(self, a, b, c, tex, s0=1.0, s1=1.0, escala=1.0):
        a, b, c = map(Vector, (a, b, c))
        self_y, h = FAIXAS[tex]
        axis = (b - a).normalized()
        up = (c - a) - axis * (c - a).dot(axis)
        k = PX * escala
        if up.length * k > h - 6:
            k = (h - 6) / up.length
        up.normalize()
        u0 = self.rng.uniform(0, T)
        self.face([a, b, c], [(u0 + (p - a).dot(axis) * k, self_y + h - 3 - (p - a).dot(up) * k) for p in (a, b, c)], [s0, s0, s1])

    def caixa(self, x, y, z, w, d, h, tex, s0=0.55, s1=1.0, afina=0.0, tampa=None, fundo=False, escala=1.0, topo=False):
        """Bloco com a base no centro (x, y, z)."""
        p = lambda i, j, k: (x + i * (w / 2 - afina * k), y + j * (d / 2 - afina * k), z + h * k)
        for (i0, j0), (i1, j1) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            self.quad(p(i0, j0, 0), p(i1, j1, 0), p(i1, j1, 1), p(i0, j0, 1), tex, s0, s1, escala, topo)
        self.quad(p(-1, -1, 1), p(1, -1, 1), p(1, 1, 1), p(-1, 1, 1), tampa or tex, s1, s1, escala)
        if fundo:
            self.quad(p(-1, 1, 0), p(1, 1, 0), p(1, -1, 0), p(-1, -1, 0), tex, 0.4, 0.4, escala)

    def tubo(self, x, y, z0, z1, r0, r1, n, tex, s0=0.55, s1=1.0, tampa=None, gira=0.0, escala=1.0, topo=False):
        ring = lambda r, z: [(x + r * math.cos(2 * math.pi * (i + gira) / n), y + r * math.sin(2 * math.pi * (i + gira) / n), z) for i in range(n)]
        a, b = ring(r0, z0), ring(r1, z1)
        for i in range(n):
            j = (i + 1) % n
            if r1 < 1e-3:
                self.tri(a[i], a[j], b[i], tex, s0, s1, escala)
            else:
                self.quad(a[i], a[j], b[j], b[i], tex, s0, s1, escala, topo)
        if tampa:
            for i in range(1, n - 1):
                x0, y0, w, h = CELULAS[tampa] if tampa in CELULAS else (200, FAIXAS[tampa][0], 128, FAIXAS[tampa][1])
                q = lambda p: (x0 + w * (0.5 + 0.4 * (p[0] - x) / max(r1, .01)), y0 + h * (0.5 - 0.4 * (p[1] - y) / max(r1, .01)))
                self.face([b[0], b[i], b[i + 1]], [q(b[0]), q(b[i]), q(b[i + 1])], [s1] * 3)

    def agulha(self, x, y, z, r, h, n, gira=0.5, cruz=0.0):
        """Telhado pontudo, com a aba aberta."""
        self.tubo(x, y, z - 0.10, z, r * 0.94, r * 1.10, n, "tabua", 0.35, 0.5, gira=gira)
        self.tubo(x, y, z, z + h * 0.2, r * 1.10, r * 0.74, n, "telha", 0.8, 0.95, gira=gira)
        self.tubo(x, y, z + h * 0.2, z + h, r * 0.74, 0, n, "telha", 0.95, 1.25, gira=gira)
        if cruz:
            self.cruz(x, y, z + h - 0.06, cruz)

    def cruz(self, x, y, z, h, tex="ferro", e=0.05):
        self.caixa(x, y, z, e, e, h, tex, 1, 1)
        self.caixa(x, y, z + h * 0.58, h * 0.52, e, e, tex, 1, 1, fundo=True)

    def telhado(self, x, y, z, w, d, h, aba=0.22, cai=0.08, oitao="reboco", ponta=0.0):
        """Duas águas com a cumeeira em X, que cede no meio."""
        n = 3
        xs = [x - w / 2 - aba + (w + 2 * aba) * i / n for i in range(n + 1)]
        sag = [0, cai, cai, 0]
        k = aba / (d / 2) * h  # a aba desce no mesmo caimento
        e = 0.09
        for s in (-1, 1):
            for i in range(n):
                a0 = (xs[i], y + s * (d / 2 + aba), z - k)
                b0 = (xs[i + 1], y + s * (d / 2 + aba), z - k)
                c0 = (xs[i + 1], y, z + h - sag[i + 1])
                d0 = (xs[i], y, z + h - sag[i])
                up = lambda p: (p[0], p[1], p[2] + e)
                if s < 0:
                    self.quad(up(a0), up(b0), up(c0), up(d0), "telha", 0.8, 1.2)
                    self.quad(a0, b0, up(b0), up(a0), "tabua", 0.5, 0.6)
                    self.quad(d0, c0, b0, a0, "tabua", 0.3, 0.3)
                else:
                    self.quad(up(b0), up(a0), up(d0), up(c0), "telha", 0.8, 1.2)
                    self.quad(b0, a0, up(a0), up(b0), "tabua", 0.5, 0.6)
                    self.quad(c0, d0, a0, b0, "tabua", 0.3, 0.3)
            for i, s2 in ((0, -1), (n, 1)):
                a0, d0 = (xs[i], y + s * (d / 2 + aba), z - k), (xs[i], y, z + h)
                pts = [a0, d0, (d0[0], d0[1], d0[2] + e), (a0[0], a0[1], a0[2] + e)]
                self.quad(*(pts if s * s2 > 0 else [pts[1], pts[0], pts[3], pts[2]][:4]), "tabua", 0.7, 0.8)
        for s in (-1, 1):
            a, b = (x + s * w / 2, y - s * d / 2, z), (x + s * w / 2, y + s * d / 2, z)
            self.tri(a, b, (x + s * w / 2, y, z + h - 0.02), oitao, 0.9, 0.55)

    def placa(self, cel, x, y, z, w, h, lado="frente", brilho=False, fora=0.03):
        """Janela ou porta colada na parede; z é o pé dela."""
        ux, n = {"frente": ((1, 0), (0, -1)), "direita": ((0, 1), (1, 0)), "tras": ((-1, 0), (0, 1)), "esquerda": ((0, -1), (-1, 0))}[lado]
        x, y = x + n[0] * fora, y + n[1] * fora
        a, b = (x - ux[0] * w / 2, y - ux[1] * w / 2), (x + ux[0] * w / 2, y + ux[1] * w / 2)
        X, Y, W, H = CELULAS[cel]
        q = 1
        self.face([(*a, z), (*b, z), (*b, z + h), (*a, z + h)], [(X + q, Y + H - q), (X + W - q, Y + H - q), (X + W - q, Y + q), (X + q, Y + q)],
                  [1.0] * 4, brilho)

    def pronta(self, colecao):
        P = np.array(self.v)
        if self.torto:  # paredes levemente fora do prumo
            a, b = self.rng.uniform(0, 6, 2)
            x, y, z = P.T.copy()
            P[:, 0] += self.torto * (np.sin(1.3 * z + a) - math.sin(a) + 0.5 * np.sin(2.1 * y + b) * np.minimum(z, 1))
            P[:, 1] += self.torto * 0.7 * (np.sin(1.1 * z + b) - math.sin(b))
        old = bpy.data.objects.get(self.nome)
        if old:
            mesh = old.data
            bpy.data.objects.remove(old)
            bpy.data.meshes.remove(mesh)
        me = bpy.data.meshes.new(self.nome)
        me.from_pydata([tuple(p) for p in P], [], self.f)
        uv = me.uv_layers.new(name="Tinta")
        uv.data.foreach_set("uv", np.array([t for f in self.uv for t in f]).ravel())
        col = me.color_attributes.new("Sombra", 'FLOAT_COLOR', 'CORNER')
        col.data.foreach_set("color", np.array([t for f in self.c for t in f]).ravel())
        me.color_attributes.active_color = col
        # Normal média de cada canto: serve só para o contorno de tinta não abrir nas quinas. A luz usa a face.
        soma = {}
        for poly in me.polygons:
            for i in poly.vertices:
                lst = soma.setdefault(tuple(np.round(P[i], 3)), [])
                if not any(poly.normal.dot(o) > 0.95 for o in lst):
                    lst.append(poly.normal.copy())
        normals = []
        for i in range(len(P)):
            s = sum(soma[tuple(np.round(P[i], 3))], Vector())
            normals.append(tuple(s.normalized()) if s.length > 0.05 else tuple(soma[tuple(np.round(P[i], 3))][0]))
        me.shade_smooth()
        me.normals_split_custom_set_from_vertices(normals)
        ob = bpy.data.objects.new(self.nome, me)
        colecao.objects.link(ob)
        me.calc_loop_triangles()
        size = P.max(0) - P.min(0)
        return {"tris": len(me.loop_triangles), "tamanho": [round(float(s), 2) for s in size], "min": [round(float(s), 2) for s in P.min(0)]}
