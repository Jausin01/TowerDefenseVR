# Cenário, etapa 1: texturas pintadas por conta, no traço de tinta dos personagens. Todas se repetem sem emenda.
# atlas.png: faixas de pedra, telha, reboco, tábua... e, embaixo, janelas e portas. chao_*.png: terra, rua e laje.
# Medida: 128 pixels por casa do jogo.
import bpy, os
import numpy as np

OUT = "C:/MyProjects/TDVR/assets/scenery/"
os.makedirs(OUT, exist_ok=True)
PX = 128
rng = np.random.default_rng(7)
INK = np.array([0.045, 0.036, 0.042])


def cor(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def noise(h, w, scale):
    """Manchas suaves que se repetem, de desvio 1."""
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None]
    f = np.fft.fft2(rng.standard_normal((h, w))) * np.exp(-2 * (np.pi * scale) ** 2 * (fx ** 2 + fy ** 2))
    n = np.fft.ifft2(f).real
    return (n - n.mean()) / n.std()


def streaks(h, w, sx, sy):
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None]
    f = np.fft.fft2(rng.standard_normal((h, w))) * np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))
    n = np.fft.ifft2(f).real
    return (n - n.mean()) / n.std()


def soft(d, edge=1.2):
    """1 onde d < 0, com a borda alisada."""
    return np.clip(0.5 - d / edge, 0, 1)


def over(img, color, mask):
    img[:] = img * (1 - mask[..., None]) + color * mask[..., None]


def grid(h, w, warp=3.0, scale=22):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    return y + noise(h, w, scale) * warp, x + noise(h, w, scale) * warp


def blocks(h, w, rows, wide, tones, ink=3.2, missing=0.10, light=0.10):
    """Fiadas de blocos: cada um com seu tom, sombra embaixo à direita, luz em cima e contorno de tinta."""
    y, x = grid(h, w)
    rh = h / rows
    row = np.floor(y / rh).astype(int)
    img = np.zeros((h, w, 3))
    dist = np.full((h, w), 99.0)
    fy = y - row * rh
    shade = np.zeros((h, w))
    glow = np.zeros((h, w))
    for r in range(row.min(), row.max() + 1):
        k = r % rows
        g = np.random.default_rng(100 + k + h)
        cuts = [0.0]
        while cuts[-1] < w - wide[0] * 1.3:
            cuts.append(cuts[-1] + g.uniform(*wide))
        cuts = np.array(cuts[:-1] if w - cuts[-1] < wide[0] * 0.6 else cuts)
        off = g.uniform(0, w)
        m = row == r
        xx = (x[m] + off) % w
        i = np.searchsorted(cuts, xx, side="right") - 1
        end = np.append(cuts[1:], w)[i]
        left, right = xx - cuts[i], end - xx
        tone = np.array(tones)[g.integers(0, len(tones), len(cuts))][i]
        img[m] = tone * (1 + g.uniform(-0.10, 0.10, len(cuts)))[i][:, None]
        dist[m] = np.minimum(np.minimum(left, right), np.minimum(fy[m], rh - fy[m]))
        shade[m] = np.maximum(soft(right - 11, 3), soft(rh - fy[m] - 9, 3))
        glow[m] = soft(np.abs(fy[m] - 6.5) - 1.6) * (left > 10) * (right > 16)
    img *= (1 + 0.07 * noise(h, w, 5))[..., None]
    over(img, img * 0.62, shade * 0.75)
    over(img, img * 1.45 + 0.02, glow * (noise(h, w, 9) > -0.2) * light * 6)
    # Riscos de pincel, e falhas no contorno para não parecer grade.
    over(img, INK * 1.6, soft(1.75 - streaks(h, w, 13, 1.1), 0.3) * 0.8)
    line = soft(dist - ink * (1 + 0.35 * noise(h, w, 10)))
    over(img, INK, line * np.where(noise(h, w, 26) < -1.5 + missing, 0.35, 1))
    return img


