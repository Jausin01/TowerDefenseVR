# Incendiária, etapa 1: corpo do Meshy sem a cabeça, a arma e o tanque fundidos; tudo isso entra novo.
# Precisa de "Meshy_Pyro" (corpo) e "Meshy_Lanca" (arma e tanque) na cena "TDVR Incendiaria".
import bpy, bmesh, math, random
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

BODY_TRIS, GUN_TRIS, TANK_TRIS = 5200, 2300, 900
# Eixos da cabeça: ela olha 42 graus para a esquerda do corpo.
YAW = math.radians(42)
F = Vector((math.sin(YAW), -math.cos(YAW), 0))
R = Vector((math.cos(YAW), math.sin(YAW), 0))
CHIN = 0.735
H = 0.245
AXIS = Vector((-0.095, 0.062, CHIN))
TANK = Vector((-0.355, 0.185, 0))
GUN_A, GUN_B = Vector((0.0, -0.085, 0.279)), Vector((0.5, -0.28, 0.055))
GUN_DIR = (GUN_B - GUN_A).normalized()

scene = bpy.data.scenes["TDVR Incendiaria"]
col = bpy.data.collections.get("Incendiaria TDVR")
if col:
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
else:
    col = bpy.data.collections.new("Incendiaria TDVR")
    scene.collection.children.link(col)
random.seed(11)


def material(name, color):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = 0.9
    return m


def add(name, verts, faces, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return o


def pick(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def reduce(o, tris):
    pick(o)
    m = o.modifiers.new("Reduz", 'DECIMATE')
    m.ratio = min(1, tris / sum(len(p.vertices) - 2 for p in o.data.polygons))
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)


# --- Corpo -------------------------------------------------------------
src = bpy.data.objects["Meshy_Pyro"]
body = src.copy()
body.data = src.data.copy()
body.name = "Incendiaria"
body.data.materials[0] = body.data.materials[0].copy()
body.data.materials[0].name = "Corpo"
col.objects.link(body)
pick(body)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def unwanted(p):
    # Cabeça, com o cabelo e o coque; o pescoço fica.
    d = p - AXIS
    if p.z > 0.725 and p.x > -0.31 and (p.z > 0.775 or Vector((d.x + F.x * 0.030, d.y + F.y * 0.030)).length < 0.072):
        return True
    # Tanque e mangueira.
    if p.z > 0.13 and math.hypot(p.x - TANK.x, p.y - TANK.y) < 0.105:
        return True
    if p.x < -0.385 and p.z > 0.12:
        return True
    if p.x < -0.17 and p.y < 0.06 and 0.13 < p.z < 0.27 and abs(p.z - 0.2 - 0.25 * (p.x + 0.3)) < 0.06 and p.y > -0.12 and p.x < -0.27:
        return True
    # Arma: tudo depois da luva esquerda, o cilindro de baixo e o miolo entre as mãos.
    if p.x > 0.30 and p.y < -0.165:
        return True
    t = (p - GUN_A).dot(GUN_DIR)
    off = (p - GUN_A - GUN_DIR * t).length
    if 0.02 < t < 0.24 and off < 0.055:
        return True
    return -0.02 < p.x < 0.14 and p.y < -0.125 and p.z < 0.20


bm = bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if unwanted(v.co)], context='VERTS')
# Restos soltos dos cortes e migalhas do gerador.
todo = set(bm.verts)
while todo:
    stack = [todo.pop()]
    island = set(stack)
    while stack:
        for e in stack.pop().link_edges:
            for v in e.verts:
                if v not in island:
                    island.add(v)
                    todo.discard(v)
                    stack.append(v)
    if len(island) < 160:
        bmesh.ops.delete(bm, geom=list(island), context='VERTS')
bm.to_mesh(body.data)
bm.free()
reduce(body, BODY_TRIS)

