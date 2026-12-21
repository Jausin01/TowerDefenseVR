# Padre, etapa 1: parte do modelo do Meshy, corrige proporções, refaz o cabelo e reduz a malha.
# Roda dentro do Blender, com o objetos "Meshy_Padre" (Priest.glb) e "Meshy_Estaca" (Priest_Dagger.glb) na cena.
import bpy, bmesh, math, random
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

TARGET_TRIS = 7000
HEAD = Vector((0.012, -0.04, 0.89))
NECK = Vector((0.012, -0.02, 0.775))
HEAD_SCALE = 1.24
# Onde a mão segura e para onde a estaca aponta, medidos no original.
GRIP = Vector((-0.368, -0.050, -0.078))
STAKE_AXIS = Vector((-0.07, -0.33, -0.23)).normalized()


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def grow_head(p):
    around = Vector(((p.x - HEAD.x) / 0.16, (p.y - HEAD.y) / 0.17)).length
    w = smooth(0.765, 0.83, p.z) * (1.0 - smooth(0.85, 1.05, around))
    return p.lerp(NECK + (p - NECK) * HEAD_SCALE, w)


scene = bpy.context.scene
old = bpy.data.collections.get("Padre TDVR")
if old:
    for o in list(old.objects):
        bpy.data.objects.remove(o, do_unlink=True)
else:
    old = bpy.data.collections.new("Padre TDVR")
    scene.collection.children.link(old)

source = bpy.data.objects["Meshy_Padre"]
body = source.copy()
body.data = source.data.copy()
body.name = "Padre"
# Cópia: a etapa 2 mexe nos nós, e o original não pode mudar.
body.data.materials[0] = body.data.materials[0].copy()
old.objects.link(body)
body.matrix_world = source.matrix_world
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

bm = bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
# Migalhas soltas do gerador.
todo = set(bm.verts)
while todo:
    stack = [todo.pop()]
    island = set(stack)
    while stack:
        for e in stack.pop().link_edges:
            for v in e.verts:
                if v not in island:
                    island.add(v)
                    todo.discard(v)
                    stack.append(v)
    if len(island) < 12:
        bmesh.ops.delete(bm, geom=list(island), context='VERTS')
# A estaca fina, fundida à mão, sai com o cabo; o buraco fecha e entra a do arquivo separado.
def in_old_stake(p):
    away = (p - GRIP).cross(STAKE_AXIS).length
    return p.x < -0.33 and p.y < -0.055 and away < 0.05


bmesh.ops.delete(bm, geom=[v for v in bm.verts if in_old_stake(v.co)], context='VERTS')
rim = [e for e in bm.edges if e.is_boundary and (e.verts[0].co - GRIP).length < 0.09]
bmesh.ops.triangulate(bm, faces=bmesh.ops.holes_fill(bm, edges=rim, sides=0)["faces"])
for v in bm.verts:
    v.co = grow_head(v.co)
bm.to_mesh(body.data)
bm.free()

# O rosto fica com mais triângulos do que o resto.
group = body.vertex_groups.new(name="menos")
for v in body.data.vertices:
    face = v.co.z > 0.80 and v.co.y < -0.05 and abs(v.co.x - HEAD.x) < 0.12
    group.add([v.index], 0.25 if face else 1.0, 'REPLACE')
mod = body.modifiers.new("Reduz", 'DECIMATE')
mod.ratio = TARGET_TRIS / len(body.data.polygons)
mod.vertex_group = "menos"
mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=mod.name)

# --- Cabelo em mechas -------------------------------------------------
center = NECK + (Vector((0.013, -0.036, 0.895)) - NECK) * HEAD_SCALE
radii = Vector((0.088, 0.104, 0.103)) * HEAD_SCALE
random.seed(7)
verts, faces = [], []


skull = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())


def on_scalp(azimuth, elevation, lift):
    # azimuth 0 = testa, 90 = lado +X, 180 = nuca. O raio vem de fora e para no crânio.
    a, e = math.radians(azimuth), math.radians(elevation)
    n = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    rim = Vector((n.x * radii.x, n.y * radii.y, n.z * radii.z)).length
    hit = skull.ray_cast(center + n * rim * 1.15, -n, rim)[0]
    return (hit or center + n * rim * 0.9) + n * lift, n


