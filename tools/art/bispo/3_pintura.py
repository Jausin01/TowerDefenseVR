# Bispo, etapa 3: pintura de tinta, com a mesma paleta e a mesma luz do Padre.
import bpy
import numpy as np

OUT = "C:/MyProjects/TDVR/tools/art/bispo/"
d = np.load("C:/MyProjects/TDVR/build/bispo/assado.npz")
color, place, normal, ao, kind = d["color"], d["place"], d["normal"], d["ao"], d["kind"]
d.close()
S = color.shape[0]
CORPO, CABECA, SINO = 1, 2, 3
INK = np.array([0.055, 0.042, 0.055])


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def box(a, r):
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode='edge')
    c = p.cumsum(0, dtype=np.float64).cumsum(1)
    n = 2 * r + 1
    return ((c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)).astype(np.float32)


def kuwahara(img, r):
    img = img.astype(np.float32)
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


c = srgb(color)
x, y, z = place[..., 0] - 0.077, place[..., 1], place[..., 2]
head, bell = kind == CABECA, kind == SINO
flat, fine = kuwahara(kuwahara(c, 5), 3), c * 0.5 + kuwahara(c, 3) * 0.5
near = box(np.abs(c.mean(2) - box(c.mean(2), 10)), 10)
keep = step(0.010, 0.032, near)[..., None]
flat = flat * (1 - keep) + fine * keep
raw = c
c = np.where(head[..., None], kuwahara(kuwahara(c, 10), 6), flat)
# Rosto: abaixo da mitra, na frente das têmporas.
skin = head & (z < 0.792 - 0.55 * np.clip(np.abs(x) - 0.03, 0, 1)) & (z > 0.665) & (y < 0.085)
# O rosto tem traços finos: alisa bem menos do que a mitra, e a aba clara não é pele.
skin &= (c @ np.array([0.30, 0.59, 0.11])) < 0.66
face = kuwahara(raw, 6)
c[skin] = face[skin]
LUM = np.array([0.30, 0.59, 0.11])
lum = c @ LUM
sat = c.max(2) - c.min(2)
redness = c[..., 0] - np.maximum(c[..., 1], c[..., 2])

# --- Paleta: pano berinjela, osso envelhecido, vinho e bronze ------------------
red = step(0.12, 0.22, redness) * ~skin
dark = (1 - step(0.12, 0.21, lum)) * (1 - red) * ~skin * ~bell
cloth = np.array([0.190, 0.158, 0.192]) * (0.80 + 2.2 * np.clip(lum - 0.04, 0, 0.15))[..., None]
c = c * (1 - dark[..., None]) + cloth * dark[..., None]
wine = np.array([0.47, 0.095, 0.105]) * (0.68 + 1.0 * np.clip(lum, 0, 0.45))[..., None]
c = c * (1 - 0.65 * red[..., None]) + wine * 0.65 * red[..., None]
# O branco do Meshy é rosado e limpo; o da arte é osso, com ferrugem nas bordas.
bone = step(0.42, 0.55, lum) * (1 - step(0.20, 0.30, sat)) * (1 - red) * ~skin * ~bell
c = c * (1 - bone[..., None]) + (lum[..., None] * np.array([1.02, 0.94, 0.81])) * bone[..., None]
stain = np.sin(x * 61 + z * 23) + np.sin(z * 47 - y * 38 + 1.3) + np.sin(x * 29 - z * 71 + y * 17)
c = over(c, bone * step(1.35, 1.55, stain) * 0.45, (0.60, 0.44, 0.33))
brass = step(0.10, 0.18, sat) * step(0.20, 0.30, lum) * (1 - red) * (1 - bone) * ~skin
c = c * (1 - 0.45 * brass[..., None]) + np.array([0.80, 0.60, 0.36]) * (lum[..., None] * 1.15) * 0.45 * brass[..., None]
# Sino: bronze mais claro, para ser lido de longe.
metal = np.clip(0.20 + lum * 1.25, 0, 0.95)[..., None] * np.array([0.86, 0.64, 0.40])
c = np.where(bell[..., None], c * 0.35 + metal * 0.65, c)
# Pele cinzenta de cera, puxada para o tom da arte.
m = np.median(lum[skin])
s = np.clip((lum - m) * 1.7 + 0.56, 0.04, 0.90)[..., None] * np.array([1.0, 0.835, 0.755])
c = np.where(skin[..., None], c * 0.20 + s * 0.80, c)

