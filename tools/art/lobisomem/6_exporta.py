# Lobisomem, etapa 6: arquivo do jogo, com os pés no zero, e uma cópia da cena do Blender (fora do Git).
import bpy, json, os, struct

exec(open("C:/MyProjects/TDVR/tools/art/" + globals().get("CRIATURA", "lobisomem") + "/formas.py", encoding="utf-8").read())
F = TUDO[FORMA]
GAME = "C:/MyProjects/TDVR/assets/models/" + F["jogo"] + ".glb"
bpy.context.window.scene = bpy.data.scenes[CENA]
body = bpy.data.objects[FORMA]
rig = bpy.data.objects[FORMA + " ossos"]
kept, outline = body.data, body.modifiers["Contorno"]
body.data = kept.copy()
body.data.validate()
for layer in [l for l in body.data.uv_layers if l.name != "Tinta"]:
    body.data.uv_layers.remove(layer)
outline.show_render = outline.show_viewport = False
paint = bpy.data.images[F["tinta"]].copy()
paint.name = "tinta"
if tuple(paint.size) != (2048, 2048):
    paint.scale(2048, 2048)
paint.pack()
mat = bpy.data.materials.new(F["jogo"])
mat.use_nodes = True
t = mat.node_tree
tex = t.nodes.new('ShaderNodeTexImage')
tex.image = paint
t.links.new(tex.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"])
t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
body.data.materials.clear()
body.data.materials.append(mat)
bpy.context.scene.frame_set(0)
rig.animation_data.action = None
for act in [a for a in bpy.data.actions if a.name.startswith(F["prefixo"])]:
    name = act.name[len(F["prefixo"]):]
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, act).name = name
low = min(v.co.z for v in kept.vertices)
rig.location.z = -low
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=GAME, use_selection=True, use_active_scene=True, export_apply=False, export_animations=True,
    export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_optimize_animation_size=True)
rig.location.z = 0
for track in list(rig.animation_data.nla_tracks):
    rig.animation_data.nla_tracks.remove(track)
rig.animation_data.action = bpy.data.actions[F["prefixo"] + "anda"]
used, body.data = body.data, kept
bpy.data.meshes.remove(used)
outline.show_render = outline.show_viewport = True
bpy.data.materials.remove(mat)
bpy.data.images.remove(paint)
with open(GAME, "rb") as f:
    head = struct.unpack("<5I", f.read(20))
    info = json.loads(f.read(head[3]))
bpy.ops.wm.save_as_mainfile(filepath=OBRA + ARTE.split("/")[-2] + ".blend", copy=True, compress=True)
result = {"tris": len(kept.polygons), "mb": round(os.path.getsize(GAME) / 1e6, 2), "animacoes": [a["name"] for a in info["animations"]],
          "imagens": [i["name"] for i in info["images"]], "malhas": [n["name"] for n in info["nodes"] if "mesh" in n]}
