# Incendiária, etapa 6: arquivo do jogo, com os pés no zero e virada para a frente, e uma cópia da cena do Blender.
import bpy, math, os

GAME = "C:/MyProjects/TDVR/assets/models/pyro.glb"
body = bpy.data.objects["Incendiaria"]
rig = bpy.data.objects["Incendiaria ossos"]
kept, outline = body.data, body.modifiers["Contorno"]
body.data = kept.copy()
body.data.validate()
body.data.uv_layers.remove(body.data.uv_layers["Meshy"])
outline.show_render = outline.show_viewport = False
small = bpy.data.images["incendiaria_tinta"].copy()
small.name = "pyro"
small.pack()
mat = bpy.data.materials.new("Pyro")
mat.use_nodes = True
t = mat.node_tree
tex = t.nodes.new('ShaderNodeTexImage')
tex.image = small
t.links.new(tex.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"])
t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
body.data.materials.clear()
body.data.materials.append(mat)
bpy.context.scene.frame_set(0)
# Uma trilha por animação: assim as do Padre, no mesmo arquivo do Blender, não entram junto.
rig.animation_data.action = None
for name in ("parado", "pronto", "arremesso", "panico"):
    act = bpy.data.actions["inc_" + name]
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, act).name = name
rig.rotation_euler.z = -math.radians(68.7)
low = min(v.co.z for v in kept.vertices)
rig.location.z = -low
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=GAME, use_selection=True, use_active_scene=True, export_apply=False, export_animations=True,
    export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_optimize_animation_size=True)
rig.rotation_euler.z = 0
rig.location.z = 0
for track in list(rig.animation_data.nla_tracks):
    rig.animation_data.nla_tracks.remove(track)
rig.animation_data.action = bpy.data.actions["inc_parado"]
used, body.data = body.data, kept
bpy.data.meshes.remove(used)
outline.show_render = outline.show_viewport = True
bpy.data.materials.remove(mat)
bpy.data.images.remove(small)
# Boca da arma no meio do disparo, na escala do jogo (HeroModel.SCALE): vai em `muzzle`, no pyro.tres.
rig.animation_data.action = bpy.data.actions["inc_arremesso"]
bpy.context.scene.frame_set(4)
moved = body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.vertices
aim = (math.sin(math.radians(68.7)), -math.cos(math.radians(68.7)))
tip = sorted((v.co for v in moved), key=lambda p: p.x * aim[0] + p.y * aim[1])[-20:]
muzzle = [round(1.6 * sum(p.x * aim[0] + p.y * aim[1] for p in tip) / 20, 2), round(1.6 * (sum(p.z for p in tip) / 20 - low), 2)]
rig.animation_data.action = bpy.data.actions["inc_parado"]
bpy.context.scene.frame_set(0)
import json, struct
with open(GAME, "rb") as f:
    head = struct.unpack("<5I", f.read(20))
    info = json.loads(f.read(head[3]))
# Fora do Git, como a do Padre.
bpy.ops.wm.save_as_mainfile(filepath="C:/MyProjects/TDVR/build/pyro/pyro.blend", copy=True, compress=True)
result = {"tris": len(kept.polygons), "mb": round(os.path.getsize(GAME) / 1e6, 2), "animacoes": [a["name"] for a in info["animations"]], "chao": low, "boca": muzzle, "malhas": [n["name"] for n in info["nodes"] if "mesh" in n]}