def shingles(h, w):
    """Telhas de ardósia, com a ponta redonda para baixo."""
    y, x = grid(h, w, 2.0, 26)
    rh, tw = 38.4, 2048 / 48
    img = np.zeros((h, w, 3))
    tones = np.array([cor("3d3b46"), cor("36343f"), cor("45414b"), cor("2f2d37"), cor("4c4248")])
    done = np.zeros((h, w), bool)
    rows = round(h / rh)
    # De cima para baixo na sobreposição: a fiada de cima cobre a de baixo.
    for r in range(-1, rows + 1):
        g = np.random.default_rng(300 + r % rows)
        n = round(w / tw)
        fx = (x / tw + 0.5 * (r % 2)) % n
        i = np.floor(fx).astype(int) % n
        cx = (fx - np.floor(fx) - 0.5) * tw
        drop = g.uniform(-3, 4, n)[i]
        tip = (r + 1) * rh + 9 + drop - 9 * (np.abs(cx) / (tw / 2)) ** 2.4
        here = (y >= r * rh - 6) & (y < tip) & ~done
        tone = tones[g.integers(0, 5, n)][i] * g.uniform(0.86, 1.14, n)[i][..., None]
        k = np.clip((y - r * rh) / rh, 0, 1.2)
        t = tone * (0.55 + 0.62 * k)[..., None]
        edge = np.minimum(tip - y, tw / 2 - np.abs(cx))
        ink = soft(edge - 2.6)
        t = t * (1 - ink[..., None]) + INK * ink[..., None]
        img[here] = t[here]
        done |= here
    over(img, INK * 1.4, soft(1.9 - streaks(h, w, 1.2, 9), 0.3) * 0.7)
    return img * (1 + 0.08 * noise(h, w, 30))[..., None]


def planks(h, w, tones, count, ink=2.6):
    y, x = grid(h, w, 2.2, 40)
    pw = w / count
    i = np.floor(x / pw).astype(int) % count
    fx = x % pw
    g = np.random.default_rng(count)
    img = np.array(tones)[g.integers(0, len(tones), count)][i] * g.uniform(0.82, 1.15, count)[i][..., None]
    over(img, img * 0.55, soft(pw - fx - 7, 3) * 0.7)
    over(img, img * 0.5, soft(1.1 - streaks(h, w, 1.3, 34), 0.4) * 0.8)
    over(img, img * 1.35, soft(1.6 - streaks(h, w, 1.2, 26), 0.4) * 0.6)
    over(img, INK, soft(np.minimum(fx, pw - fx) - ink * (1 + 0.3 * noise(h, w, 9))))
    return img


def beam(img, a, b, half, tone):
    """Viga de madeira de a até b (x, y), com contorno; repete na horizontal."""
    h, w = img.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    wob = noise(h, w, 14) * 1.1
    for off in (-w, 0, w):
        p = np.stack([x - a[0] - off, y - a[1]], -1)
        d = np.array(b, float) - a
        t = np.clip((p @ d) / (d @ d), 0, 1)
        q = p - t[..., None] * d
        dist = np.hypot(q[..., 0], q[..., 1]) + wob
        over(img, INK, soft(dist - half - 3))
        side = q[..., 0] * 0.6 + q[..., 1]
        grain = np.where(side > half * 0.25, 0.62, 1.0)[..., None]
        m = soft(dist - half)
        img[:] = img * (1 - m[..., None]) + tone * grain * m[..., None]


