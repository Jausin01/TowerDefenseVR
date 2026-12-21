# Incendiária, etapa 3: pintura de tinta. O rosto é desenhado aqui, com as pinceladas de docs/arte/incendiaria.png.
import bpy, math
import numpy as np

OUT = "C:/MyProjects/TDVR/tools/art/incendiaria/"
d = np.load("C:/MyProjects/TDVR/build/pyro/assado.npz")
color, place, normal, ao, kind = d["color"], d["place"], d["normal"], d["ao"], d["kind"]
d.close()
S = color.shape[0]
CORPO, CABECA, CABELO, FAIXA, ARMA, MANGUEIRA = range(1, 7)
YAW = math.radians(42)
F, R = np.array([math.sin(YAW), -math.cos(YAW), 0]), np.array([math.cos(YAW), math.sin(YAW), 0])
AXIS, H = np.array([-0.095, 0.062, 0.735]), 0.245
INK = np.array([0.055, 0.036, 0.048])


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def box(a, r):
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode='edge')
    c = p.cumsum(0, dtype=np.float64).cumsum(1)
    n = 2 * r + 1
    return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)


def kuwahara(img, r):
    img = img.astype(np.float64)
    lum = img.mean(2)
    m, ml, ms = box(img, r // 2), box(lum, r // 2), box(lum * lum, r // 2)
    v = ms - ml * ml
    k = r - r // 2
    best, out = None, None
    for dy in (-k, k):
        for dx in (-k, k):
            vv, mm = np.roll(v, (dy, dx), (0, 1)), np.roll(m, (dy, dx), (0, 1))
            if best is None:
                best, out = vv, mm
            else:
                w = vv < best
                best, out = np.where(w, vv, best), np.where(w[..., None], mm, out)
    return out


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def over(c, mask, tint):
    m = np.asarray(mask, dtype=np.float64)[..., None]
    return c * (1 - m) + np.asarray(tint) * m


n = normal / np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-4)


def lit(v):
    v = np.array(v, dtype=float)
    return n @ (v / np.linalg.norm(v))


# --- Corpo, arma: alisa e puxa para a paleta da arte ------------------------
c = srgb(color)
flat, fine = kuwahara(kuwahara(c, 4), 3), kuwahara(c, 2)
near = box(np.abs(c.mean(2) - box(c.mean(2), 6)), 6)
keep = step(0.015, 0.05, near)[..., None]
c = flat * (1 - keep) + fine * keep
lum = c @ np.array([0.30, 0.59, 0.11])
redness = c[..., 0] - np.maximum(c[..., 1], c[..., 2])
body, gun = kind == CORPO, kind == ARMA
skin = body & (lum > 0.60) & (redness < 0.32) & (c[..., 0] > 0.70)
skin = box(skin.astype(float), 2) > 0.5
red = step(0.14, 0.26, redness) * (body | gun) * ~skin
dark = (1 - step(0.14, 0.24, lum)) * (1 - red) * ~skin
black = np.array([0.150, 0.122, 0.142]) * (0.80 + 2.4 * np.clip(lum - 0.05, 0, 0.18))[..., None]
c = c * (1 - dark[..., None]) + black * dark[..., None]
wine = np.array([0.52, 0.105, 0.115]) * (0.62 + 1.25 * np.clip(lum, 0, 0.5))[..., None]
c = c * (1 - 0.75 * red[..., None]) + wine * 0.75 * red[..., None]
metal = (1 - dark) * (1 - red) * ~skin
warm = np.where(gun[..., None], np.array([0.86, 0.70, 0.50]), np.array([0.84, 0.68, 0.50])) * np.clip(lum * 1.05, 0, 0.78)[..., None]
c = c * (1 - 0.65 * metal[..., None]) + warm * 0.65 * metal[..., None]
SKIN = np.array([0.800, 0.585, 0.490])
c[skin] = SKIN * (0.72 + 0.34 * np.clip((lum[skin] - 0.60) / 0.25, 0, 1))[..., None]