# --- Cabeça: raio em volta do eixo, por altura, mais os volumes do rosto ----
# Alturas de 0 (queixo) a 1 (topo). Largura, frente e fundo na mesma unidade.
ZS = [-0.36, -0.20, -0.10, -0.03, 0.00, 0.05, 0.12, 0.22, 0.34, 0.46, 0.58, 0.70, 0.82, 0.91, 0.97, 1.00]
WIDE = [0.165, 0.155, 0.150, 0.142, 0.128, 0.150, 0.200, 0.258, 0.308, 0.333, 0.345, 0.340, 0.295, 0.215, 0.120, 0.004]
FRONT = [0.150, 0.135, 0.150, 0.27, 0.375, 0.420, 0.418, 0.415, 0.412, 0.408, 0.432, 0.420, 0.355, 0.250, 0.135, 0.004]
BACK = [0.200, 0.200, 0.20, 0.19, 0.17, 0.21, 0.27, 0.34, 0.40, 0.44, 0.455, 0.440, 0.375, 0.270, 0.150, 0.004]


def curve(ys, z):
    """Curva suave pelos pontos (Hermite monótona não é preciso aqui)."""
    i = max(0, min(len(ZS) - 2, int(np.searchsorted(ZS, z)) - 1))
    t = (z - ZS[i]) / (ZS[i + 1] - ZS[i])

    def slope(k):
        a, b = max(0, k - 1), min(len(ZS) - 1, k + 1)
        return (ys[b] - ys[a]) / (ZS[b] - ZS[a])
    d = ZS[i + 1] - ZS[i]
    h = (2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2)
    return h[0] * ys[i] + h[1] * d * slope(i) + h[2] * ys[i + 1] + h[3] * d * slope(i + 1)


def bump(x, z, cx, cz, sx, sz):
    return math.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)