def plaster(h, w):
    base = np.ones((h, w, 3)) * cor("7d7061")
    n = noise(h, w, 30)
    base *= (1 + 0.10 * np.round(n) / 1.5)[..., None]
    over(base, cor("5c5148"), soft(1.0 - noise(h, w, 17), 0.3) * 0.7)
    # Reboco caído, com os tijolos aparecendo.
    brick = blocks(h, w, 8, (26, 44), [cor("5a4038"), cor("4c3630"), cor("64493d")], 2.0)
    hole = noise(h, w, 24)
    m = soft((1.45 - hole) * 14)
    over(base, INK, soft((1.38 - hole) * 14) * 0.9)
    base[:] = base * (1 - m[..., None]) + brick * m[..., None]
    over(base, INK * 2, soft(2.0 - streaks(h, w, 1.1, 12), 0.3) * 0.6)
    tone = cor("4a3429")
    s = w // 16
    g = np.random.default_rng(5)
    for i in range(16):
        x0 = i * s
        k = g.integers(0, 4)
        if k == 0:
            beam(base, (x0, h - 14), (x0 + s, 14), 7, tone)
        elif k == 1:
            beam(base, (x0, 14), (x0 + s, h - 14), 7, tone)
        elif k == 2:
            beam(base, (x0, h * 0.5), (x0 + s, h * 0.5), 6, tone)
    for i in range(16):
        beam(base, (i * s, 0), (i * s + g.uniform(-3, 3), h), 9, tone)
    beam(base, (-40, 8), (w + 40, 8), 10, tone)
    beam(base, (-40, h - 9), (w + 40, h - 9), 11, tone)
    return base


def cells(size, warp=5):
    """Pedras arredondadas que se repetem: distância até a borda e número da pedra."""
    n, px = size
    y, x = np.mgrid[0:px, 0:px].astype(float)
    x, y = x + noise(px, px, 20) * warp, y + noise(px, px, 20) * warp
    g = np.random.default_rng(n)
    jit = g.uniform(0.16, 0.84, (n, n, 2))
    s = px / n
    cx, cy = np.floor(x / s).astype(int), np.floor(y / s).astype(int)
    d1, d2, who = np.full((px, px), 1e9), np.full((px, px), 1e9), np.zeros((px, px), int)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            i, j = cx + dx, cy + dy
            q = jit[j % n, i % n]
            d = np.hypot((i + q[..., 0]) * s - x, (j + q[..., 1]) * s - y)
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            who = np.where(near, (j % n) * n + i % n, who)
            d1 = np.where(near, d, d1)
    return (d2 - d1) / 2, who, d1, g


def cobble(px=1024, n=17):
    edge, who, d1, g = cells((n, px))
    tones = np.array([cor("6f6050"), cor("635547"), cor("7a6956"), cor("584b40"), cor("6b5f55")])
    img = tones[g.integers(0, 5, n * n)][who] * g.uniform(0.88, 1.1, n * n)[who][..., None]
    img *= (1 + 0.07 * noise(px, px, 5))[..., None]
    low = np.roll(np.roll(edge, -5, 0), -4, 1)
    over(img, img * 0.62, soft(low - 5.5, 3) * 0.8)
    high = np.roll(np.roll(edge, 6, 0), 5, 1)
    over(img, img * 1.3, soft(high - 4, 3) * soft(7 - edge, 2) * 0.55)
    over(img, INK * 1.5, soft(edge - 2.6 * (1 + 0.4 * noise(px, px, 12))))
    over(img, cor("2c2824"), soft(1.7 - noise(px, px, 16), 0.3) * 0.75)
    return img


def earth(px=1024):
    img = np.ones((px, px, 3)) * cor("272a27")
    n = noise(px, px, 60)
    over(img, cor("2b2d29"), soft((0.25 - n) * 20, 3))
    over(img, cor("242726"), soft((n + 0.7) * 20, 3))
    # Tufos de capim: três riscos cada.
    y, x = np.mgrid[0:px, 0:px].astype(float)
    g = np.random.default_rng(3)
    for _ in range(420):
        cx, cy, k = g.uniform(0, px), g.uniform(0, px), g.uniform(0.7, 1.5)
        tone = [INK * 1.5, INK * 1.5, cor("3d4034"), cor("46443a")][g.integers(0, 4)]
        for lean in (-0.55, 0.0, 0.5):
            X = (x[:44, :44] - 22)
            Y = (y[:44, :44] - 40)
            t = np.clip(-Y / (22 * k), 0, 1)
            m = soft(np.abs(X - lean * 16 * k * t ** 1.4) - 2.6 * (1 - t) - 0.2) * (Y <= 0) * (-Y < 22 * k)
            iy, ix = (np.arange(44) + int(cy)) % px, (np.arange(44) + int(cx)) % px
            part = img[np.ix_(iy, ix)]
            over(part, tone, m)
            img[np.ix_(iy, ix)] = part
    pebble, who, d1, g2 = cells((26, px), 3)
    pick = (g2.uniform(0, 1, 26 * 26) < 0.10)[who]
    over(img, INK, soft(d1 - 9.5) * pick)
    over(img, cor("4b4842"), soft(d1 - 7) * pick)
    over(img, cor("35332f"), soft(d1 - 7) * soft(4 - np.roll(d1, 3, 0), 2) * pick)
    return img


