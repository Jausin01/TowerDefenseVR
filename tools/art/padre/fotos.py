# Fotografa um objeto ou coleção: fotos(prefixo, {nome: (giro, altura, centro, escala, largura, altura_px)})
import bpy, math
from mathutils import Vector

def fotos(prefix, shots, visible):
    sc = bpy.context.scene
    cam = sc.camera
    for c in sc.collection.children:
        c.hide_render = c.name not in visible
    for name, (yaw, pitch, center, scale, rx, ry) in shots.items():
        cam.data.ortho_scale = scale
        sc.render.resolution_x, sc.render.resolution_y = rx, ry
        yaw, pitch = math.radians(yaw), math.radians(pitch)
        d = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
        cam.location = Vector(center) + d * 6
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = prefix + name + ".png"
        bpy.ops.render.render(write_still=True)


def lado_a_lado(prefix):
    """O original do Meshy à esquerda e o do jogo à direita, na mesma luz."""
    a, b = bpy.data.objects["Meshy_Padre"], bpy.data.objects["Padre"]
    stake = bpy.data.objects["Meshy_Estaca"]
    stake.hide_render = True
    for name, yaw in (("frente", -28), ("costas", 150)):
        r = math.radians(yaw)
        v = Vector((math.cos(r), math.sin(r), 0)) * 0.55
        a.location -= v
        b.location += v
        fotos(prefix, {name: (yaw, 7, (0, 0, 0.02), 2.2, 1200, 1200)}, ["Padre TDVR", "Meshy (original)"])
        a.location += v
        b.location -= v
    stake.hide_render = False