head = (kind == CABECA)
c[head] = SKIN
c[kind == CABELO] = (0.075, 0.052, 0.062)
c[kind == FAIXA] = (0.50, 0.095, 0.105)
c[kind == MANGUEIRA] = (0.115, 0.095, 0.105)

# --- Luz dura, em planos -----------------------------------------------------
light = lit(F * 0.45 + R * -0.15 + np.array([0, 0, 0.85])) * 0.5 + 0.5
light = kuwahara(np.repeat(light[..., None], 3, 2), 5)[..., 0]
occ = box(ao, 3)
tone = light * (0.42 + 0.58 * step(0.10, 0.75, occ))
solid = body | gun | (kind == MANGUEIRA) | (kind == FAIXA)
mid, high = step(0.33, 0.355, tone), step(0.70, 0.725, tone)
shade = np.array([0.60, 0.50, 0.58])
planes = (shade + (1 - shade) * mid[..., None]) * (1 + 0.14 * high[..., None])
c = np.where(solid[..., None], c * planes, c)
ink = (1 - step(0.09, 0.14, tone)) * solid
c = over(c, 0.80 * ink, INK)
g = box(c @ np.array([0.30, 0.59, 0.11]), 1)
edge = np.abs(g - np.roll(g, 2, 0)) + np.abs(g - np.roll(g, 2, 1))
c = over(c, step(0.10, 0.20, edge) * (body | gun) * 0.55, INK)
# Borda gasta e mais clara na ponta do pano vermelho.
ember = red * step(0.42, 0.55, lum) * body
c = over(c, 0.55 * ember, (0.66, 0.24, 0.15))

# Cabelo: fios claros em um lado só.
hair = kind == CABELO
strand = kuwahara(np.repeat(lit(R * -0.45 + F * 0.35 + np.array([0, 0, 0.75]))[..., None], 3, 2), 3)[..., 0]
c = over(c, hair * step(0.36, 0.40, strand), (0.135, 0.095, 0.108))
c = over(c, hair * step(0.80, 0.83, strand), (0.265, 0.180, 0.185))

# --- Rosto: tudo desenhado em vista de frente (X para a esquerda dela, Z do queixo ao topo) ---
ys, xs = np.nonzero(head)
q = place[ys, xs] - AXIS
X, Z, Y = q @ R / H, q[:, 2] / H, q @ F / H
nn = n[ys, xs]
f = np.tile(SKIN, (len(X), 1))
front = Y > 0


def smooth_line(pts, k=8):
    """Curva que passa pelos pontos (Catmull-Rom)."""
    p = np.array([pts[0]] + list(pts) + [pts[-1]], dtype=float)
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, k, endpoint=False):
            a, b, cc, dd = p[i - 1], p[i], p[i + 1], p[i + 2]
            out.append(0.5 * (2 * b + (cc - a) * t + (2 * a - 5 * b + 4 * cc - dd) * t**2 + (3 * b - a - 3 * cc + dd) * t**3))
    out.append(p[-2])
    return np.array(out)


def fill(pts, x, soft=True):
    """Dentro de um contorno fechado."""
    p = smooth_line(list(pts) + [pts[0]], 6) if soft else np.array(list(pts) + [pts[0]], dtype=float)
    inside = np.zeros(len(x), dtype=bool)
    for a, b in zip(p[:-1], p[1:]):
        if a[1] == b[1]:
            continue
        cross = (Z < a[1]) != (Z < b[1])
        inside ^= cross & (x < a[0] + (Z - a[1]) / (b[1] - a[1]) * (b[0] - a[0]))
    return inside & front


def stroke(pts, widths, x):
    """Traço de pincel: a largura muda ao longo da linha."""
    p = smooth_line(pts, 8)
    w = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(widths)), widths)
    hit = np.zeros(len(x), dtype=bool)
    for i in range(len(p) - 1):
        v = p[i + 1] - p[i]
        t = np.clip(((x - p[i][0]) * v[0] + (Z - p[i][1]) * v[1]) / (v @ v + 1e-12), 0, 1)
        dist = np.hypot(x - p[i][0] - v[0] * t, Z - p[i][1] - v[1] * t)
        hit |= dist < w[i] + (w[i + 1] - w[i]) * t
    return hit & front


