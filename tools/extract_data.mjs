// Extracts the game's data modules into plain JSON for the Godot port.
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const ROOT = path.resolve(import.meta.dirname, '..');
const JS_SRC = path.join(ROOT, 'web', 'jugar', 'js');
const CACHE = path.join(import.meta.dirname, '.cache', 'js');
const OUT = path.join(ROOT, 'godot', 'generated', 'data');

fs.rmSync(CACHE, { recursive: true, force: true });
fs.cpSync(JS_SRC, CACHE, { recursive: true });
fs.writeFileSync(path.join(CACHE, 'package.json'), '{"type":"module"}');
fs.mkdirSync(OUT, { recursive: true });

const stamp = Date.now();
const load = name => import(pathToFileURL(path.join(CACHE, name)).href + `?v=${stamp}`);
const plain = value => JSON.parse(JSON.stringify(value, (_k, v) => (typeof v === 'function' ? undefined : v)));

const data = await load('data.js');
const campaign = await load('campaign.js');
const characters = await load('characters.js');
const faces = await load('caras.js');
const mission01 = (await load('missions/m01.js')).default;

const write = (name, value) => fs.writeFileSync(path.join(OUT, name), JSON.stringify(value));

const narrative = {};
for (const meta of campaign.CAMP) {
	const mission = (await load(`missions/${meta.id}.js`)).default;
	const players = (mission.players || []).map(p => ({
		name: p.name || '',
		team: p.team ?? null,
		res: p.res || null,
		popMax: p.popMax ?? null,
		allow: p.allow || [],
		extra: plain(p.extra || {}),
		extraT: plain(p.extraT || {}),
		swap: plain(p.swap || {}),
	}));
	const beams = (list) => (list || []).map(b => ({ t: b.t, img: b.img || '', cara: b.cara || '', mapa: !!b.mapa }));
	narrative[meta.id] = {
		id: meta.id,
		music: mission.music || '',
		players,
		intro: beams(mission.intro),
		outro: beams(mission.outro),
		lines: plain(mission.lines || {}),
		principal: plain(mission.principales || {}),
		win_text: mission.gana || '',
	};
}
write('missions_narrative.json', narrative);


write('game_data.json', {
	resources: plain(data.RES),
	nodes: plain(data.NODES),
	units: plain(data.U),
	buildings: plain(data.B),
	techs: plain(data.TECH),
	abilities: plain(data.ABIL),
	eras: plain(data.ERAS),
	fronts: plain(data.MIRA),
	rotates: [...data.GIRAN],
	before: plain(data.ANTES),
	removed_65: [...data.DEL_65],
});

write('campaign.json', {
	acts: plain(campaign.ACTOS),
	missions: campaign.CAMP.map(m => ({
		id: m.id,
		act: m.acto,
		year: m.y,
		date: m.f,
		title: m.t,
		figure: m.sub,
		place: m.lugar,
		summary: m.st,
		play: m.pl,
		ending: m.fin,
		characters: m.ch,
		win_text: m.gana || '',
	})),
});

const portrait_of = {};
for (const [key, value] of Object.entries(faces.CARAS)) {
	const sheet = Number(value.match(/caras\/(\d+)\.jpg/)[1]);
	const x = parseFloat(value.match(/\)\s+([\d.]+)%/)[1]);
	const y = parseFloat(value.match(/%\s+([\d.]+)%\//)[1]);
	portrait_of[key] = { sheet, col: Math.round(x / 50), row: y > 50 ? 1 : 0 };
}
const people = {};
for (const [key, value] of Object.entries(characters.CH)) {
	people[key] = { name: value.n || key, role: value.r || '', years: value.y || '' };
}
write('characters.json', { characters: people, portraits: portrait_of });

write('mission_m01.json', {
	id: mission01.id,
	music: mission01.music || '',
	start: mission01.start,
	players: plain(mission01.players),
	intro: plain(mission01.intro),
	outro: plain(mission01.outro),
	lines: plain(mission01.lines),
	facts: plain(mission01.facts),
	lose: plain(mission01.lose),
	principal: plain(mission01.principales),
});

fs.rmSync(CACHE, { recursive: true, force: true });
console.log('data extracted:', fs.readdirSync(OUT).join(', '));
