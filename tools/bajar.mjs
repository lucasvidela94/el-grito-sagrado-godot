// Baja el sitio /jugar/ completo a web/ para trabajarlo sin depender de la red.
import fs from 'node:fs';
import path from 'node:path';

const ORIGEN = 'https://elgritosagrado.com';
const DESTINO = path.resolve(import.meta.dirname, '..', 'web');
const CONC = 10;

const js = [
  'main.js', 'marcas.js', 'campaign.js', 'characters.js', 'data.js', 'glifos.js', 'story.js',
  'caras.js', 'util.js', 'red.js', 'moneda.js', 'audio.js', 'voces.js', 'novedades.js',
  'anota.js', 'nombre.js', 'fichas.js', 'iconos.js', 'paletas.js', 'ui.js', 'script.js',
  'sim.js', 'path.js', 'cuerpos.js', 'bloque.js', 'cerco.js', 'map.js', 'niebla.js',
  'consejos.js', 'tutorial.js', 'vestir.js', 'obreros.js', 'dibujo.js', 'vida.js', 'obras.js',
  'campanas.js', 'auto.js', 'libre.js',
];
const misiones = ['caseros', 'curupayti', 'm01', 'm02', 'm03', 'm04', 'm05', 'm06', 'm07', 'm08', 'm09', 'm10', 'm11', 'm12', 'mayo'];
const suelos = ['pasto', 'seco', 'arena', 'tierra', 'roca', 'nieve', 'calle', 'barro', 'acantilado', 'hojarasca', 'pasto2', 'pedregullo'];
const ui = ['papel', 'sol', 'portada', 'rastra', 'titulo', 'voluta'];
const escenas = ['caseros', 'caseros_b', 'curupayti', 'curupayti_b', 'curupayti_c', 'fogon', 'fogon_b', 'm01', 'm01_b', 'm02', 'm02_b', 'm03', 'm03_b', 'm03_c', 'm04', 'm04_b', 'm05', 'm05_b', 'm06', 'm06_b', 'm07', 'm07_b', 'm08', 'm08_b', 'm09', 'm09_b', 'm10', 'm10_b', 'm11', 'm11_b', 'm12', 'm12_b', 'm12_c', 'mayo', 'mayo_b', 'mayo_c'];
const temas = ['menu', 'mar', 'calma', 'batalla', 'andina', 'criolla', 'galesa', 'tango', 'triunfo', 'derrota', 'tension', 'fogon'];
const packs = ['ambiente', 'caseros', 'curupayti', 'efectos', 'menu', 'unidades', 'mayo', 'm01', 'm02', 'm03', 'm04', 'm05', 'm06', 'm07', 'm08', 'm09', 'm10', 'm11', 'm12'];

const tareas = [];
const add = (url, rel) => tareas.push({ url, rel });
add('/jugar/', 'jugar/index.html');
add('/jugar/css/style.css', 'jugar/css/style.css');
for (const j of js) add(`/jugar/js/${j}`, `jugar/js/${j}`);
for (const m of misiones) add(`/jugar/js/missions/${m}.js`, `jugar/js/missions/${m}.js`);
for (const f of ['index.json', 'fichas.json']) add(`/jugar/sprites/${f}`, `jugar/sprites/${f}`);
for (const s of suelos) add(`/jugar/img/suelo/${s}.webp`, `jugar/img/suelo/${s}.webp`);
for (const e of escenas) add(`/jugar/img/escena/${e}.jpg`, `jugar/img/escena/${e}.jpg`);
for (const u of ui) add(`/jugar/img/ui/${u}.webp`, `jugar/img/ui/${u}.webp`);
for (let n = 0; n < 23; n++) add(`/jugar/img/caras/${n}.jpg`, `jugar/img/caras/${n}.jpg`);
for (const t of temas) add(`/jugar/audio/musica/${t}.mp3`, `jugar/audio/musica/${t}.mp3`);
for (const p of packs) add(`/jugar/audio/${p}.mp3`, `jugar/audio/${p}.mp3`);
for (const d of ['mundo.json', 'precarga.json', 'voz.json']) add(`/jugar/data/${d}`, `jugar/data/${d}`);
add('/jugar/CREDITOS.md', 'jugar/CREDITOS.md');
const e = ['alegreya-latin-400-italic.9be8976a.woff2', 'alegreya-latin-400-normal.7cbcf38a.woff2', 'alegreya-latin-700-normal.1c582501.woff2', 'alegreya-sans-latin-400-normal.b2a5a35a.woff2', 'alegreya-sans-latin-700-normal.5acd19a5.woff2', 'alegreya-sc-latin-700-normal.988821cd.woff2', 'boton.ac99f35b.webp', 'guarda.02220703.webp', 'marco.616c0b28.webp', 'medalla.975822af.webp', 'quebracho.7c24a0d4.webp'];
for (const f of e) add(`/e/${f}`, `e/${f}`);
add('/favicon.ico', 'favicon.ico');
add('/apple-touch-icon.png', 'apple-touch-icon.png');
add('/manifest.webmanifest', 'manifest.webmanifest');

const indexDir = path.join(DESTINO, 'jugar/sprites');
fs.mkdirSync(indexDir, { recursive: true });
const indexRes = await fetch(ORIGEN + '/jugar/sprites/index.json');
if (!indexRes.ok) throw new Error('index.json: HTTP ' + indexRes.status);
const indexText = await indexRes.text();
fs.writeFileSync(path.join(indexDir, 'index.json'), indexText);
const sprites = Object.keys(JSON.parse(indexText));
const yaBajados = new Set(tareas.map(t => t.rel));
for (const s of sprites) {
  const rel = `jugar/sprites/${s}.webp`;
  if (!yaBajados.has(rel)) add(`/jugar/sprites/${s}.webp`, rel);
}

let ok = 0, fallo = 0, bytes = 0;
const fallos = [];
const cola = [...tareas];
async function worker() {
  while (cola.length) {
    const t = cola.shift();
    const dst = path.join(DESTINO, t.rel);
    if (fs.existsSync(dst) && fs.statSync(dst).size > 0) { ok++; continue; }
    fs.mkdirSync(path.dirname(dst), { recursive: true });
    try {
      const r = await fetch(ORIGEN + t.url);
      if (!r.ok) throw new Error('HTTP ' + r.status);
      const b = Buffer.from(await r.arrayBuffer());
      fs.writeFileSync(dst, b);
      ok++; bytes += b.length;
    } catch (err) {
      fallo++; fallos.push({ ...t, err: String(err) });
      fs.rmSync(dst, { force: true });
    }
  }
}
await Promise.all(Array.from({ length: CONC }, worker));
console.log(`ok=${ok} fallo=${fallo} bytes=${bytes}`);
for (const f of fallos.sort((a, b) => a.rel.localeCompare(b.rel))) console.log('FALLA', f.rel, f.err);
fs.writeFileSync(path.join(import.meta.dirname, 'bajar-fallos.json'), JSON.stringify(fallos, null, 2));
