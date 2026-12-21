// Gera assets/ui/*.png. Uso: node tools/art/export.mjs (precisa do Edge ou do Chrome; NAVEGADOR=caminho para outro)
import fs from 'fs'; import os from 'os'; import path from 'path'; import { execFileSync } from 'child_process'; import { fileURLToPath, pathToFileURL } from 'url';
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, '../..'), out = path.join(root, 'assets/ui');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'tdvr-arte-')), page = path.join(tmp, 'p.html');
const portraits = Object.fromEntries(['priest', 'bishop', 'pyro'].map(n => [n, 'data:image/png;base64,' + fs.readFileSync(path.join(root, `assets/portraits/${n}.png`)).toString('base64')]));
const js = f => `<script>${fs.readFileSync(path.join(here, f), 'utf8')}</script>`;
fs.writeFileSync(page, `<!doctype html><meta charset=utf-8><body><script>const PORTRAITS=${JSON.stringify(portraits)}</script>` + js('export.js').replace('(async', ';(async').replace('<script>', '<script defer>').replace(/^/, js('art.js')));
const browser = process.env.NAVEGADOR ?? ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(fs.existsSync);
const dom = execFileSync(browser, ['--headless=new', '--disable-gpu', `--user-data-dir=${tmp}/perfil`, '--virtual-time-budget=60000', '--dump-dom', pathToFileURL(page).href], { maxBuffer: 1 << 29 }).toString();
fs.mkdirSync(out, { recursive: true }); let n = 0;
for (const [, id, b] of dom.matchAll(/<p id="(\w+)">data:image\/png;base64,([^<]+)<\/p>/g)) { fs.writeFileSync(path.join(out, id + '.png'), Buffer.from(b, 'base64')); n++; }
console.log(n, 'imagens em', out); try { fs.rmSync(tmp, { recursive: true, force: true }); } catch {}
