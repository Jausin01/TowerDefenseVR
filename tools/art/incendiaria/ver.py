# Folha de fotos para conferir: folha(nome, [(giro, altura, centro, escala)...], colecoes)
import bpy, numpy as np
exec(open("C:/MyProjects/TDVR/tools/art/padre/fotos.py", encoding="utf-8").read())
P = "C:/MyProjects/TDVR/build/pyro/"


def folha(name, shots, vis=("Incendiaria TDVR",), size=700, cols=2):
    ims = []
    for yaw, pitch, c, s in shots:
        fotos(P + "tmp_", {"q": (yaw, pitch, c, s, size, size)}, vis)
        im = bpy.data.images.load(P + "tmp_q.png", check_existing=False)
        ims.append(np.array(im.pixels[:]).reshape(size, size, 4))
        bpy.data.images.remove(im)
    while len(ims) % cols:
        ims.append(np.ones_like(ims[0]))
    sheet = np.concatenate([np.concatenate(ims[i:i + cols], 1) for i in range(0, len(ims), cols)][::-1], 0)
    im = bpy.data.images.new("folha", sheet.shape[1], sheet.shape[0])
    im.pixels.foreach_set(sheet.astype(np.float32).ravel())
    im.filepath_raw = P + name + ".png"
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)


def tira(name, action, frames, yaws=(43, 133), pitch=20, size=420):
    """Quadros de uma animação, vistos de dois lados. 68,7 graus é a frente dela no jogo."""
    rig = bpy.data.objects["Incendiaria ossos"]
    rig.animation_data.action = bpy.data.actions[action]
    ims = []
    for yaw in yaws:
        for f in frames:
            bpy.context.scene.frame_set(f)
            fotos(P + "tmp_", {"q": (yaw, pitch, (0, 0, 0), 2.2, size, size)}, ["Incendiaria TDVR"])
            im = bpy.data.images.load(P + "tmp_q.png", check_existing=False)
            ims.append(np.array(im.pixels[:]).reshape(size, size, 4))
            bpy.data.images.remove(im)
    k = len(frames)
    sheet = np.concatenate([np.concatenate(ims[i:i + k], 1) for i in range(0, len(ims), k)][::-1], 0)
    im = bpy.data.images.new("folha", sheet.shape[1], sheet.shape[0])
    im.pixels.foreach_set(sheet.astype(np.float32).ravel())
    im.filepath_raw = P + name + ".png"
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)
    rig.animation_data.action = bpy.data.actions["inc_parado"]
    bpy.context.scene.frame_set(0)