def lock(az0, el0, az1, el1, width, thick, flick):
    """Mecha: nasce em (az0, el0), segue o crânio até (az1, el1) e a ponta se afasta."""
    steps = 5
    base = len(verts)
    pts = []
    for i in range(steps):
        t = i / (steps - 1)
        lift = 0.002 + 0.010 * math.sin(t * math.pi * 0.8) + flick * t * t
        pts.append(on_scalp(az0 + (az1 - az0) * t, el0 + (el1 - el0) * t, lift))
    for i, (p, n) in enumerate(pts):
        a = pts[max(i - 1, 0)][0]
        b = pts[min(i + 1, steps - 1)][0]
        side = (b - a).cross(n).normalized()
        w = width * [0.55, 1.0, 0.95, 0.62, 0.0][i]
        h = thick * [0.7, 1.0, 0.9, 0.6, 0.0][i]
        if i == steps - 1:
            verts.append(p)
        else:
            verts.extend([p - side * w, p + n * h, p + side * w])
    for i in range(steps - 2):
        for k in range(2):
            a = base + i * 3 + k
            faces.append((a, a + 1, a + 4, a + 3))
    tip = base + (steps - 1) * 3
    last = tip - 3
    faces.append((last, last + 1, tip))
    faces.append((last + 1, last + 2, tip))


def j(x):
    return random.uniform(-x, x)


# Camada de trás e dos lados: curta, até a orelha e a nuca.
for az in range(80, 281, 20):
    back = abs(az - 180) < 65
    lock(az + j(5), 30 + j(6), az + j(16), (-34 if back else -8) + j(8), 0.028, 0.014, 0.008 + random.random() * 0.030)
for az in range(66, 296, 23):
    lock(az + j(6), 64 + j(6), az + j(18), 6 + j(10), 0.032, 0.016, 0.010 + random.random() * 0.030)
# Topo: penteado para trás e para os lados, a partir do repartido.
for az in (20, 55, 95, 135, 180, 225, 265, 305, 340):
    lock(az * 0.4 + 12, 84, az + j(10), 36 + j(8), 0.034, 0.018, 0.014 + random.random() * 0.026)
for az in (0, 90, 180, 270):
    lock(az, 60, az + 170, 62, 0.034, 0.016, 0.004)
# Franja: duas cortinas repartidas, com pontas soltas na testa.
lock(8, 72, -30, 33, 0.028, 0.015, 0.010)
lock(4, 74, -50, 20, 0.030, 0.016, 0.012)
lock(0, 68, -66, 2, 0.026, 0.013, 0.010)
lock(14, 72, 32, 34, 0.028, 0.015, 0.010)
lock(16, 74, 52, 18, 0.030, 0.016, 0.012)
lock(18, 68, 68, 0, 0.026, 0.013, 0.010)
lock(10, 66, -12, 27, 0.017, 0.010, 0.008)
lock(9, 66, 20, 24, 0.015, 0.009, 0.008)

mesh = bpy.data.meshes.new("Cabelo")
mesh.from_pydata(verts, [], faces)
hair = bpy.data.objects.new("Cabelo", mesh)
old.objects.link(hair)
bm = bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.triangulate(bm, faces=bm.faces)
# Normais para fora do crânio.
for f in bm.faces:
    f.normal_update()
    if f.normal.dot(f.calc_center_median() - center) < 0:
        f.normal_flip()
bm.to_mesh(mesh)
bm.free()
# Azul puro: a pintura reconhece o cabelo por esta cor.
mat = bpy.data.materials.get("Cabelo") or bpy.data.materials.new("Cabelo")
mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 1, 1)
mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
mesh.materials.append(mat)
# --- Estaca, maior do que a original para ser vista de longe -------------
src = bpy.data.objects["Meshy_Estaca"]
stake = src.copy()
stake.data = src.data.copy()
stake.name = "Estaca"
old.objects.link(stake)
# O metal (+Z do arquivo) aponta para o inimigo; a mão segura a madeira.
turn = STAKE_AXIS.to_track_quat('Z', 'Y').to_matrix().to_4x4()
stake.data.transform(Matrix.Translation(GRIP) @ turn @ Matrix.Diagonal((0.52, 0.52, 0.40, 1)) @ Matrix.Translation((0, 0, 0.45)))
stake.matrix_world = Matrix.Identity(4)
bpy.ops.object.select_all(action='DESELECT')
stake.select_set(True)
bpy.context.view_layer.objects.active = stake
mod = stake.modifiers.new("Reduz", 'DECIMATE')
mod.ratio = 0.35
bpy.ops.object.modifier_apply(modifier=mod.name)
stake.data.materials[0] = stake.data.materials[0].copy()
stake.data.materials[0].name = "Estaca"
for p in list(body.data.polygons) + list(stake.data.polygons):
    p.use_smooth = True
result = {"corpo": len(body.data.polygons), "cabelo": len(mesh.polygons), "estaca": len(stake.data.polygons)}
