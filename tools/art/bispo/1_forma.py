# Bispo, etapa 1: corpo do Meshy reduzido, sem o sino fundido; entra o sino do arquivo separado.
# Precisa de "Meshy_Bispo" e "Meshy_Sino" na cena "TDVR Bispo".
import bpy, bmesh, math
import numpy as np
from mathutils import Matrix, Vector

BODY_TRIS, HEAD_TRIS, BELL_TRIS = 6900, 1500, 1300
HEAD = Vector((0.077, 0.062, 0))
# Argola do sino, dentro do punho direito: é também onde o osso do sino gira.
RING = Vector((-0.292, -0.058, -0.012))
BELL_SCALE = 0.27

scene = bpy.data.scenes["TDVR Bispo"]
bpy.context.window.scene = scene
raw = bpy.data.collections["Meshy Bispo"]
col = bpy.data.collections.get("Bispo TDVR")
if col:
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
else:
    col = bpy.data.collections.new("Bispo TDVR")
    scene.collection.children.link(col)


def pick(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def reduce(o, tris):
    pick(o)
    m = o.modifiers.new("Reduz", 'DECIMATE')
    m.ratio = min(1, tris / len(o.data.polygons))
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)


def light(name, tris):
    """Versão intermediária: os originais têm milhões de triângulos e isto demora, então fica guardada."""
    o = bpy.data.objects.get(name + "_leve")
    if o:
        return o
    o = bpy.data.objects[name].copy()
    o.data = o.data.copy()
    o.name = name + "_leve"
    raw.objects.link(o)
    pick(o)
    m = o.modifiers.new("Solda", 'WELD')
    m.merge_threshold = 1e-6
    bpy.ops.object.modifier_apply(modifier=m.name)
    reduce(o, tris)
    return o


def piece(source, name, material, keep):
    o = source.copy()
    o.data = source.data.copy()
    o.name = name
    o.data.materials[0] = o.data.materials[0].copy()
    o.data.materials[0].name = material
    col.objects.link(o)
    o.hide_render = False
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(f)], context='FACES')
    crumbs(bm)
    bm.to_mesh(o.data)
    bm.free()
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def crumbs(bm, small=60):
    """Tira os pedacinhos soltos."""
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
        if len(island) < small:
            bmesh.ops.delete(bm, geom=list(island), context='VERTS')


whole = light("Meshy_Bispo", 70000)
bell_src = light("Meshy_Sino", 16000)

# Cor de cada face, para separar as fitas vermelhas do sino e da corrente.
tex = [x for x in whole.data.materials[0].node_tree.nodes if x.type == 'BSDF_PRINCIPLED'][0].inputs["Base Color"].links[0].from_node.image
W, Ht = tex.size
px = np.empty(W * Ht * 4, dtype=np.float32)
tex.pixels.foreach_get(px)
px = px.reshape(Ht, W, 4)
uv = np.empty(len(whole.data.loops) * 2)
whole.data.uv_layers[0].data.foreach_get("uv", uv)
mid = uv.reshape(-1, 3, 2).mean(1) % 1
rgb = px[(mid[:, 1] * (Ht - 1)).astype(int), (mid[:, 0] * (W - 1)).astype(int), :3]
redness = rgb[:, 0] - rgb[:, 1:].max(1)
del px


def in_head(p):
    r = math.hypot(p.x - HEAD.x, p.y - HEAD.y)
    return p.z > 0.752 and p.y < 0.20 or (p.z > 0.655 and r < 0.070)


def old_bell(f):
    p = f.calc_center_median()
    if not (p.x < -0.178 and -0.70 < p.z < -0.034):
        return False
    # O manto começa depois desta linha.
    if p.x > -0.19 - 0.33 * max(0, -0.30 - p.z) and p.y > -0.10:
        return False
    if p.y < -0.095:
        return True
    # Elos da corrente antiga, logo abaixo da mão.
    return p.x < (-0.215 if p.z > -0.16 else -0.25) and redness[f.index] < 0.10


body = piece(whole, "Bispo", "Corpo", lambda f: not old_bell(f) and not in_head(f.calc_center_median()))
head = piece(whole, "Cabeca", "Cabeca", lambda f: in_head(f.calc_center_median()))
bell = piece(bell_src, "Sino", "Sino", lambda f: True)
# A versão detalhada, já sem o sino antigo, fica guardada só para dar cor e relevo à reduzida.
old = bpy.data.objects.get("Bispo detalhe")
if old:
    bpy.data.objects.remove(old, do_unlink=True)
hang = Matrix.Rotation(math.radians(-17), 4, 'X') @ Matrix.Rotation(math.radians(6), 4, 'Y')
# A argola do arquivo fica em z = 0,80. O sino pende um pouco para a frente e para fora do manto.
bell.data.transform(Matrix.Translation(RING) @ hang @ Matrix.Scale(BELL_SCALE, 4) @ Matrix.Translation((0, 0, -0.80)))
fine = []
for o in (body, head, bell):
    f = o.copy()
    f.data = o.data.copy()
    raw.objects.link(f)
    f.data.uv_layers[0].name = "Meshy"
    f.data.materials[0] = o.data.materials[0].copy()
    f.data.materials[0].name = "Detalhe " + o.name
    fine.append(f)
pick(fine[0])
for f in fine:
    f.select_set(True)
bpy.ops.object.join()
fine[0].name = "Bispo detalhe"
reduce(body, BODY_TRIS)
reduce(head, HEAD_TRIS)
reduce(bell, BELL_TRIS)
result = {o.name: len(o.data.polygons) for o in col.objects}
result["total"] = sum(result.values())