def ramp(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def head_point(az, z):
    s, c = math.sin(az), math.cos(az)
    a, f = curve(WIDE, z), curve(FRONT, z) if c > 0 else curve(BACK, z)
    n = 2.25
    r = (abs(s / a) ** n + abs(c / f) ** n) ** (-1 / n)
    x, y = r * s, r * c
    # O pescoço nasce mais atrás do que o queixo.
    y -= 0.11 * ramp(0.0, -0.12, z)
    if c > 0:
        ax = abs(x)
        # Nariz: desce da testa, cresce até a ponta e volta de uma vez.
        ridge = ramp(0.54, 0.29, z) * ramp(0.225, 0.275, z)
        wide = 0.030 + 0.026 * ramp(0.42, 0.28, z)
        y += 0.080 * ridge * math.exp(-(ax / wide) ** 2.4)
        y += 0.022 * bump(ax, z, 0.050, 0.268, 0.022, 0.026)
        # Órbitas fundas, sobrancelha marcada, maçãs altas e bochecha seca.
        y -= 0.050 * bump(ax, z, 0.135, 0.475, 0.078, 0.052)
        y += 0.022 * bump(ax, z, 0.140, 0.470, 0.052, 0.030)
        y += 0.024 * bump(ax, z, 0.130, 0.565, 0.090, 0.030)
        y += 0.026 * bump(ax, z, 0.215, 0.375, 0.060, 0.045)
        y -= 0.030 * bump(ax, z, 0.190, 0.225, 0.060, 0.070)
        # Lábios, vinco debaixo deles e queixo.
        y += 0.022 * bump(ax, z, 0.0, 0.172, 0.085, 0.026)
        y += 0.022 * bump(ax, z, 0.0, 0.128, 0.065, 0.027)
        y -= 0.006 * bump(ax, z, 0.0, 0.150, 0.095, 0.010)
        y -= 0.010 * bump(ax, z, 0.0, 0.088, 0.080, 0.022)
        y += 0.024 * bump(ax, z, 0.0, 0.035, 0.070, 0.030)
    return x, y


def to_world(x, y, z):
    return AXIS + (R * x + F * y + Vector((0, 0, z))) * H


front = [math.radians(a) for a in (0, 4, 8, 12, 16, 20, 25, 30, 36, 43, 51, 60, 70, 82)]
back = [math.radians(a) for a in (100, 120, 140, 160, 180)]
azs = [-a for a in reversed(front[1:] + back[:-1])] + front + back
rows = [-0.36, -0.22, -0.12, -0.085, -0.05, -0.015, 0.015, 0.045, 0.075, 0.100, 0.125, 0.147, 0.170, 0.195, 0.220, 0.240, 0.262, 0.290, 0.325, 0.365,
        0.405, 0.435, 0.460, 0.485, 0.515, 0.550, 0.590, 0.650, 0.720, 0.790, 0.850, 0.905, 0.950, 0.985]
verts, faces = [], []
n = len(azs)
for z in rows:
    for az in azs:
        verts.append(to_world(*head_point(az, z), z))
verts.append(to_world(0, 0, 1.0))
for i in range(len(rows) - 1):
    for k in range(n):
        a, b = i * n + k, i * n + (k + 1) % n
        faces.append((a, b, b + n, a + n))
top = (len(rows) - 1) * n
for k in range(n):
    faces.append((top + k, top + (k + 1) % n, len(verts) - 1))
skin = material("Cabeca", (0.75, 0.52, 0.44))
head = add("Cabeca", verts, faces, skin)
# Orelhas: uma concha simples de cada lado.
for side in (-1, 1):
    ev, ef = [], []
    for ring, (size, out) in enumerate(((1.0, 0.0), (1.0, 0.040), (0.62, 0.030))):
        for k in range(8):
            a = 2 * math.pi * k / 8
            ex, ez = math.cos(a) * 0.050 * size, math.sin(a) * 0.092 * size * (1.0 if math.sin(a) > 0 else 0.85)
            ev.append(to_world(side * (0.318 + out + 0.02 * (ez > 0)), -0.055 + ex - 0.18 * ez, 0.40 + ez))
    ev.append(to_world(side * 0.330, -0.055, 0.40))
    for r in range(2):
        for k in range(8):
            q = (r * 8 + k, r * 8 + (k + 1) % 8, (r + 1) * 8 + (k + 1) % 8, (r + 1) * 8 + k)
            ef.append(q if side > 0 else q[::-1])
    for k in range(8):
        q = (16 + k, 16 + (k + 1) % 8, 24)
        ef.append(q if side > 0 else q[::-1])
    add("Orelha", ev, ef, skin)

# --- Cabelo ---------------------------------------------------------------
black = material("Cabelo", (0.03, 0.02, 0.03))
red = material("Faixa", (0.45, 0.05, 0.06))
CENTER = to_world(0, 0, 0.55)
pick(head)
skull = BVHTree.FromObject(head, bpy.context.evaluated_depsgraph_get())


def scalp(az, z, lift):
    """Ponto no crânio: az em graus (0 = testa, 90 = esquerda dela), z de 0 a 1; lift para fora."""
    az = math.radians(az)
    x, y = head_point(az, max(-0.05, min(0.985, z)))
    # Sem o nariz: o cabelo não deve seguir o rosto.
    p = Vector((x, y, z))
    out = Vector((math.sin(az), math.cos(az), 1.6 * max(0, z - 0.55))).normalized()
    p += out * lift
    return to_world(*p), (R * out.x + F * out.y + Vector((0, 0, out.z))).normalized()


hv, hf = [], []


def lock(points, width, thick):
    """Mecha por pontos (az, z, lift): seção em telhado, ponta fina."""
    base = len(hv)
    dense = []
    for i in range(len(points) - 1):
        for t in (0.0, 0.5):
            dense.append([points[i][k] + (points[i + 1][k] - points[i][k]) * t for k in range(3)])
    dense.append(points[-1])
    pts = [scalp(*p) for p in dense]
    m = len(pts)
    for i, (p, nrm) in enumerate(pts):
        a, b = pts[max(i - 1, 0)][0], pts[min(i + 1, m - 1)][0]
        side = (b - a).cross(nrm).normalized()
        t = i / (m - 1)
        w = width * H * (0.55 + 1.6 * t * (1 - t) * 1.3) * (1 - t ** 3)
        h = thick * H * (1 - 0.7 * t)
        if i == m - 1:
            hv.append(p)
        else:
            hv.extend([p - side * w, p + nrm * h, p + side * w])
    for i in range(m - 2):
        for k in range(2):
            q = base + i * 3 + k
            hf.append((q, q + 1, q + 4, q + 3))
    last = base + (m - 2) * 3
    hf.append((last, last + 1, last + 3))
    hf.append((last + 1, last + 2, last + 3))


def j(x):
    return random.uniform(-x, x)


# Casca lisa presa para trás: cobre o crânio da linha do cabelo até a nuca.
def hairline(az):
    a = abs(az)
    return 0.80 - 0.10 * ramp(20, 55, a) - 0.22 * ramp(55, 85, a) - 0.30 * ramp(95, 140, a) - 0.10 * ramp(140, 180, a)


cap, capf = [], []
AZ = list(range(-180, 180, 12))
for i in range(8):
    for az in AZ:
        lo = hairline(az)
        z = lo + (0.985 - lo) * (i / 7) ** 0.9
        cap.append(scalp(az, z, 0.004 + 0.030 * ramp(0, 0.25, i / 7))[0])
cap.append(scalp(0, 0.985, 0.03)[0].lerp(scalp(180, 0.985, 0.03)[0], 0.5) + Vector((0, 0, 0.004)))
for i in range(7):
    for k in range(len(AZ)):
        a, b = i * len(AZ) + k, i * len(AZ) + (k + 1) % len(AZ)
        capf.append((a, b, b + len(AZ), a + len(AZ)))
for k in range(len(AZ)):
    capf.append((7 * len(AZ) + k, 7 * len(AZ) + (k + 1) % len(AZ), len(cap) - 1))
add("Casca", cap, capf, black)

# Faixa vermelha: do alto da testa, por trás das orelhas, até a nuca.
def band(az):
    a = abs(az)
    return 0.865 - 0.36 * ramp(15, 125, a) - 0.05 * ramp(125, 180, a)


bv, bf = [], []
AZB = list(range(-180, 180, 12))
for row, (dz, lift) in enumerate(((-0.080, 0.020), (-0.062, 0.054), (0.015, 0.066), (0.095, 0.064), (0.112, 0.024))):
    for az in AZB:
        wob = 0.010 * math.sin(az * 0.13 + row)
        bv.append(scalp(az, min(0.975, band(az) + dz + wob), lift)[0])
for i in range(4):
    for k in range(len(AZB)):
        a, b = i * len(AZB) + k, i * len(AZB) + (k + 1) % len(AZB)
        bf.append((a, b, b + len(AZB), a + len(AZB)))
add("Faixa", bv, bf, red)
# Nó e duas pontas rasgadas atrás da orelha direita.
kv, kf = [], []


def ribbon(points, width):
    base = len(kv)
    for i, p in enumerate(points):
        q = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
        side = q.cross(F).normalized() * width * H * (1.0 if i else 0.5)
        kv.extend([p - side, p + F * -0.012 * H, p + side])
    for i in range(len(points) - 1):
        for k in range(2):
            a = base + i * 3 + k
            kf.append((a, a + 1, a + 4, a + 3))


knot = scalp(-140, 0.47, 0.06)[0]
back_dir = -F
ribbon([knot, knot + (back_dir * 0.10 + Vector((0, 0, -0.10)) - R * 0.05) * H, knot + (back_dir * 0.13 + Vector((0, 0, -0.26)) - R * 0.07) * H,
        knot + (back_dir * 0.20 + Vector((0, 0, -0.40)) - R * 0.05) * H], 0.055)
ribbon([knot, knot + (back_dir * 0.04 + Vector((0, 0, -0.12)) - R * 0.09) * H, knot + (back_dir * 0.05 + Vector((0, 0, -0.27)) - R * 0.13) * H], 0.045)
add("Pontas", kv, kf, red)

# Franja: duas cortinas repartidas e fios soltos até o queixo, como na arte.
part = 12
lock([(part, 0.88, 0.05), (-8, 0.80, 0.075), (-32, 0.66, 0.075), (-52, 0.48, 0.070)], 0.075, 0.045)
lock([(part - 4, 0.90, 0.05), (-24, 0.80, 0.070), (-50, 0.62, 0.065), (-66, 0.36, 0.070)], 0.080, 0.045)
lock([(-30, 0.84, 0.05), (-58, 0.66, 0.055), (-70, 0.42, 0.055), (-68, 0.14, 0.085)], 0.060, 0.035)
lock([(-50, 0.76, 0.05), (-74, 0.52, 0.050), (-78, 0.30, 0.055), (-80, 0.05, 0.110)], 0.045, 0.030)
lock([(part + 2, 0.88, 0.05), (30, 0.80, 0.075), (46, 0.64, 0.080), (56, 0.44, 0.080)], 0.080, 0.045)
lock([(part + 6, 0.90, 0.05), (42, 0.78, 0.070), (60, 0.56, 0.070), (68, 0.26, 0.080)], 0.080, 0.045)
lock([(36, 0.84, 0.05), (64, 0.64, 0.055), (74, 0.38, 0.060), (72, 0.08, 0.100)], 0.060, 0.035)
lock([(56, 0.74, 0.05), (78, 0.50, 0.050), (86, 0.24, 0.060), (84, 0.00, 0.120)], 0.045, 0.030)
lock([(part, 0.86, 0.06), (4, 0.74, 0.085), (-6, 0.60, 0.085), (-12, 0.50, 0.075)], 0.030, 0.022)
lock([(part + 2, 0.86, 0.06), (22, 0.72, 0.090), (27, 0.56, 0.090), (24, 0.40, 0.080)], 0.034, 0.022)
# Puxadas para o coque, por cima da casca.
for az in (-150, -120, -92, 92, 120, 150):
    lock([(az, 0.60 + j(0.03), 0.030), (az * 1.08, 0.66, 0.045), (180 * (1 if az > 0 else -1), 0.70, 0.050)], 0.080, 0.022)
for az in (-60, -25, 15, 50):
    lock([(az, 0.90, 0.045), (az * 1.3, 0.965, 0.050), (180 - az * 0.5, 0.93, 0.045), (180, 0.76, 0.050)], 0.085, 0.020)
# Nuca: pontas curtas.
for az in (-165, -135, 135, 165, 180):
    lock([(az, 0.36, 0.020), (az + j(6), 0.20, 0.030), (az + j(12), 0.02 + j(0.05), 0.070)], 0.060, 0.025)
add("Mechas", hv, hf, black)
# Coque: uma bola torcida, com mechas em volta e pontas que escapam.
bun = to_world(0, -0.52, 0.72)
cv, cf = [], []
for i in range(7):
    a = math.pi * i / 6
    for k in range(10):
        b = 2 * math.pi * k / 10 + i * 0.35
        r = 0.165 * (1 + 0.10 * (k % 2))
        cv.append(bun + (R * math.sin(a) * math.cos(b) + Vector((0, 0, 1)) * math.sin(a) * math.sin(b) - F * math.cos(a) * 0.85) * r * H)
for i in range(6):
    for k in range(10):
        a, b = i * 10 + k, i * 10 + (k + 1) % 10
        cf.append((a, b, b + 10, a + 10))
add("Coque", cv, cf, black)
wv, wf = [], []
for ang, size in ((20, 0.30), (75, 0.34), (120, 0.28), (165, 0.32), (215, 0.27), (320, 0.25)):
    a = math.radians(ang)
    d = R * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)
    s = d.cross(F).normalized()
    b = len(wv)
    wv.extend([bun + (d * 0.10 - s * 0.05 - F * 0.05) * H, bun + (d * 0.10 + s * 0.05 - F * 0.05) * H, bun + (d * 0.12 - F * 0.14) * H,
               bun + (d * size + s * 0.06 - F * 0.10 - Vector((0, 0, 0.05))) * H])
    wf.extend([(b, b + 2, b + 3), (b + 2, b + 1, b + 3), (b + 1, b, b + 3)])