# --- Luz dura em planos -----------------------------------------------------------
light = lit((-0.15, -0.38, 0.90)) * 0.5 + 0.5
light = kuwahara(np.repeat(light[..., None], 3, 2), 9)[..., 0]
occ = box(ao, 6)
tone = light * (0.42 + 0.58 * step(0.10, 0.75, occ))
mid, high = step(0.33, 0.355, tone), step(0.70, 0.725, tone)
shade = np.array([0.62, 0.55, 0.62])
planes = (shade + (1 - shade) * mid[..., None]) * (1 + 0.12 * high[..., None])
c = c * np.where(skin[..., None], 1, planes)
# No rosto a luz vem de um lado, como no retrato.
side = lit((-0.62, -0.55, 0.45))
c = np.where(skin[..., None], c * (1 - (1 - step(0.18, 0.26, side))[..., None] * np.array([0.36, 0.44, 0.38])), c)
ink = (1 - step(0.09, 0.14, tone)) * np.where(skin, 0.35, 0.80)
c = over(c, ink, INK)
g = box(lum, 2)
edge = np.abs(g - np.roll(g, 3, 0)) + np.abs(g - np.roll(g, 3, 1))
c = over(c, step(0.10, 0.20, edge) * np.where(skin, 0.15, np.where(head, 0.40, 0.58)), INK)

# --- Rosto: traços do retrato, desenhados de frente ------------------------------------
zone = head & (z > 0.665) & (z < 0.80) & (y < 0.07)
rows, cols = np.nonzero(zone)
X, Z = x[rows, cols] * 10, (z[rows, cols] - 0.72) * 10
front, AX = np.ones(len(X), dtype=bool), np.abs(X)
f = c[rows, cols]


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


HOLLOW = np.array([0.300, 0.225, 0.225])
# Bochecha cavada, olheira funda, sulcos da idade.
put(fill([(0.50, 0.30), (0.33, 0.10), (0.27, -0.14), (0.36, -0.20), (0.46, -0.02)], AX), HOLLOW, 0.60)
put(fill([(0.11, 0.53), (0.20, 0.61), (0.36, 0.62), (0.50, 0.54), (0.42, 0.40), (0.24, 0.37), (0.13, 0.42)], AX), HOLLOW * 0.75, 0.72)
put(stroke([(0.13, 0.22), (0.20, 0.10), (0.25, -0.04)], [0.004, 0.012, 0.003], AX), HOLLOW, 0.85)
put(stroke([(0.03, 0.62), (0.045, 0.52)], [0.010, 0.002], AX), INK, 0.8)
# Olho estreito e pálido, com a pupila quase apagada.
eye = fill([(0.20, 0.475), (0.28, 0.515), (0.37, 0.510), (0.42, 0.480), (0.33, 0.455), (0.25, 0.455)], AX)
put(eye, (0.80, 0.74, 0.62))
for side_x in (-0.30, 0.32):
    put(eye & (np.hypot(X - side_x, Z - 0.492) < 0.026), INK)
put(stroke([(0.17, 0.465), (0.28, 0.530), (0.38, 0.525), (0.46, 0.480)], [0.008, 0.020, 0.018, 0.004], AX), INK)
put(stroke([(0.21, 0.455), (0.32, 0.440), (0.41, 0.468)], [0.003, 0.009, 0.004], AX), INK, 0.85)
put(fill([(0.07, 0.555), (0.09, 0.625), (0.28, 0.700), (0.49, 0.650), (0.30, 0.640), (0.16, 0.580)], AX, False), INK)
# Boca fina, virada para baixo.
put(stroke([(0.225, -0.055), (0.12, -0.002), (0.04, 0.004), (0, -0.004)], [0.006, 0.014, 0.012, 0.012], AX), INK)
put(fill([(-0.11, -0.07), (0, -0.06), (0.11, -0.07), (0.06, -0.115), (-0.06, -0.115)], X), HOLLOW, 0.55)
c[rows, cols] = f

# --- Grava e monta o material -----------------------------------------------
# Pintado no dobro do tamanho: a média de cada 4 pontos tira o serrilhado.
S //= 2
c = np.clip(c, 0, 1).reshape(S, 2, S, 2, 3).mean((1, 3))
img = bpy.data.images.get("bispo_tinta")
if img:
    bpy.data.images.remove(img)
img = bpy.data.images.new("bispo_tinta", S, S)
buf = np.ones((S, S, 4), dtype=np.float32)
buf[..., :3] = c
img.pixels.foreach_set(buf.ravel())
img.filepath_raw = OUT + "bispo_tinta.png"
img.file_format = 'PNG'
img.save()
body = bpy.data.objects["Bispo"]
# O mesmo material do Padre, com outra textura; o contorno é o mesmo.
old = bpy.data.materials.get("Bispo tinta")
if old:
    bpy.data.materials.remove(old)
paint = bpy.data.materials["Padre tinta"].copy()
paint.name = "Bispo tinta"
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
bpy.data.scenes["TDVR Bispo"].render.engine = 'BLENDER_EEVEE'
result = {"media": float(c.mean())}
