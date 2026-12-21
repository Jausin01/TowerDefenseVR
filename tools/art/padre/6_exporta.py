# Padre, etapa 6: arquivo do jogo (pés no zero, um mapa, textura de 1024, ossos e animações) e uma cópia da cena do Blender.
import bpy, os

GAME = "C:/MyProjects/TDVR/assets/models/priest.glb"
os.makedirs(os.path.dirname(GAME), exist_ok=True)
body = bpy.data.objects["Padre"]
rig = bpy.data.objects["Padre ossos"]
kept, outline = body.data, body.modifiers["Contorno"]
body.data = kept.copy()
body.data.uv_layers.remove(body.data.uv_layers["Meshy"])
# O contorno é feito pelo jogo, na placa de vídeo.
outline.show_render = outline.show_viewport = False
small = bpy.data.images["padre_tinta"].copy()
small.name = "priest"
small.scale(1024, 1024)
small.pack()
mat = bpy.data.materials.new("Priest")
mat.use_nodes = True
t = mat.node_tree
tex = t.nodes.new('ShaderNodeTexImage')
tex.image = small
t.links.new(tex.outputs[0], t.nodes["Principled BSDF"].inputs["Base Color"])
t.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
body.data.materials.clear()
body.data.materials.append(mat)
bpy.context.scene.frame_set(0)
rig.location.z = 1.0
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=GAME, use_selection=True, export_apply=False, export_animations=True,
    export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True)
rig.location.z = 0.0
used, body.data = body.data, kept
bpy.data.meshes.remove(used)
outline.show_render = outline.show_viewport = True
bpy.data.materials.remove(mat)
bpy.data.images.remove(small)
# Fora do Git: passa de 50 MB por levar as texturas originais do Meshy.
bpy.ops.wm.save_as_mainfile(filepath="C:/MyProjects/TDVR/build/padre/padre.blend", copy=True, compress=True)
result = {"tris": len(kept.polygons), "mb": os.path.getsize(GAME) / 1e6}
