# Lobisomem, etapa 2: abre um mapa novo e assa cor, posição, normal e oclusão a partir da versão detalhada.
import bpy, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# O dobro do tamanho final: a pintura reduz no fim, sem serrilhado.
SIZE = 4096
exec(open("C:/MyProjects/TDVR/tools/art/" + globals().get("CRIATURA", "lobisomem") + "/formas.py", encoding="utf-8").read())
scene = bpy.data.scenes[CENA]
bpy.context.window.scene = scene
col = bpy.data.collections[FORMA + " TDVR"]
RAW = CRUA


def only(*objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


body = bpy.data.objects[FORMA]
me = body.data
me.uv_layers.new(name="Tinta")
me.uv_layers.active = me.uv_layers["Tinta"]

# Quanto cada face aparece, vista de fora: o que fica escondido dentro do manto ganha pouco espaço no mapa.
tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
eyes = [Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        for e in (math.radians(8), math.radians(42)) for a in (math.radians(22.5 * i) for i in range(16))]
seen = []
for p in me.polygons:
    hits = sum(1 for e in eyes if p.normal.dot(e) > 0.15 and tree.ray_cast(p.center + e * 0.002, e)[0] is None)
    weight = 0.18 + 0.72 * min(1.0, hits / 5)
    # O rosto é o que mais se olha de perto.
    if hits and p.center.z > TUDO[FORMA]["cabeca"] and abs(p.center.x) < TUDO[FORMA].get("cabeca_x", 9) and p.normal.y < 0.2:
        weight *= 2.0
    seen.append(weight)


def scale_islands():
    """Muda o tamanho de cada ilha conforme o quanto ela aparece."""
    uv = me.uv_layers["Tinta"].data
    up = {}

    def root(k):
        while up[k] != k:
            up[k] = up[up[k]]
            k = up[k]
        return k

    faces = [p for p in me.polygons]
    key = lambda l: (me.loops[l].vertex_index, round(uv[l].uv.x, 5), round(uv[l].uv.y, 5))
    for p in faces:
        ks = [key(l) for l in p.loop_indices]
        for k in ks:
            up.setdefault(k, k)
        for k in ks[1:]:
            up[root(k)] = root(ks[0])
    groups = {}
    for p in faces:
        groups.setdefault(root(key(p.loop_start)), []).append(p)
    for g in groups.values():
        w = sum(seen[p.index] * p.area for p in g) / max(sum(p.area for p in g), 1e-12)
        for p in g:
            for l in p.loop_indices:
                uv[l].uv = uv[l].uv * w


only(body)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.reveal()
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.001)
bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.average_islands_scale()
bpy.ops.object.mode_set(mode='OBJECT')
scale_islands()
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, margin=0.0012, shape_method='CONCAVE')
bpy.ops.object.mode_set(mode='OBJECT')

# --- Assar -----------------------------------------------------------------
scene.render.engine = 'CYCLES'
for c in scene.collection.children:
    c.hide_render = c.name != col.name
scene.render.bake.margin = 8
scene.render.bake.use_clear = True
only(body)


detail = bpy.data.objects[FORMA + " detalhe"]
bpy.data.collections[RAW].hide_render = False
for o in bpy.data.collections[RAW].objects:
    o.hide_render = o != detail


def grab(kind, wire=None, samples=1, from_detail=False):
    """from_detail: lê a versão detalhada, que tem o mapa do Meshy intacto, e grava no mapa novo."""
    img = bpy.data.images.new("assa_tmp", SIZE, SIZE, float_buffer=True)
    img.colorspace_settings.name = 'Non-Color'
    undo = []
    detail.hide_render = not from_detail
    for mat in me.materials:
        n = mat.node_tree.nodes.new('ShaderNodeTexImage')
        n.image = img
        mat.node_tree.nodes.active = n
        undo.append((mat.node_tree, [n], None, None))
    for i, mat in enumerate((detail.data if from_detail else me).materials):
        t = mat.node_tree
        if wire:
            out = [x for x in t.nodes if x.type == 'OUTPUT_MATERIAL'][0]
            before = out.inputs[0].links[0].from_socket
            em = t.nodes.new('ShaderNodeEmission')
            wire(t, em, i)
            t.links.new(em.outputs[0], out.inputs[0])
            undo.append((t, [em], out, before))
    b = scene.render.bake
    b.use_selected_to_active = from_detail
    # Folga maior que o erro da redução: senão a leitura começa por baixo do pano branco e pega o preto.
    b.cage_extrusion, b.max_ray_distance = 0.028, 0.08
    if from_detail:
        only(body, detail)
    else:
        only(body)
    scene.cycles.samples = samples
    if kind == 'NORMAL':
        bpy.ops.object.bake(type='NORMAL', normal_space='OBJECT')
    else:
        bpy.ops.object.bake(type=kind)
    a = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    for t, extra, out, before in undo:
        if out:
            t.links.new(before, out.inputs[0])
        for x in extra:
            t.nodes.remove(x)
    b.use_selected_to_active = False
    bpy.data.images.remove(img)
    return a.reshape(SIZE, SIZE, 4)[:, :, :3].copy()


def color_wire(t, em, i):
    s = [x for x in t.nodes if x.type == 'BSDF_PRINCIPLED'][0].inputs['Base Color']
    if s.is_linked:
        t.links.new(s.links[0].from_socket, em.inputs[0])
    else:
        em.inputs[0].default_value = s.default_value


def place_wire(t, em, i):
    g = t.nodes.new('ShaderNodeNewGeometry')
    t.links.new(g.outputs['Position'], em.inputs[0])


color = grab('EMIT', color_wire, samples=8, from_detail=True)
place = grab('EMIT', place_wire)
normal = grab('NORMAL', samples=4, from_detail=True) * 2 - 1
ao = grab('AO', samples=48)[:, :, 0]
np.savez(OBRA + FORMA + ".npz", color=color, place=place, normal=normal, ao=ao)
for o in bpy.data.collections[RAW].objects:
    o.hide_render = False
result = {"tris": len(me.polygons), "ao": float(ao.mean())}