def slab(px=1024):
    img = blocks(px, px, 8, (120, 250), [cor("474a4e"), cor("404449"), cor("4f4f50"), cor("3a3f45")], 3.4, 0.1, 0.05)
    crack = np.abs(noise(px, px, 30))
    over(img, INK * 1.5, soft((crack - 0.035) * 40, 1.5) * (noise(px, px, 70) > 0.9))
    over(img, cor("30352f"), soft(1.35 - noise(px, px, 22), 0.3) * 0.7)
    return img


# --- Janelas, portas e cores lisas -----------------------------------------------------
def arch(X, Y, half, top, spring):
    """Arco gótico: distância com sinal (negativo dentro). Y cresce para baixo; a base fica em Y=0 e o topo em -top."""
    r = (half ** 2 + (top - spring) ** 2) / (2 * half)
    side = np.abs(X) - half
    curve = np.hypot(np.abs(X) + r - half, Y + spring) - r
    return np.maximum(np.where(Y < -spring, curve, side), Y)


def cell(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    wob = noise(h, w, 9) * 1.2
    return np.ones((h, w, 3)) * cor("3a3634"), x - w / 2 + wob, y - h + wob


def fire(Y, h):
    k = np.clip(-Y / h, 0, 1)[..., None]
    return cor("f7b850") * (1 - k) + cor("d8651f") * k


def window(w, h, lit, bars):
    img, X, Y = cell(w, h)
    Y = Y + 14
    d = arch(X, Y, w / 2 - 15, h - 30, h * 0.52)
    over(img, INK, soft(d - 13))
    over(img, cor("6d6459"), soft(d - 9.5))
    over(img, INK, soft(d - 3))
    m = soft(d)
    glass = fire(Y, h) if lit else np.ones((h, w, 3)) * cor("1a1c26")
    img[:] = img * (1 - m[..., None]) + glass * m[..., None]
    for b in bars:
        over(img, INK, soft(np.abs(X - b * w) - 2.6) * m)
    for f in (0.3, 0.55):
        over(img, INK, soft(np.abs(Y + f * h) - 2.4) * m)
    return img


def door(w, h, lit):
    img, X, Y = cell(w, h)
    Y = Y + 2
    d = arch(X, Y, w / 2 - 22, h - 26, h * 0.5)
    over(img, INK, soft(d - 20))
    over(img, cor("6d6459"), soft(d - 16))
    over(img, cor("4b453f"), soft(d - 9))
    over(img, INK, soft(d - 3))
    m = soft(d)
    if lit:
        inner = fire(Y, h)
        for b in np.linspace(-0.3, 0.3, 5):
            over(inner, INK, soft(np.abs(X - b * w) - 3.2))
        over(inner, INK, soft(np.abs(Y + 0.42 * h) - 3.2))
    else:
        inner = planks(h, w, [cor("4b3527"), cor("3e2b21")], max(4, w // 22))
        for f in (0.22, 0.6):
            over(inner, INK, soft(np.abs(Y + f * h) - 7))
            over(inner, cor("5b5652"), soft(np.abs(Y + f * h) - 4))
    img[:] = img * (1 - m[..., None]) + inner * m[..., None]
    return img


def rose(s):
    img, X, Y = cell(s, s)
    Y = Y + s / 2
    r, a = np.hypot(X, Y), np.arctan2(Y, X)
    over(img, INK, soft(r - s * 0.48))
    over(img, cor("6d6459"), soft(r - s * 0.455))
    over(img, INK, soft(r - s * 0.40))
    m = soft(r - s * 0.375)
    img[:] = img * (1 - m[..., None]) + fire(Y - s * 0.4, s) * m[..., None]
    spoke = np.abs((a / (2 * np.pi) * 8) % 1 - 0.5) / 8 * 2 * np.pi * r
    over(img, INK, soft(spoke - 3) * m)
    over(img, INK, soft(np.abs(r - s * 0.2) - 3) * m)
    over(img, INK, soft(r - s * 0.08))
    over(img, cor("f7b850"), soft(r - s * 0.05))
    return img


ATLAS = np.zeros((2048, 2048, 3))
stone = [cor("5d5753"), cor("534e4c"), cor("68605a"), cor("494548"), cor("5a5049")]
ATLAS[0:512] = blocks(512, 2048, 10, (62, 130), stone)
ATLAS[512:896] = shingles(384, 2048)
ATLAS[896:1088] = plaster(192, 2048)
ATLAS[1088:1344] = planks(256, 2048, [cor("5a4434"), cor("4d3a2e"), cor("664e3b"), cor("443630")], 56)
ATLAS[1344:1472] = blocks(128, 2048, 2, (90, 170), [cor("756c62"), cor("6a6159"), cor("7e7468")], 3.4)
bark = np.ones((64, 2048, 3)) * cor("3a302b")
over(bark, INK, soft(0.7 - streaks(64, 2048, 22, 1.6), 0.4))
over(bark, cor("574a40"), soft(1.5 - streaks(64, 2048, 20, 1.6), 0.4))
ATLAS[1472:1536] = bark
CELULAS = {  # nome: (x, y, largura, altura)
    "janela": (0, 1536, 128, 224), "escura": (128, 1536, 128, 224), "alta": (256, 1536, 128, 448), "porta": (384, 1536, 160, 256),
    "portal": (544, 1536, 320, 448), "rosa": (864, 1536, 256, 256), "ferro": (1152, 1536, 64, 64), "chama": (1216, 1536, 64, 64),
    "ouro": (1280, 1536, 64, 64), "osso": (1344, 1536, 64, 64), "breu": (1408, 1536, 64, 64), "palha": (1472, 1536, 128, 128),
    "lapide": (1600, 1536, 128, 192),
}
ATLAS[1536:] = cor("3a3634")


def put(name, img):
    x, y, w, h = CELULAS[name]
    ATLAS[y:y + h, x:x + w] = img


put("janela", window(128, 224, True, (0,)))
put("escura", window(128, 224, False, (0,)))
put("alta", window(128, 448, True, (-0.14, 0.14)))
put("porta", door(160, 256, False))
put("portal", door(320, 448, True))
put("rosa", rose(256))
for name, c in (("ferro", "2e2c31"), ("chama", "ffb347"), ("ouro", "b08a45"), ("osso", "b9ab93"), ("breu", "0c0a0c")):
    put(name, np.ones((64, 64, 3)) * cor(c) * (1 + 0.05 * noise(64, 64, 8))[..., None])
hay = np.ones((128, 128, 3)) * cor("8a7343")
over(hay, INK * 2, soft(1.0 - streaks(128, 128, 9, 1.1), 0.4) * 0.8)
put("palha", hay)
tomb = np.ones((192, 128, 3)) * cor("645f5c") * (1 + 0.1 * noise(192, 128, 12))[..., None]
ty, tx = np.mgrid[0:192, 0:128].astype(float)
over(tomb, INK, np.maximum(soft(np.abs(tx - 64) - 6) * (ty > 40) * (ty < 120), soft(np.abs(ty - 66) - 6) * (np.abs(tx - 64) < 26)))
over(tomb, INK * 1.5, soft(1.8 - streaks(192, 128, 9, 1.1), 0.3))
put("lapide", tomb)


def save(name, arr):
    h, w = arr.shape[:2]
    old = bpy.data.images.get(name)
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.new(name, w, h)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(arr, 0, 1)[::-1]
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = OUT + name + ".png"
    img.file_format = 'PNG'
    img.save()


save("atlas", ATLAS)
save("chao_terra", earth())
save("chao_rua", cobble())
save("chao_laje", slab())
result = {"ok": True}
