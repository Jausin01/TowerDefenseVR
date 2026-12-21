// Desenha tudo e deixa no documento, para export.mjs recolher.
const SPOTS = [[790, 610], [560, 690], [470, 480], [262, 330], [570, 250], [790, 170]];
const FRAMES = { // corpo, borda, irregularidade
  panel: ['100d0f', '6d5c4b', 3], button: ['241b1b', '8d7860', 3], button_hover: ['33262a', 'e8c46c', 3], button_pressed: ['4a3c24', 'e8c46c', 3], button_off: ['171315', '3a312c', 3],
  primary: ['a8261f', '2a0c0b', 5], primary_hover: ['c4332a', 'f0c9a0', 5], primary_off: ['3a2322', '241515', 5], paper: ['cdbd9f', '', 9], plate: ['0e0b0d', '', 8],
};
// Moldura de 9 partes: a irregularidade se repete no trecho do meio, para ladrilhar sem emenda.
function frame([fill, border, rough], seed) {
  const N = 240, M = 24, L = N - 2 * M, c = canvas(N, N), g = c.getContext('2d'), r = rand(seed), pad = rough * 1.4 + 3, edge = () => {
    const w = [1, 2, 3, 5, 8, 13].map(k => [k, r() * 6.28, rough * .55 / Math.sqrt(k)]); return t => w.reduce((s, [k, p, a]) => s + a * Math.sin(k * t / L * 6.283 + p), 0); };
  const e = [edge(), edge(), edge(), edge()], p = [];
  for (let t = pad; t < N - pad; t += 2) p.push([t, pad + e[0](t)]); for (let t = pad; t < N - pad; t += 2) p.push([N - pad + e[1](t), t]);
  for (let t = N - pad; t > pad; t -= 2) p.push([t, N - pad + e[2](t)]); for (let t = N - pad; t > pad; t -= 2) p.push([pad + e[3](t), t]);
  g.beginPath(); p.forEach((q, i) => i ? g.lineTo(...q) : g.moveTo(...q)); g.closePath(); g.fillStyle = '#' + fill; g.fill();
  if (border) { g.strokeStyle = '#' + border; g.lineWidth = 4; g.lineJoin = 'round'; g.stroke(); } return c;
}
// Retrato do menu: some nas bordas, para assentar sobre qualquer fundo.
function fade(src) { const c = canvas(src.width, src.height), g = c.getContext('2d'), s = src.width; g.drawImage(src, 0, 0); g.globalCompositeOperation = 'destination-in'; const m = g.createRadialGradient(s * .54, s * .56, s * .40, s * .54, s * .56, s * .62); m.addColorStop(0, '#000'); m.addColorStop(1, '#0000'); g.fillStyle = m; g.fillRect(0, 0, s, s); return c; }
(async () => {
  const out = {};
  for (const n of Object.keys(PLACES)) out[n === 'menu' ? 'menu' : 'city_' + n] = await art('ink/' + n);
  out.map = await art('ink/map');
  for (const n of Object.keys(PORTRAITS)) { const big = await art('ink/' + n), s = canvas(384, 384), g = s.getContext('2d'); g.imageSmoothingQuality = 'high'; g.drawImage(big, 0, 0, 384, 384); out['portrait_' + n] = s; }
  out.hero = fade(await art('ink/priest'));
  Object.entries(FRAMES).forEach(([k, v], i) => out['frame_' + k] = frame(v, 100 + i));
  for (const [k, c] of Object.entries(out)) { const p = document.createElement('p'); p.id = k; p.textContent = c.toDataURL('image/png'); document.body.append(p); }
})();