def put(mask, tint, a=1.0):
    f[mask] = f[mask] * (1 - a) + np.array(tint) * a


SHADOW = np.array([0.565, 0.365, 0.345])
DEEP = np.array([0.330, 0.190, 0.205])
AX = np.abs(X)


# A pintura vem da concept art: a metade visível do retrato é esticada sobre a cabeça por pontos de referência.
def load(path):
    im = bpy.data.images.load(path, check_existing=False)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1, :, :3].astype(np.float64)


ZOOM = 6
art = load("C:/MyProjects/TDVR/docs/arte/incendiaria.png")[60:220, 1210:1380]


def sample(a, u, v):
    """Leitura suave em posições quebradas."""
    u, v = np.clip(u, 0, a.shape[1] - 1.001), np.clip(v, 0, a.shape[0] - 1.001)
    i, k = v.astype(int), u.astype(int)
    fv, fu = (v - i)[..., None], (u - k)[..., None]
    return (a[i, k] * (1 - fu) + a[i, k + 1] * fu) * (1 - fv) + (a[i + 1, k] * (1 - fu) + a[i + 1, k + 1] * fu) * fv


gu, gv = np.meshgrid(np.arange(170 * ZOOM) / ZOOM, np.arange(160 * ZOOM) / ZOOM)
art = sample(art, gu, gv)


def inside(pts, u, v):
    hit = np.zeros(u.shape, dtype=bool)
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        if ay != by:
            hit ^= ((v < ay) != (v < by)) & (u < ax + (v - ay) / (by - ay) * (bx - ax))
    return hit


# Coordenadas em oitavos de pixel do recorte, como na grade em que foram marcadas.
g8u, g8v = gu * 8, gv * 8
# Traços que ficam: sobrancelha, olho, nariz e boca. O resto do escuro é mecha pintada, e as mechas já existem em 3D.
keep = inside([(655, 165), (740, 95), (860, 70), (1085, 190), (1085, 260), (960, 290), (970, 405), (850, 445), (640, 262)], g8u, g8v)
keep |= inside([(985, 480), (1210, 480), (1210, 640), (1130, 870), (1000, 850), (825, 790), (820, 730), (1040, 670), (980, 590)], g8u, g8v)
face_area = inside([(640, 130), (800, 0), (1090, 0), (1190, 330), (1210, 560), (1115, 860), (1080, 1090), (1020, 1068), (850, 1035), (440, 925), (460, 560), (560, 350), (640, 250)], g8u, g8v)
tone_of = art @ np.array([0.30, 0.59, 0.11])
hidden = (tone_of < 0.27) & ~keep
hidden = box(hidden.astype(float), 7) > 0.04
good = (face_area & (~hidden | keep)).astype(float)
# Preenche os buracos com a pele em volta, do detalhe fino para o largo.
filled, have = art * good[..., None], good.copy()
for r in (5, 12, 26, 60, 140, 300):
    w = box(good, r)
    m = box(art * good[..., None], r) / np.maximum(w, 1e-6)[..., None]
    use = (have < 0.5) & (w > 0.04)
    filled[use] = m[use]
    have[use] = 1
filled[have < 0.5] = art[good > 0.5].mean(0)
filled = kuwahara(kuwahara(filled, 5), 3)


def around(x):
    """Largura vista de frente -> ângulo em volta da cabeça."""
    y = 0.415 * (1 - np.minimum(np.abs(x) / 0.325, 0.999) ** 2.25) ** (1 / 2.25)
    return np.arctan2(x, y) * 0.40