add("Fios", wv, wf, black)

# --- Arma e tanque do arquivo separado ------------------------------------
lance = bpy.data.objects["Meshy_Lanca"]
steel = lance.data.materials[0].copy()
steel.name = "Arma"


def piece(name, keep, tris):
    o = lance.copy()
    o.data = lance.data.copy()
    o.name = name
    o.hide_render = False
    col.objects.link(o)
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    o.data.materials[0] = steel
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep(v.co)], context='VERTS')
    bm.to_mesh(o.data)
    bm.free()
    # Solda as costuras, para a redução não abrir buracos.
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(o.data)
    bm.free()
    reduce(o, tris)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


gun = piece("Arma", lambda p: p.x < 0.10 or (p.x < 0.30 and p.z > -0.03), GUN_TRIS)
tank = piece("Tanque", lambda p: p.x > 0.5 and not (p.x < 0.61 and p.z > 0.28), TANK_TRIS)
# No arquivo o cano aponta para -X e desce 17,4 graus.
tilt = math.radians(17.4)
along = Vector((-math.cos(tilt), 0, -math.sin(tilt)))
up = Vector((-math.sin(tilt), 0, math.cos(tilt)))
file_axes = Matrix((along, up.cross(along), up)).transposed()
wanted_up = (Vector((0, 0, 1)) - GUN_DIR * GUN_DIR.z).normalized()
new_axes = Matrix((GUN_DIR, wanted_up.cross(GUN_DIR), wanted_up)).transposed()
turn = new_axes @ file_axes.inverted()
gun.data.transform(Matrix.Translation(Vector((0.158, -0.142, 0.212))) @ turn.to_4x4() @ Matrix.Scale(0.66, 4) @ Matrix.Translation((0.132, 0, -0.044)))
tank.data.transform(Matrix.Translation((TANK.x + 0.01, TANK.y + 0.01, 0.42)) @ Matrix.Rotation(math.radians(200), 4, 'Z') @ Matrix.Scale(0.72, 4) @ Matrix.Translation((-0.737, 0, 0.044)))

