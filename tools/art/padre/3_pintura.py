# Padre, etapa 3: transforma o que foi assado em pintura de tinta. Também roda dentro do Blender (usa o numpy dele).
import bpy
import numpy as np

OUT = "C:/MyProjects/TDVR/tools/art/padre/"
CACHE = "C:/MyProjects/TDVR/build/padre/assado.npz"
d = np.load(CACHE)
color, place, normal, ao = d["color"], d["place"], d["normal"], d["ao"]
S = color.shape[0]


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def box(a, r):
    """Média numa janela (2r+1)², por soma acumulada."""
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode='edge')
    c = p.cumsum(0).cumsum(1)
    n = 2 * r + 1
    return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)


def kuwahara(img, r):
    """Alisa em pinceladas chapadas sem borrar as bordas."""
    img = img.astype(np.float64)
    lum = img.mean(2)
    m, v = box(img, r // 2), None
    ml, ms = box(lum, r // 2), box(lum * lum, r // 2)
    v = ms - ml * ml
    k = r - r // 2
    best, out = None, None
    for dy in (-k, k):
        for dx in (-k, k):
            vv = np.roll(v, (dy, dx), (0, 1))
            mm = np.roll(m, (dy, dx), (0, 1))
            if best is None:
                best, out = vv, mm
            else:
                w = vv < best
                best = np.where(w, vv, best)
                out = np.where(w[..., None], mm, out)
    return out


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


c = srgb(color)
blue = color[..., 2] - np.maximum(color[..., 0], color[..., 1]) > 0.5
c[blue] = (0.02, 0.02, 0.02)
x, y, z = place[..., 0], place[..., 1], place[..., 2]
face = (z > 0.785) & (y < -0.02) & (np.abs(x - 0.013) < 0.13) & ~blue
# Colarinho: o gerador escreveu rabiscos no branco.
collar = (np.abs(x - 0.012) < 0.035) & (z > 0.68) & (z < 0.80) & (y < -0.09) & (c.mean(2) > 0.38)
flat = kuwahara(kuwahara(c, 3), 2)
fine = kuwahara(c, 2)
# Bordados, metal e couro guardam o desenho; só o pano liso vira mancha grande.
near = box(np.abs(c.mean(2) - box(c.mean(2), 6)), 6)
keep = step(0.015, 0.05, near)[..., None]
flat = flat * (1 - keep) + fine * keep
c = np.where(face[..., None], kuwahara(c, 3), flat)
c[collar] = (0.86, 0.82, 0.76)

lum = c @ np.array([0.30, 0.59, 0.11])
sat = c.max(2) - c.min(2)

# --- Paleta da arte: pano berinjela, osso, vinho, couro -----------------
hair = blue | ((z > 0.84) & (lum < 0.20)) | (face & (z > 0.80) & (lum < 0.17) & (sat < 0.10))
dark = (1 - step(0.10, 0.18, lum)) * ~face
red = step(0.12, 0.22, c[..., 0] - np.maximum(c[..., 1], c[..., 2])) * ~face
cloth = np.array([0.200, 0.166, 0.196])
lifted = cloth * (0.80 + 2.2 * np.clip(lum - 0.04, 0, 0.14))[..., None]
w = (dark * (1 - red))[..., None]
c = c * (1 - w) + lifted * w
wine = np.array([0.47, 0.10, 0.11]) * (0.70 + 0.9 * np.clip(lum, 0, 0.45))[..., None]
c = c * (1 - 0.6 * red[..., None]) + wine * 0.6 * red[..., None]
# Couro mais quente do que o pano.
leather = step(0.12, 0.20, lum) * (1 - step(0.38, 0.48, lum)) * (1 - red) * ~face
c = c * (1 + leather[..., None] * (np.array([1.10, 1.00, 0.88]) - 1))
skin = face & ~hair
c[skin] = np.clip((c[skin] - 0.40) * 1.25 + 0.47, 0, 1) * np.array([1.0, 0.97, 0.93])
c[hair] = (0.105, 0.082, 0.088)

# --- Luz dura vinda de cima e da frente, em três planos --------------------
n = normal / np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-4)
key = np.array([-0.15, -0.38, 0.90])
key /= np.linalg.norm(key)
light = (n @ key) * 0.5 + 0.5
light = kuwahara(np.repeat(light[..., None], 3, 2), 5)[..., 0]
occ = box(ao, 3)
tone = light * (0.42 + 0.58 * step(0.10, 0.75, occ))
mid = step(0.33, 0.355, tone)
high = step(0.70, 0.725, tone)
shade = np.array([0.62, 0.55, 0.62])
lit = shade + (1 - shade) * mid[..., None]
c = c * lit * (1 + 0.12 * high[..., None])
# Cabelo: cada plano da mecha num tom, com a luz vinda de um lado só.
side = np.array([-0.55, -0.45, 0.70])
strand = kuwahara(np.repeat((n @ (side / np.linalg.norm(side)))[..., None], 3, 2), 3)[..., 0]
c[hair] = (0.070, 0.054, 0.062)
c = c + (hair * step(0.36, 0.40, strand))[..., None] * np.array([0.055, 0.040, 0.040])
c = c + (hair * step(0.80, 0.83, strand))[..., None] * np.array([0.130, 0.100, 0.092])
# Preto de tinta no fundo das dobras.
ink = (1 - step(0.09, 0.14, tone)) * ~hair
ink_color = np.array([0.055, 0.042, 0.055])
soft = np.where(face, 0.45, 0.80) * ink
c = c * (1 - soft[..., None]) + ink_color * soft[..., None]
# Traço onde a cor muda de repente: costuras, cruzes, fivelas.
g = box(lum, 1)
edge = np.abs(g - np.roll(g, 2, 0)) + np.abs(g - np.roll(g, 2, 1))
line = step(0.10, 0.20, edge) * ~hair * np.where(face, 0.35, 0.60)
c = c * (1 - line[..., None]) + ink_color * line[..., None]

# --- Grava ----------------------------------------------------------
c = np.clip(c, 0, 1)
img = bpy.data.images.get("padre_tinta")
if img:
    bpy.data.images.remove(img)
img = bpy.data.images.new("padre_tinta", S, S)
buf = np.ones((S, S, 4), dtype=np.float32)
buf[..., :3] = c
img.pixels.foreach_set(buf.ravel())
img.filepath_raw = OUT + "padre_tinta.png"
img.file_format = 'PNG'
img.save()

# --- Material chapado e contorno por casco invertido ----------------------
body = bpy.data.objects["Padre"]


def fresh(name):
    m = bpy.data.materials.get(name)
    if m:
        bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes.clear()
    return m, m.node_tree


paint, t = fresh("Padre tinta")
tex = t.nodes.new('ShaderNodeTexImage')
tex.image = img
uv = t.nodes.new('ShaderNodeUVMap')
uv.uv_map = "Tinta"
t.links.new(uv.outputs[0], tex.inputs[0])
# Um degrau de luz da cena por cima da pintura.
dif = t.nodes.new('ShaderNodeBsdfDiffuse')
dif.inputs[0].default_value = (1, 1, 1, 1)
rgb = t.nodes.new('ShaderNodeShaderToRGB')
ramp = t.nodes.new('ShaderNodeValToRGB')
ramp.color_ramp.interpolation = 'CONSTANT'
ramp.color_ramp.elements[0].color = (0.50, 0.46, 0.56, 1)
ramp.color_ramp.elements[1].position = 0.42
ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
mix = t.nodes.new('ShaderNodeMix')
mix.data_type = 'RGBA'
mix.blend_type = 'MULTIPLY'
mix.inputs[0].default_value = 1
em = t.nodes.new('ShaderNodeEmission')
out = t.nodes.new('ShaderNodeOutputMaterial')
t.links.new(dif.outputs[0], rgb.inputs[0])
t.links.new(rgb.outputs[0], ramp.inputs[0])
t.links.new(tex.outputs[0], mix.inputs[6])
t.links.new(ramp.outputs[0], mix.inputs[7])
t.links.new(mix.outputs[2], em.inputs[0])
t.links.new(em.outputs[0], out.inputs[0])

outline, t = fresh("Contorno")
geo = t.nodes.new('ShaderNodeNewGeometry')
black = t.nodes.new('ShaderNodeEmission')
black.inputs[0].default_value = (0.004, 0.003, 0.004, 1)
clear = t.nodes.new('ShaderNodeBsdfTransparent')
ms = t.nodes.new('ShaderNodeMixShader')
out = t.nodes.new('ShaderNodeOutputMaterial')
t.links.new(geo.outputs['Backfacing'], ms.inputs[0])
t.links.new(black.outputs[0], ms.inputs[1])
t.links.new(clear.outputs[0], ms.inputs[2])
t.links.new(ms.outputs[0], out.inputs[0])

me = body.data
me.materials.clear()
me.materials.append(paint)
me.materials.append(outline)
for p in me.polygons:
    p.material_index = 0
for m in list(body.modifiers):
    body.modifiers.remove(m)
sol = body.modifiers.new("Contorno", 'SOLIDIFY')
sol.thickness = 0.007
sol.offset = 1
sol.use_flip_normals = True
sol.use_rim = False
sol.material_offset = 1
result = {"media": float(c.mean())}
