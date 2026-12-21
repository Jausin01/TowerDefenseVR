# Uma tira de quadros por animação, de frente e de lado, para conferir os movimentos.
import bpy, numpy as np
exec(open("C:/MyProjects/TDVR/tools/art/padre/fotos.py", encoding="utf-8").read())


def tira(prefix, name, frames, yaws=(-25, 65), pitch=20, size=300):
    rig = bpy.data.objects["Padre ossos"]
    rig.animation_data.action = bpy.data.actions[name]
    rows = []
    for yaw in yaws:
        row = []
        for f in frames:
            bpy.context.scene.frame_set(f)
            fotos(prefix + "tmp_", {"q": (yaw, pitch, (0, 0, 0), 2.6, size, size)}, ["Padre TDVR"])
            im = bpy.data.images.load(prefix + "tmp_q.png", check_existing=False)
            row.append(np.array(im.pixels[:]).reshape(size, size, 4))
            bpy.data.images.remove(im)
        rows.insert(0, np.concatenate(row, axis=1))
    sheet = np.concatenate(rows, axis=0)
    h, w = sheet.shape[:2]
    out = bpy.data.images.new("tira", w, h)
    out.pixels.foreach_set(sheet.astype(np.float32).ravel())
    out.filepath_raw = prefix + name + ".png"
    out.file_format = 'PNG'
    out.save()
    bpy.data.images.remove(out)
    rig.animation_data.action = bpy.data.actions["parado"]
    bpy.context.scene.frame_set(0)