# Mangueira nova: do alto do tanque, por fora, até a traseira da arma.
rear = Vector((0.158, -0.142, 0.212)) + turn @ (Vector((0.24, 0, 0.05)) - Vector((-0.132, 0, 0.044))) * 0.66
knots = [Vector((-0.350, 0.195, 0.675)), Vector((-0.40, 0.18, 0.775)), Vector((-0.53, 0.12, 0.70)), Vector((-0.525, 0.06, 0.48)),
         Vector((-0.50, 0.0, 0.28)), Vector((-0.40, -0.06, 0.14)), Vector((-0.24, -0.10, 0.15)), rear]
path = []
for i in range(len(knots) - 1):
    p0, p1, p2, p3 = knots[max(i - 1, 0)], knots[i], knots[i + 1], knots[min(i + 2, len(knots) - 1)]
    for s in range(4):
        t = s / 4
        path.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
path.append(knots[-1])
tv, tf = [], []
for i, p in enumerate(path):
    d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
    s = d.cross(Vector((0.3, 0.9, 0.1))).normalized()
    u = s.cross(d)
    for k in range(7):
        a = 2 * math.pi * k / 7
        tv.append(p + (s * math.cos(a) + u * math.sin(a)) * (0.024 if i % 7 in (3, 4) else 0.018))
for i in range(len(path) - 1):
    for k in range(7):
        a, b = i * 7 + k, i * 7 + (k + 1) % 7
        tf.append((a, b, b + 7, a + 7))
hose = add("Mangueira", tv, tf, material("Mangueira", (0.03, 0.028, 0.03)))
for o in col.objects:
    if o.type == 'MESH' and o.name not in ("Incendiaria", "Arma", "Tanque"):
        pick(o)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        if o.name.split(".")[0] not in ("Mechas", "Pontas", "Fios", "Orelha"):
            bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode='OBJECT')
result = {o.name: len(o.data.polygons) for o in col.objects}
result["total"] = sum(result.values())
