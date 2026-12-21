# Bispo, etapa 2: junta as peças, abre um mapa novo e assa cor, posição, normal, oclusão e a peça de cada ponto.
import bpy, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# O dobro do tamanho final: a pintura reduz no fim, sem serrilhado.
SIZE = 4096
scene = bpy.data.scenes["TDVR Bispo"]
col = bpy.data.collections["Bispo TDVR"]
KINDS = ["Corpo", "Cabeca", "Sino"]
AXIS = Vector((0.077, 0.062, 0.655))
HEIGHT = 0.30


def only(*objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


body = bpy.data.objects["Bispo"]
for o in col.objects:
    o.data.uv_layers[0].name = "Meshy"
    if o != body:
        o.vertex_groups.new(name="peca_" + o.name.split(".")[0].lower()).add(range(len(o.data.vertices)), 1, 'REPLACE')
only(body, *[o for o in col.objects if o != body])
bpy.ops.object.join()
me = body.data
me.uv_layers.new(name="Tinta")
me.uv_layers.active = me.uv_layers["Tinta"]
name_of = [m.name.split(".")[0] for m in me.materials]
face_id, body_id = name_of.index("Cabeca"), name_of.index("Corpo")
# O lado de dentro da mitra cairia em cima do de fora no mapa do rosto: vai com o corpo.
inner = []
for p in me.polygons:
    if p.material_index == face_id:
        out = Vector((p.center.x - AXIS.x, p.center.y - AXIS.y, 0)).normalized()
        if p.normal.dot(out) < 0.12:
            inner.append(p.index)
            p.material_index = body_id


# Quanto cada face aparece, vista de fora: o que fica escondido dentro do manto ganha pouco espaço no mapa.
tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
eyes = [Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        for e in (math.radians(8), math.radians(42)) for a in (math.radians(22.5 * i) for i in range(16))]
seen = []
for p in me.polygons:
    hits = sum(1 for e in eyes if p.normal.dot(e) > 0.15 and tree.ray_cast(p.center + e * 0.002, e)[0] is None)
    weight = 0.18 + 0.72 * min(1.0, hits / 5)
    # O peito e o cinto, de frente, são o que mais se olha de perto.
    if hits and p.normal.y < -0.25 and abs(p.center.x - AXIS.x) < 0.18 and p.center.z > -0.02:
        weight *= 2.2
    seen.append(weight)


def scale_islands(ids):
    """Muda o tamanho de cada ilha conforme o quanto ela aparece."""
    uv = me.uv_layers["Tinta"].data
    up = {}

    def root(k):
        while up[k] != k:
            up[k] = up[up[k]]
            k = up[k]
        return k

    faces = [p for p in me.polygons if p.material_index in ids]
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


def unwrap(kinds, x0, y0, x1, y1, smart):
    """Abre (ou só rearruma) as ilhas dessas peças e encaixa no retângulo."""
    only(body)
    ids = {i for i, n in enumerate(name_of) if n in kinds}
    # Só as peças da vez ficam visíveis: o encaixe mexe em tudo o que aparece, selecionado ou não.
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.reveal()
    bpy.ops.mesh.select_all(action='DESELECT')
    bpy.ops.object.mode_set(mode='OBJECT')
    for p in me.polygons:
        p.select = p.material_index in ids
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.hide(unselected=True)
    if smart:
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.001)
    bpy.ops.uv.select_all(action='SELECT')
    # Encolhe as ilhas para a proporção do retângulo, para não esticar a textura.
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode='OBJECT')
    scale_islands(ids)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, margin=0.0012, shape_method='CONCAVE')
    bpy.ops.mesh.reveal()
    bpy.ops.object.mode_set(mode='OBJECT')
    uv = me.uv_layers["Tinta"].data
    for p in me.polygons:
        if p.material_index in ids:
            for l in p.loop_indices:
                u, v = uv[l].uv
                uv[l].uv = (x0 + u * (x1 - x0), y0 + v * (y1 - y0))


old, new = me.uv_layers["Meshy"].data, me.uv_layers["Tinta"].data
for i in range(len(new)):
    new[i].uv = old[i].uv
unwrap(["Corpo"], 0.0, 0.32, 1.0, 1.0, True)
unwrap(["Sino"], 0.655, 0.004, 0.996, 0.312, True)
# Cabeça e mitra: abertas como um cilindro, com a frente mais larga do que a nuca.
new = me.uv_layers["Tinta"].data
for p in me.polygons:
    if p.material_index != face_id:
        continue
    c = p.center - AXIS
    mid = math.atan2(c.x, -c.y)
    for l in p.loop_indices:
        d = me.vertices[me.loops[l].vertex_index].co - AXIS
        az = math.atan2(d.x, -d.y)
        if az - mid > math.pi:
            az -= 2 * math.pi
        elif mid - az > math.pi:
            az += 2 * math.pi
        a = az / math.radians(100)
        a = a if abs(a) <= 1 else math.copysign(1 + (abs(a) - 1) * 0.35, a)
        new[l].uv = (0.325 + a * 0.240, 0.010 + max(0.0, min(1.0, d.z / HEIGHT)) * 0.298)

# --- Assar -----------------------------------------------------------------
scene.render.engine = 'CYCLES'
for c in scene.collection.children:
    c.hide_render = c.name != col.name
scene.render.bake.margin = 8
scene.render.bake.use_clear = True
only(body)


detail = bpy.data.objects["Bispo detalhe"]
bpy.data.collections["Meshy Bispo"].hide_render = False
for o in bpy.data.collections["Meshy Bispo"].objects:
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


def kind_wire(t, em, i):
    em.inputs[0].default_value = ((KINDS.index(name_of[i]) + 1) / 10, 0, 0, 1)


color = grab('EMIT', color_wire, samples=8, from_detail=True)
place = grab('EMIT', place_wire)
kind = np.rint(grab('EMIT', kind_wire)[..., 0] * 10).astype(np.int8)
normal = grab('NORMAL', samples=4, from_detail=True) * 2 - 1
ao = grab('AO', samples=48)[:, :, 0]
np.savez("C:/MyProjects/TDVR/build/bispo/assado.npz", color=color, place=place, normal=normal, ao=ao, kind=kind)
for o in bpy.data.collections["Meshy Bispo"].objects:
    o.hide_render = False
result = {"dentro": len(inner), "tris": len(me.polygons), "pecas": {k: int((kind == i + 1).sum()) for i, k in enumerate(KINDS)}, "ao": float(ao.mean())}
