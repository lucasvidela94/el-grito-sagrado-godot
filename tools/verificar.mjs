// Verifica que el espejo web/ esté completo y que cada archivo tenga el tipo que dice ser.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const RAIZ = path.resolve(import.meta.dirname, '..');
const WEB = path.join(RAIZ, 'web');
const JUGAR = path.join(WEB, 'jugar');

const fallos = [];
const falta = rel => { if (!fs.existsSync(path.join(WEB, rel))) fallos.push('falta ' + rel); };
const magia = {
  '.webp': b => b.subarray(0, 4).toString('latin1') === 'RIFF' && b.subarray(8, 12).toString('latin1') === 'WEBP',
  '.jpg': b => b[0] === 0xff && b[1] === 0xd8,
  '.jpeg': b => b[0] === 0xff && b[1] === 0xd8,
  '.png': b => b[0] === 0x89 && b.subarray(1, 4).toString('latin1') === 'PNG',
  '.woff2': b => b.subarray(0, 4).toString('latin1') === 'wOF2',
  '.mp3': b => b.subarray(0, 3).toString('latin1') === 'ID3' || (b[0] === 0xff && (b[1] & 0xe0) === 0xe0),
};

const leerJson = rel => JSON.parse(fs.readFileSync(path.join(WEB, rel), 'utf8'));

const sprites = Object.keys(leerJson('jugar/sprites/index.json'));
const fichas = leerJson('jugar/sprites/fichas.json');
for (const s of sprites) { falta(`jugar/sprites/${s}.webp`); if (!fichas[s]) fallos.push('ficha faltante ' + s); }
for (const s of Object.keys(fichas)) if (!sprites.includes(s)) fallos.push('ficha sin indice ' + s);

const voz = leerJson('jugar/data/voz.json');
for (const p of Object.keys(voz)) {
  falta(`jugar/audio/${p}.mp3`);
  const idx = voz[p];
  const mp3 = fs.statSync(path.join(WEB, `jugar/audio/${p}.mp3`)).size;
  for (const [k, v] of Object.entries(idx)) {
    const tramos = Array.isArray(v[0]) ? v : [v];
    for (const t of tramos) if (t[0] + t[1] > mp3) fallos.push(`voz ${p}/${k} excede el mp3 (${t[0] + t[1]} > ${mp3})`);
  }
}
for (const t of ['menu', 'mar', 'calma', 'batalla', 'andina', 'criolla', 'galesa', 'tango', 'triunfo', 'derrota', 'tension', 'fogon']) falta(`jugar/audio/musica/${t}.mp3`);
for (const s of ['pasto', 'seco', 'arena', 'tierra', 'roca', 'nieve', 'calle', 'barro', 'acantilado', 'hojarasca', 'pasto2', 'pedregullo']) falta(`jugar/img/suelo/${s}.webp`);
for (const u of ['papel', 'sol', 'portada', 'rastra', 'titulo', 'voluta']) falta(`jugar/img/ui/${u}.webp`);
for (let n = 0; n < 23; n++) falta(`jugar/img/caras/${n}.jpg`);
for (const d of ['mundo.json', 'precarga.json', 'voz.json']) falta(`jugar/data/${d}`);
for (const e of ['alegreya-latin-400-italic.9be8976a.woff2', 'alegreya-latin-400-normal.7cbcf38a.woff2', 'alegreya-latin-700-normal.1c582501.woff2', 'alegreya-sans-latin-400-normal.b2a5a35a.woff2', 'alegreya-sans-latin-700-normal.5acd19a5.woff2', 'alegreya-sc-latin-700-normal.988821cd.woff2', 'boton.ac99f35b.webp', 'guarda.02220703.webp', 'marco.616c0b28.webp', 'medalla.975822af.webp', 'quebracho.7c24a0d4.webp']) falta('e/' + e);

const escenas = new Set(['fogon', 'fogon_b']);
for (const f of fs.readdirSync(path.join(JUGAR, 'js/missions'))) {
  const t = fs.readFileSync(path.join(JUGAR, 'js/missions', f), 'utf8');
  for (const m of t.matchAll(/img:\s*'([^']+)'/g)) escenas.add(m[1]);
}
for (const e of escenas) falta(`jugar/img/escena/${e}.jpg`);

const jsFiles = [];
(function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) walk(p); else if (p.endsWith('.js')) jsFiles.push(p); } })(path.join(JUGAR, 'js'));
for (const f of jsFiles) {
  const t = fs.readFileSync(f, 'utf8');
  for (const m of t.matchAll(/(?:from\s*|import\s*\(\s*)['"](\.[^'"]+)['"]/g)) {
    const p = path.resolve(path.dirname(f), m[1]);
    if (!fs.existsSync(p)) fallos.push(`import roto ${path.relative(JUGAR, f)} -> ${m[1]}`);
  }
}

const hash = crypto.createHash('sha256');
const manifiesto = [];
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { walk(p); continue; }
    const rel = path.relative(WEB, p);
    if (rel === 'manifiesto.sha256') continue;
    const b = fs.readFileSync(p);
    const ext = path.extname(p).toLowerCase();
    if (magia[ext] && !magia[ext](b)) fallos.push(`contenido inválido ${rel}`);
    if (ext === '.json') { try { JSON.parse(b.toString('utf8')); } catch { fallos.push(`json inválido ${rel}`); } }
    const h = crypto.createHash('sha256').update(b).digest('hex');
    manifiesto.push(`${h}  ${rel}`);
  }
})(WEB);
fs.writeFileSync(path.join(WEB, 'manifiesto.sha256'), manifiesto.join('\n') + '\n');

const total = manifiesto.reduce((s, l) => s + fs.statSync(path.join(WEB, l.split('  ')[1])).size, 0);
console.log(`archivos=${manifiesto.length + 1} bytes=${total} sprites=${sprites.length} escenas=${escenas.size} paquetes_voz=${Object.keys(voz).length} js=${jsFiles.length}`);
if (fallos.length) { console.log('FALLOS:'); for (const f of fallos) console.log(' -', f); process.exit(1); }
console.log('espejo OK');
