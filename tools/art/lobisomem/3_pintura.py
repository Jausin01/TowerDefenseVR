# Lobisomem, etapa 3: pintura de tinta, com a mesma paleta e a mesma luz dos heróis.
import bpy
import numpy as np

exec(open("C:/MyProjects/TDVR/tools/art/" + globals().get("CRIATURA", "lobisomem") + "/formas.py", encoding="utf-8").read())
NAME = TUDO[FORMA]["tinta"]
d = np.load(OBRA + FORMA + ".npz")
color, place, normal, ao = d["color"], d["place"], d["normal"], d["ao"]
d.close()
S = color.shape[0]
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


c = srgb(color).astype(np.float32)
x, y, z = place[..., 0], place[..., 1], place[..., 2]
head = (z > TUDO[FORMA]["cabeca"]) & (abs(x) < TUDO[FORMA].get("cabeca_x", 9))
flat, fine = kuwahara(kuwahara(c, 6), 4), c * 0.5 + kuwahara(c, 3) * 0.5
near = box(np.abs(c.mean(2) - box(c.mean(2), 10)), 10)
keep = step(0.010, 0.032, near)[..., None]
c = flat * (1 - keep) + fine * keep
LUM = np.array([0.30, 0.59, 0.11])
lum = c @ LUM
sat = c.max(2) - c.min(2)
redness = c[..., 0] - np.maximum(c[..., 1], c[..., 2])

# --- Paleta: couro berinjela, vinho, pele pálida e osso ----------------------------
red = step(0.12, 0.22, redness) * (1 - step(0.42, 0.55, lum))
dark = (1 - step(0.13, 0.24, lum)) * (1 - red)
cloth = np.array([0.185, 0.155, 0.190]) * (0.62 + 3.2 * np.clip(lum - 0.03, 0, 0.18))[..., None]
c = c * (1 - 0.85 * dark[..., None]) + cloth * 0.85 * dark[..., None]
wine = np.array([0.47, 0.085, 0.100]) * (0.68 + 1.0 * np.clip(lum, 0, 0.45))[..., None]
c = c * (1 - 0.65 * red[..., None]) + wine * 0.65 * red[..., None]
pale = step(0.34, 0.48, lum) * (1 - red)
c = c * (1 - 0.6 * pale[..., None]) + lum[..., None] * np.array([1.06, 0.93, 0.82]) * 0.6 * pale[..., None]

# --- Luz dura em planos -----------------------------------------------------------
light = lit((-0.15, -0.38, 0.90)) * 0.5 + 0.5
light = kuwahara(np.repeat(light[..., None], 3, 2), 9)[..., 0]
occ = box(ao, 6)
tone = light * (0.42 + 0.58 * step(0.10, 0.75, occ))
mid, high = step(0.33, 0.355, tone), step(0.70, 0.725, tone)
shade = np.array([0.62, 0.52, 0.60])
c = c * (shade + (1 - shade) * mid[..., None]) * (1 + 0.14 * high[..., None])
c = over(c, (1 - step(0.09, 0.14, tone)) * np.where(head, 0.45, 0.80), INK)
g = box(lum, 2)
edge = np.abs(g - np.roll(g, 3, 0)) + np.abs(g - np.roll(g, 3, 1))
c = over(c, step(0.10, 0.20, edge) * np.where(head, 0.35, 0.58), INK)

# --- Grava e monta o material -----------------------------------------------
# Pintado no dobro do tamanho: a média de cada 4 pontos tira o serrilhado.
S //= 2
c = np.clip(c, 0, 1).reshape(S, 2, S, 2, 3).mean((1, 3))
img = bpy.data.images.get(NAME)
if img:
    bpy.data.images.remove(img)
img = bpy.data.images.new(NAME, S, S)
buf = np.ones((S, S, 4), dtype=np.float32)
buf[..., :3] = c
img.pixels.foreach_set(buf.ravel())
img.filepath_raw = ARTE + NAME + ".png"
img.file_format = 'PNG'
img.save()
body = bpy.data.objects[FORMA]
# O mesmo material do Padre, com outra textura; o contorno é o mesmo.
old = bpy.data.materials.get(FORMA + " tinta")
if old:
    bpy.data.materials.remove(old)
paint = bpy.data.materials["Padre tinta"].copy()
paint.name = FORMA + " tinta"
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
bpy.data.scenes[CENA].render.engine = 'BLENDER_EEVEE'
result = {"media": float(c.mean())}