# (ponto na arte) -> (largura, altura) na cabeça. A largura a partir de 1 já é ângulo.
MARKS = [
    ((655, 245), -0.236, 0.497), ((955, 402), -0.064, 0.452), ((800, 240), -0.158, 0.512), ((900, 262), -0.098, 0.498),
    ((820, 352), -0.142, 0.446), ((720, 300), -0.196, 0.468), ((660, 150), -0.262, 0.580), ((850, 90), -0.172, 0.606), ((1062, 235), -0.046, 0.530),
    ((1112, 320), 0.0, 0.490), ((1118, 410), 0.0, 0.390), ((1140, 490), 0.0, 0.305), ((1165, 575), 0.0, 0.258), ((1112, 640), 0.0, 0.222),
    ((995, 555), -0.074, 0.268), ((1070, 566), -0.036, 0.250), ((1005, 500), -0.062, 0.300),
    ((850, 757), -0.098, 0.146), ((1040, 690), -0.022, 0.183), ((1092, 700), 0.0, 0.178), ((1092, 765), 0.0, 0.150), ((1088, 852), 0.0, 0.104), ((965, 812), -0.052, 0.116),
    ((1010, 895), -0.020, 0.078), ((1050, 1085), 0.0, 0.004), ((860, 1030), -0.090, 0.018), ((680, 395), -0.245, 0.400),
    ((640, 975), -0.190, 0.078), ((440, 920), -0.275, 0.170), ((480, 500), -0.300, 0.370), ((1095, 40), 0.0, 0.680), ((820, 20), -0.180, 0.700),
]
P = np.array([(around(x), z) for _, x, z in MARKS])
Q = np.array([uv for uv, _, _ in MARKS], dtype=float) / 8 * ZOOM


def kernel(r2):
    return r2 * np.log(r2 + 1e-12)


# Curva de placa fina: passa por todos os pontos e dobra o mínimo possível entre eles.
k = len(P)
A = np.zeros((k + 3, k + 3))
A[:k, :k] = kernel(((P[:, None] - P[None]) ** 2).sum(2)) + np.eye(k) * 2e-5
A[:k, k], A[:k, k + 1:], A[k, :k], A[k + 1:, :k] = 1, P, 1, P.T
coef = np.linalg.solve(A, np.vstack([Q, np.zeros((3, 2))]))
AZ = np.arctan2(X, Y) * 0.40
at = np.stack([-np.abs(AZ), Z], 1)
uv_art = np.zeros((len(X), 2))
for a in range(0, len(X), 60000):
    b = at[a:a + 60000]
    uv_art[a:a + 60000] = kernel(((b[:, None] - P[None]) ** 2).sum(2)) @ coef[:k] + coef[k] + b @ coef[k + 1:]
drawn = sample(filled, uv_art[:, 0], uv_art[:, 1])
# A arte é bem escura; sobe até o tom de pele do corpo, sem perder o roxo das sombras.
base = np.median(filled[(good > 0.5) & (filled @ np.array([0.30, 0.59, 0.11]) > 0.36)], axis=0)
GAIN = np.array([0.765, 0.560, 0.485]) / base
drawn = np.clip(drawn * GAIN, 0, 1)
# Lados e testa: a arte não mostra; a pele segue lisa, com o mesmo tom.
trust = (1 - step(0.36, 0.44, np.abs(AZ))) * (1 - step(0.68, 0.76, Z)) * step(-0.03, 0.005, Z)
f = drawn * trust[:, None] + np.array([0.735, 0.525, 0.455]) * (1 - trust[:, None])
PALE = np.array([0.735, 0.525, 0.455])


def soften(mask_x, mask_z, sx, sz, tint, a):
    """Mancha macia de tinta, dos dois lados."""
    m = np.exp(-((AX - mask_x) / sx) ** 2 - ((Z - mask_z) / sz) ** 2)
    w = (step(0.25, 0.60, m) * a * front)[:, None]
    f[:] = f * (1 - w) + np.asarray(tint) * w


