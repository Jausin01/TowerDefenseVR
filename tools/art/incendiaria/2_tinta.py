# Incendiária, etapa 2: junta as peças, abre um mapa novo e assa cor, posição, normal, oclusão e a peça de cada ponto.
import bpy, math
import numpy as np
from mathutils import Vector

SIZE = 2048
scene = bpy.data.scenes["TDVR Incendiaria"]
col = bpy.data.collections["Incendiaria TDVR"]
YAW = math.radians(42)
F, R = Vector((math.sin(YAW), -math.cos(YAW), 0)), Vector((math.cos(YAW), math.sin(YAW), 0))
CHIN, H = 0.735, 0.245
AXIS = Vector((-0.095, 0.062, CHIN))
# Peça -> vértices para os ossos.
GROUPS = {"Arma": "arma", "Tanque": "tanque", "Mangueira": "mangueira"}


def only(*objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


body = bpy.data.objects["Incendiaria"]
body.data.uv_layers[0].name = "Meshy"
for o in list(col.objects):
    if o == body:
        continue
    if not o.data.uv_layers:
        o.data.uv_layers.new(name="Meshy")
    o.data.uv_layers[0].name = "Meshy"
    kind = o.name.split(".")[0]
    o.vertex_groups.new(name="peca_" + (GROUPS.get(kind) or "cabeca")).add(range(len(o.data.vertices)), 1, 'REPLACE')
only(body, *[o for o in col.objects if o != body])
bpy.ops.object.join()
me = body.data
me.uv_layers.new(name="Tinta")
me.uv_layers.active = me.uv_layers["Tinta"]
name_of = [m.name.split(".")[0] for m in me.materials]
KINDS = ["Corpo", "Cabeca", "Cabelo", "Faixa", "Arma", "Mangueira"]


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
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
    bpy.ops.uv.select_all(action='SELECT')
    # Encolhe as ilhas para a proporção do retângulo, para não esticar a textura.
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin=0.003)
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
unwrap(["Corpo"], 0.0, 0.32, 1.0, 1.0, False)
unwrap(["Arma"], 0.555, 0.004, 0.996, 0.312, True)
unwrap(["Cabelo", "Faixa", "Mangueira"], 0.375, 0.004, 0.548, 0.312, True)
# Rosto: aberto como um cilindro, em pé, para desenhar em cima.
new = me.uv_layers["Tinta"].data
face_id = name_of.index("Cabeca")
for p in me.polygons:
    if p.material_index != face_id:
        continue
    c = p.center - AXIS
    mid = math.atan2(c.dot(R), c.dot(F))
    for l in p.loop_indices:
        d = me.vertices[me.loops[l].vertex_index].co - AXIS
        az = math.atan2(d.dot(R), d.dot(F))
        if az - mid > math.pi:
            az -= 2 * math.pi
        elif mid - az > math.pi:
            az += 2 * math.pi
        # Os 95 graus da frente ocupam quase tudo; a nuca fica espremida nas beiras.
        a = az / math.radians(95)
        a = a if abs(a) <= 1 else math.copysign(1 + (abs(a) - 1) * 0.12, a)
        v = (d.z / H + 0.14) / 1.06
        v = v if v >= 0 else v * 0.15
        new[l].uv = (0.188 + a * 0.158, 0.014 + min(v, 1.0) * 0.292)

# --- Assar -----------------------------------------------------------------
scene.render.engine = 'CYCLES'
for c in scene.collection.children:
    c.hide_render = c.name != col.name
scene.render.bake.margin = 6
scene.render.bake.use_clear = True
only(body)


def grab(kind, wire=None, samples=1):
    img = bpy.data.images.new("assa_tmp", SIZE, SIZE, float_buffer=True)
    img.colorspace_settings.name = 'Non-Color'
    undo = []
    for i, mat in enumerate(me.materials):
        t = mat.node_tree
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = img
        extra = [n]
        for x in list(t.nodes):
            if x.type == 'NORMAL_MAP':
                x.uv_map = "Meshy"
            elif x.type == 'TEX_IMAGE' and x is not n and not x.inputs['Vector'].is_linked:
                u = t.nodes.new('ShaderNodeUVMap')
                u.uv_map = "Meshy"
                t.links.new(u.outputs[0], x.inputs['Vector'])
        out = [x for x in t.nodes if x.type == 'OUTPUT_MATERIAL'][0]
        before = out.inputs[0].links[0].from_socket
        if wire:
            em = t.nodes.new('ShaderNodeEmission')
            wire(t, em, i)
            t.links.new(em.outputs[0], out.inputs[0])
            extra.append(em)
        t.nodes.active = n
        undo.append((t, extra, out, before))
    scene.cycles.samples = samples
    if kind == 'NORMAL':
        bpy.ops.object.bake(type='NORMAL', normal_space='OBJECT')
    else:
        bpy.ops.object.bake(type=kind)
    a = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    for t, extra, out, before in undo:
        t.links.new(before, out.inputs[0])
        for x in extra:
            t.nodes.remove(x)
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


color = grab('EMIT', color_wire)
place = grab('EMIT', place_wire)
kind = np.rint(grab('EMIT', kind_wire)[..., 0] * 10).astype(np.int8)
normal = grab('NORMAL') * 2 - 1
ao = grab('AO', samples=48)[:, :, 0]
np.savez("C:/MyProjects/TDVR/build/pyro/assado.npz", color=color, place=place, normal=normal, ao=ao, kind=kind)
result = {"tris": len(me.polygons), "pecas": {k: int((kind == i + 1).sum()) for i, k in enumerate(KINDS)}, "ao": float(ao.mean())}
