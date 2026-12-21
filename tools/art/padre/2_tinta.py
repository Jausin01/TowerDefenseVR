# Padre, etapa 2: uma textura só, pintada como tinta: planos chapados, sombra dura e preto nas dobras.
import bpy, math, os
import numpy as np

SIZE = 2048
scene = bpy.context.scene
body = bpy.data.objects["Padre"]
hair = bpy.data.objects.get("Cabelo")
view = bpy.context.view_layer


def only(o):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    view.objects.active = o


# --- Uma malha, um mapa -------------------------------------------------
if hair:
    hair.data.uv_layers.new(name=body.data.uv_layers[0].name)
    stake = bpy.data.objects["Estaca"]
    stake.data.uv_layers[0].name = body.data.uv_layers[0].name
    stake.vertex_groups.new(name="Estaca").add(range(len(stake.data.vertices)), 1, 'REPLACE')
    only(body)
    hair.select_set(True)
    stake.select_set(True)
    bpy.ops.object.join()
me = body.data
old_uv = me.uv_layers[0]
old_uv.name = "Meshy"
new_uv = me.uv_layers.get("Tinta") or me.uv_layers.new(name="Tinta")
me.uv_layers.active = new_uv
only(body)


# O corpo fica no mapa do Meshy, achatado para abrir uma faixa: rosto à esquerda, cabelo e estaca à direita.
STRIP = 0.25
HAIR = [i for i, m in enumerate(me.materials) if m.name.startswith("Cabelo")][0]
STAKE = [i for i, m in enumerate(me.materials) if m.name.startswith("Estaca")][0]
C = (0.013, -0.045)


def face_region(p):
    c, n = p.center, p.normal
    out = (c.x - C[0]) * n.x + (c.y - C[1]) * n.y
    r = math.hypot(c.x - C[0], c.y - C[1])
    return p.material_index != HAIR and c.z > 0.785 and c.y < -0.02 and r < 0.14 and out > 0


for p in me.polygons:
    p.select = p.material_index == HAIR
bpy.context.tool_settings.mesh_select_mode = (False, False, True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.004)
bpy.ops.object.mode_set(mode='OBJECT')
old, uv = me.uv_layers["Meshy"].data, me.uv_layers["Tinta"].data
for p in me.polygons:
    face = face_region(p)
    for l in p.loop_indices:
        if p.material_index == HAIR:
            u, v = uv[l].uv
            uv[l].uv = (0.36 + u * 0.40, 0.004 + v * (STRIP - 0.012))
        elif p.material_index == STAKE:
            u, v = old[l].uv
            uv[l].uv = (0.77 + u * 0.225, 0.004 + v * (STRIP - 0.012))
        elif face:
            co = me.vertices[me.loops[l].vertex_index].co
            u = math.atan2(co.x - C[0], -(co.y - C[1])) / math.radians(200) + 0.5
            v = (co.z - 0.77) / 0.30
            uv[l].uv = (0.005 + min(max(u, 0), 1) * 0.345, 0.004 + min(max(v, 0), 1) * (STRIP - 0.012))
        else:
            u, v = old[l].uv
            uv[l].uv = (u % 1.0, STRIP + (v % 1.0) * (1 - STRIP))

# --- Assar cor, normal, posição e oclusão -------------------------------
scene.render.engine = 'CYCLES'
# O original ocupa o mesmo lugar e faria sombra neste.
for c in scene.collection.children:
    c.hide_render = c.name != "Padre TDVR"
scene.cycles.samples = 1
scene.render.bake.margin = 8
scene.render.bake.use_clear = True


def grab(name, kind, wire=None, samples=1):
    img = bpy.data.images.get("assa_" + name)
    if img:
        bpy.data.images.remove(img)
    img = bpy.data.images.new("assa_" + name, SIZE, SIZE, float_buffer=True)
    img.colorspace_settings.name = 'Non-Color'
    undo = []
    for mat in me.materials:
        t = mat.node_tree
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = img
        t.nodes.active = n
        undo.append((t, n))
        # Garante que a cor antiga seja lida no mapa antigo.
        for x in t.nodes:
            if x.type in ('TEX_IMAGE', 'NORMAL_MAP') and x is not n:
                if x.type == 'NORMAL_MAP':
                    x.uv_map = "Meshy"
                elif not x.inputs['Vector'].is_linked or x.inputs['Vector'].links[0].from_node.type != 'UVMAP':
                    u = t.nodes.new('ShaderNodeUVMap')
                    u.uv_map = "Meshy"
                    t.links.new(u.outputs[0], x.inputs['Vector'])
        if wire:
            out = [x for x in t.nodes if x.type == 'OUTPUT_MATERIAL'][0]
            before = out.inputs[0].links[0].from_socket
            em = t.nodes.new('ShaderNodeEmission')
            wire(t, em)
            t.links.new(em.outputs[0], out.inputs[0])
            undo.append((t, em, out, before))
    scene.cycles.samples = samples
    if kind == 'NORMAL':
        bpy.ops.object.bake(type='NORMAL', normal_space='OBJECT')
    else:
        bpy.ops.object.bake(type=kind)
    a = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    for u in undo:
        if len(u) == 4:
            u[0].links.new(u[3], u[2].inputs[0])
        u[0].nodes.remove(u[1])
    return a.reshape(SIZE, SIZE, 4)[:, :, :3].copy()


def color_wire(t, em):
    bsdf = [x for x in t.nodes if x.type == 'BSDF_PRINCIPLED'][0]
    s = bsdf.inputs['Base Color']
    if s.is_linked:
        t.links.new(s.links[0].from_socket, em.inputs[0])
    else:
        em.inputs[0].default_value = s.default_value


def place_wire(t, em):
    g = t.nodes.new('ShaderNodeNewGeometry')
    t.links.new(g.outputs['Position'], em.inputs[0])


color = grab("cor", 'EMIT', color_wire)
place = grab("lugar", 'EMIT', place_wire)
normal = grab("normal", 'NORMAL') * 2 - 1
ao = grab("oclusao", 'AO', samples=48)[:, :, 0]
np.savez("C:/MyProjects/TDVR/build/padre/assado.npz", color=color, place=place, normal=normal, ao=ao)
result = {"uv": len(me.uv_layers), "tris": len(me.polygons), "ao": [float(ao.min()), float(ao.mean())], "cor": float(color.mean())}