# Limpa o que só fazia sentido de perfil: riscos ao lado do nariz, marcas na testa, canto escuro do olho e a boca.
soften(0.085, 0.405, 0.050, 0.030, (0.660, 0.430, 0.390), 0.95)
soften(0.108, 0.408, 0.046, 0.022, (0.640, 0.410, 0.375), 1.0)
soften(0.245, 0.400, 0.055, 0.030, (0.740, 0.500, 0.440), 0.75)
soften(0.0, 0.600, 0.120, 0.052, PALE * 0.98, 0.95)
soften(0.0, 0.545, 0.034, 0.040, PALE * 0.94, 0.95)
soften(0.275, 0.500, 0.034, 0.060, PALE * 0.84, 0.9)
soften(0.0, 0.135, 0.150, 0.062, PALE * 0.98, 1.0)
# Sulco do nariz à boca e sombra sob o lábio.
put(fill([(0.0, 0.222), (0.013, 0.215), (0.011, 0.190), (0, 0.186)], AX), PALE * 0.82)
# Lábios cheios, vinho escuro em cima e rosado embaixo, com o brilho da arte.
put(fill([(-0.104, 0.144), (-0.062, 0.168), (-0.024, 0.189), (0, 0.181), (0.024, 0.189), (0.062, 0.168), (0.104, 0.144), (0.045, 0.150), (0, 0.146), (-0.045, 0.150)], X), (0.330, 0.130, 0.145))
put(fill([(-0.092, 0.145), (-0.045, 0.151), (0, 0.147), (0.045, 0.151), (0.092, 0.145), (0.058, 0.110), (0.022, 0.097), (-0.022, 0.097), (-0.058, 0.110)], X), (0.560, 0.270, 0.270))
put(fill([(-0.060, 0.137), (-0.020, 0.134), (0.012, 0.130), (-0.012, 0.112), (-0.046, 0.117)], X), (0.690, 0.385, 0.365))
put(fill([(-0.050, 0.166), (-0.022, 0.180), (-0.008, 0.172), (-0.028, 0.160)], X), (0.450, 0.200, 0.205))
put(fill([(-0.050, 0.092), (0, 0.086), (0.050, 0.092), (0.026, 0.070), (-0.026, 0.070)], X), (0.540, 0.350, 0.325))
# Menos vermelho na ponta do nariz.
w = (0.45 * np.exp(-(AX / 0.09) ** 2 - ((Z - 0.275) / 0.06) ** 2))[:, None]
f = f * (1 - w) + (f.mean(1, keepdims=True) * np.array([1.29, 0.92, 0.80])) * w


# Manchas de pincel na pele: ondas largas cortadas em poucos tons, sem quadriculado.
def waves(freq, seed):
    rng = np.random.default_rng(seed)
    p3 = np.stack([X, Z, Y], 1)
    total = np.zeros(len(X))
    for _ in range(7):
        total += np.sin(p3 @ (rng.normal(size=3) * freq) + rng.random() * 6.28)
    return np.round(total / 2.6 * 2) / 2


pale = step(0.30, 0.45, f.mean(1))[:, None]
f *= 1 + pale * (0.030 * waves(17, 3) + 0.022 * waves(42, 5))[:, None] * np.array([0.8, 1.0, 1.1])

# Luz de um lado só: o outro cai na sombra arroxeada, com a borda acompanhando o nariz.
key = R * -0.62 + F * 0.62 + np.array([0, 0, 0.48])
face_light = nn @ (key / np.linalg.norm(key))
side = 1 - step(0.30, 0.40, face_light)
f *= 1 - side[:, None] * (1 - np.array([0.66, 0.56, 0.62]))
f *= 1 - (1 - step(-0.12, -0.02, face_light))[:, None] * (1 - np.array([0.62, 0.56, 0.64]))
glow = step(0.90, 0.95, face_light) * (f.mean(1) > 0.45)
f *= 1 + glow[:, None] * np.array([0.10, 0.09, 0.08])
# Sombra do cabelo na testa.
put(fill([(-0.40, 0.95), (0.05, 0.86), (0.40, 0.95), (0.40, 0.55), (0.30, 0.60), (0.20, 0.71), (0.07, 0.785), (-0.10, 0.735), (-0.23, 0.655), (-0.31, 0.55), (-0.42, 0.5)], X), SHADOW * 0.92, 0.75)

