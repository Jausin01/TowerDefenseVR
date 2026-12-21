# Lobisomem, etapa 1: vira a forma para a frente (-Y) e reduz, poupando a cabeça.
# Precisa dos originais do Meshy na coleção CRUA. As etapas 1, 2, 3 e 6 também servem a outras criaturas: CRIATURA diz a pasta.
import bpy, bmesh, math
from mathutils import Matrix, Vector

exec(open("C:/MyProjects/TDVR/tools/art/" + globals().get("CRIATURA", "lobisomem") + "/formas.py", encoding="utf-8").read())
F = TUDO[FORMA]
scene = bpy.data.scenes[CENA]
bpy.context.window.scene = scene
raw = bpy.data.collections[CRUA]
col = bpy.data.collections.get(FORMA + " TDVR")
if col:
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
else:
    col = bpy.data.collections.new(FORMA + " TDVR")
    scene.collection.children.link(col)


def pick(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def is_head(p):
    return p.z > F["cabeca"] and abs(p.x) < F.get("cabeca_x", 9)


def reduce(o, tris):
    pick(o)
    m = o.modifiers.new("Reduz", 'DECIMATE')
    m.ratio = min(1, tris / len(o.data.polygons))
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)


light = bpy.data.objects.get(F["meshy"] + "_leve")
if not light:
    # Os originais têm 3 milhões de triângulos e isto demora: fica guardado.
    light = bpy.data.objects[F["meshy"]].copy()
    light.data = light.data.copy()
    light.name = F["meshy"] + "_leve"
    raw.objects.link(light)
    pick(light)
    m = light.modifiers.new("Solda", 'WELD')
    m.merge_threshold = 1e-6
    bpy.ops.object.modifier_apply(modifier=m.name)
    if "lascas" in F:
        # Pedaços soltos no ar que o Meshy deixou.
        bm = bmesh.new()
        bm.from_mesh(light.data)
        seen, loose = set(), []
        for f in bm.faces:
            if f in seen:
                continue
            island, stack = [], [f]
            seen.add(f)
            while stack:
                g = stack.pop()
                island.append(g)
                for e in g.edges:
                    for h in e.link_faces:
                        if h not in seen:
                            seen.add(h)
                            stack.append(h)
            if len(island) < F["lascas"]:
                loose += island
        bmesh.ops.delete(bm, geom=loose, context='FACES')
        bm.to_mesh(light.data)
        bm.free()
    reduce(light, 90000)
old = bpy.data.objects.get(FORMA + " detalhe")
if old:
    bpy.data.objects.remove(old, do_unlink=True)
turned = Matrix.Rotation(-math.radians(F["giro"]), 4, 'Z')
detail = light.copy()
detail.data = light.data.copy()
detail.name = FORMA + " detalhe"
raw.objects.link(detail)
detail.data.transform(turned)
if "corta" in F:
    # Partes a mais que o Meshy inventou: some tudo o que está a menos de `raio` de cada segmento.
    bm = bmesh.new()
    bm.from_mesh(detail.data)

    def inside(p):
        for a, b, raio in F["corta"]:
            a, b = Vector(a), Vector(b)
            t = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
            if (p - a.lerp(b, t)).length < raio:
                return True
        return False

    bmesh.ops.delete(bm, geom=[f for f in bm.faces if inside(f.calc_center_median())], context='FACES')
    bm.to_mesh(detail.data)
    bm.free()
detail.data.uv_layers[0].name = "Meshy"
detail.data.materials[0] = detail.data.materials[0].copy()
detail.data.materials[0].name = "Detalhe " + FORMA
body = detail.copy()
body.data = detail.data.copy()
body.name = FORMA
body.data.materials[0] = body.data.materials[0].copy()
col.objects.link(body)
body.hide_render = detail.hide_render = False
# Cabeça e corpo têm cotas separadas: juntos, os fios de cabelo levariam quase tudo.
head = body.copy()
head.data = body.data.copy()
col.objects.link(head)
for o, keep_top in ((body, False), (head, True)):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if is_head(f.calc_center_median()) != keep_top], context='FACES')
    bm.to_mesh(o.data)
    bm.free()
reduce(body, F["tris"] - F["tris_cabeca"])
reduce(head, F["tris_cabeca"])
pick(body)
head.select_set(True)
bpy.ops.object.join()
for p in body.data.polygons:
    p.use_smooth = True
result = {"tris": len(body.data.polygons), "cabeca": sum(1 for p in body.data.polygons if is_head(p.center))}
