// Builds godot/assets and godot/audio_clips from the web mirror (web/).
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const ROOT = path.resolve(import.meta.dirname, '..');
const SRC = path.join(ROOT, 'web', 'jugar');
const GENERATED = path.join(ROOT, 'godot', 'generated');
const STAGING = path.join(GENERATED, '.staging');
const ASSETS = path.join(STAGING, 'assets');
const CLIPS = path.join(STAGING, 'audio_clips');
const DATA = path.join(STAGING, 'data');

const VOICE_PACKS = ['efectos', 'unidades', 'm01', 'menu'];
const MUSIC = ['menu', 'mar', 'calma', 'batalla', 'andina', 'criolla', 'galesa', 'tango', 'triunfo', 'derrota', 'tension', 'fogon'];

const cp = (from, to) => { fs.mkdirSync(path.dirname(to), { recursive: true }); fs.copyFileSync(from, to); };

fs.rmSync(STAGING, { recursive: true, force: true });

const fichas = JSON.parse(fs.readFileSync(path.join(SRC, 'sprites', 'fichas.json'), 'utf8'));
fs.mkdirSync(DATA, { recursive: true });
fs.copyFileSync(path.join(SRC, 'sprites', 'fichas.json'), path.join(DATA, 'fichas.json'));
fs.copyFileSync(path.join(SRC, 'sprites', 'index.json'), path.join(DATA, 'sprite_index.json'));

let split = 0;
for (const key of Object.keys(fichas)) {
	const ficha = fichas[key];
	const bytes = fs.readFileSync(path.join(SRC, 'sprites', key + '.webp'));
	const target = path.join(ASSETS, 'sprites', key + '.webp');
	fs.mkdirSync(path.dirname(target), { recursive: true });
	if (ficha.mb) {
		const at = ficha.mb;
		if (bytes.subarray(0, 4).toString('latin1') !== 'RIFF' || bytes.subarray(at, at + 4).toString('latin1') !== 'RIFF') throw new Error('bad mask split for ' + key);
		fs.writeFileSync(target, bytes.subarray(0, at));
		fs.writeFileSync(path.join(ASSETS, 'sprites', key + '_mask.webp'), bytes.subarray(at));
		split++;
	} else {
		fs.writeFileSync(target, bytes);
	}
}

for (const s of ['pasto', 'seco', 'arena', 'tierra', 'roca', 'nieve', 'calle', 'barro', 'acantilado', 'hojarasca', 'pasto2', 'pedregullo']) cp(path.join(SRC, 'img/suelo', s + '.webp'), path.join(ASSETS, 'ground', s + '.webp'));
for (const u of ['papel', 'sol', 'portada', 'rastra', 'titulo', 'voluta']) cp(path.join(SRC, 'img/ui', u + '.webp'), path.join(ASSETS, 'ui', u + '.webp'));
for (const f of fs.readdirSync(path.join(SRC, 'img/escena'))) cp(path.join(SRC, 'img/escena', f), path.join(ASSETS, 'scenes', f));
for (const f of fs.readdirSync(path.join(SRC, 'img/caras'))) cp(path.join(SRC, 'img/caras', f), path.join(ASSETS, 'portraits', f));
fs.copyFileSync(path.join(ROOT, 'web', 'apple-touch-icon.png'), path.join(ROOT, 'godot', 'icon.png'));
for (const t of MUSIC) cp(path.join(SRC, 'audio/musica', t + '.mp3'), path.join(ASSETS, 'audio/music', t + '.mp3'));

const voice = JSON.parse(fs.readFileSync(path.join(SRC, 'data', 'voz.json'), 'utf8'));
const clips = {};
for (const pack of VOICE_PACKS) {
	const sourceBytes = fs.readFileSync(path.join(SRC, 'audio', pack + '.mp3'));
	const index = voice[pack] || {};
	fs.mkdirSync(path.join(CLIPS, pack), { recursive: true });
	clips[pack] = {};
	for (const [key, value] of Object.entries(index)) {
		const ranges = Array.isArray(value[0]) ? value : [value];
		clips[pack][key] = [];
		ranges.forEach((range, i) => {
			const name = ranges.length > 1 ? `${key}_${i}.ogg` : `${key}.ogg`;
			const slice = sourceBytes.subarray(range[0], range[0] + range[1]);
			const tmp = path.join(CLIPS, pack, name + '.part.mp3');
			fs.writeFileSync(tmp, slice);
			execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', tmp, '-vn', '-c:a', 'libvorbis', '-q:a', '4', path.join(CLIPS, pack, name)]);
			fs.rmSync(tmp, { force: true });
			clips[pack][key].push(name);
		});
	}
}
fs.writeFileSync(path.join(DATA, 'clips.json'), JSON.stringify(clips));

for (const name of ['assets', 'audio_clips']) {
	fs.rmSync(path.join(GENERATED, name), { recursive: true, force: true });
	fs.renameSync(path.join(STAGING, name), path.join(GENERATED, name));
}
fs.mkdirSync(path.join(GENERATED, 'data'), { recursive: true });
fs.cpSync(path.join(STAGING, 'data'), path.join(GENERATED, 'data'), { recursive: true });
fs.rmSync(STAGING, { recursive: true, force: true });
const count = dir => fs.readdirSync(dir, { recursive: true }).filter(f => !fs.statSync(path.join(dir, f)).isDirectory()).length;
console.log(`sprites=${Object.keys(fichas).length} masks=${split} assets=${count(path.join(GENERATED, 'assets'))} clips=${count(path.join(GENERATED, 'audio_clips'))} packs=${VOICE_PACKS.join(',')}`);