# Reforço dos traços finos, que a arte pequena deixa macios.
LINE = np.array([0.075, 0.045, 0.058])
put(stroke([(0.050, 0.531), (0.100, 0.562), (0.170, 0.600), (0.225, 0.596), (0.285, 0.560)], [0.014, 0.017, 0.012, 0.007, 0.001], AX), LINE)
put(stroke([(0.060, 0.450), (0.098, 0.486), (0.155, 0.500), (0.205, 0.500), (0.250, 0.510)], [0.004, 0.010, 0.012, 0.009, 0.001], AX), LINE)
put(stroke([(0.080, 0.441), (0.135, 0.437), (0.190, 0.460), (0.225, 0.492)], [0.001, 0.004, 0.006, 0.005], AX), LINE, 0.9)
# Olhar semicerrado: íris âmbar apagada, cortada pela pálpebra, as duas para o mesmo lado.
eye = fill([(0.076, 0.452), (0.105, 0.474), (0.150, 0.486), (0.200, 0.484), (0.170, 0.455), (0.130, 0.446)], AX)
put(eye, (0.640, 0.530, 0.475))
put(eye & (Z > 0.474), (0.330, 0.225, 0.225))
for sgn in (-1, 1):
    ball = np.hypot(X - (sgn * 0.140 - 0.008), Z - 0.470)
    put(eye & (ball < 0.022), LINE)
    put(eye & (ball < 0.0165) & (Z < 0.472), (0.560, 0.330, 0.140))
    put(eye & (ball < 0.007), LINE)
    put(np.hypot(X - (sgn * 0.140 - 0.017), Z - 0.474) < 0.0042, (0.93, 0.86, 0.76))
put(stroke([(0.108, 0.141), (0.050, 0.150), (0.018, 0.149), (0, 0.146)], [0.004, 0.005, 0.004, 0.004], AX), LINE)
# Debaixo do queixo é tinta; o pescoço volta a clarear para emendar com o colo.
# A linha do queixo sobe até a orelha.
jaw = 0.004 + 0.175 * step(0.10, 0.50, np.abs(AZ)) ** 1.2
under = Z < jaw
put(under, DEEP * 0.8)
put((Z < -0.05), DEEP * 0.75)
# A sombra do queixo termina em ponta, não em linha reta.
throat = Z < -0.105 - 0.085 * np.clip(1 - np.abs(X + 0.03) / 0.13, 0, 1)
put(throat, SHADOW)
put(throat & (X < -0.02), SKIN * 0.93)
# Orelhas e nuca.
ear = (AX > 0.312) & (np.abs(Y + 0.05) < 0.15) & (Z > 0.28) & (Z < 0.54)
put(ear, SKIN * 0.86)
put(ear & (np.hypot((Y + 0.055) / 0.030, (Z - 0.41) / 0.060) < 1), DEEP)
c[ys, xs] = f

# --- Grava e monta o material -----------------------------------------------
c = np.clip(c, 0, 1)
img = bpy.data.images.get("incendiaria_tinta")
if img:
    bpy.data.images.remove(img)
img = bpy.data.images.new("incendiaria_tinta", S, S)
buf = np.ones((S, S, 4), dtype=np.float32)
buf[..., :3] = c
img.pixels.foreach_set(buf.ravel())
img.filepath_raw = OUT + "incendiaria_tinta.png"
img.file_format = 'PNG'
img.save()
body = bpy.data.objects["Incendiaria"]
# O mesmo material do Padre, com outra textura; o contorno é o mesmo.
old = bpy.data.materials.get("Incendiaria tinta")
if old:
    bpy.data.materials.remove(old)
paint = bpy.data.materials["Padre tinta"].copy()
paint.name = "Incendiaria tinta"
for x in paint.node_tree.nodes:
    if x.type == 'TEX_IMAGE':
        x.image = img
me = body.data
me.materials.clear()
me.materials.append(paint)
me.materials.append(bpy.data.materials["Contorno"])
for p in me.polygons:
    p.material_index = 0
for m in list(body.modifiers):
    body.modifiers.remove(m)
sol = body.modifiers.new("Contorno", 'SOLIDIFY')
sol.thickness, sol.offset, sol.use_flip_normals, sol.use_rim, sol.material_offset = 0.006, 1, True, False, 1
bpy.data.scenes["TDVR Incendiaria"].render.engine = 'BLENDER_EEVEE'
result = {"media": float(c.mean()), "rosto": len(X)}
