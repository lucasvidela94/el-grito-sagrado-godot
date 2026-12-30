// Downloads the Spanish Wikipedia articles used to audit the historical data of each mission.
// Output goes to tools/.cache/research/ (ignored by git) with a small index of titles and URLs.
import fs from 'node:fs';
import path from 'node:path';

const CACHE = path.join(import.meta.dirname, '.cache', 'research');
const WIKI = path.join(CACHE, 'wiki');
const UA = { 'user-agent': 'ElGritoSagradoGodotPortResearch/0.1 (https://github.com/lucasvidela94/el-grito-sagrado-godot)' };
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

const TOPICS = {
	m01: ['Motín de San Julián', 'Expedición de Magallanes', 'San Julián (Santa Cruz)'],
	m02: ['Pedro de Mendoza', 'Juan de Garay', 'Querandíes'],
	m03: ['Invasiones inglesas al Río de la Plata', 'Reconquista de Buenos Aires', 'Defensa de Buenos Aires (1807)'],
	mayo: ['Revolución de Mayo', 'Batalla de Suipacha'],
	m04: ['Éxodo Jujeño', 'Batalla de Tucumán'],
	m05: ['Combate de San Lorenzo'],
	m06: ['Guerra gaucha', 'Martín Miguel de Güemes'],
	m07: ['Cruce de los Andes', 'Batalla de Chacabuco'],
	m08: ['Batalla de la Vuelta de Obligado'],
	caseros: ['Batalla de Caseros', 'Pronunciamiento de Urquiza', 'Constitución argentina de 1853'],
	m09: ['Colonización galesa en Argentina'],
	curupayti: ['Batalla de Curupaytí', 'Guerra de la Triple Alianza'],
	m10: ['Conquista del Desierto', 'Zanja de Alsina'],
	m11: ['Francisco Pascasio Moreno', 'Nahuel Huapi'],
	m12: ['Hipólito Yrigoyen', 'Ley Sáenz Peña'],
};

async function getJson(url, tries = 4) {
	for (let attempt = 0; attempt < tries; attempt++) {
		const res = await fetch(url, { headers: UA });
		const text = await res.text();
		try {
			return JSON.parse(text);
		} catch {
			await sleep(2000 * (attempt + 1));
		}
	}
	throw new Error('Wikipedia API failed: ' + url);
}

fs.mkdirSync(WIKI, { recursive: true });
const index = {};
for (const [id, topics] of Object.entries(TOPICS)) {
	index[id] = [];
	for (const topic of topics) {
		await sleep(700);
		const searchUrl = `https://es.wikipedia.org/w/api.php?action=query&list=search&srsearch=${encodeURIComponent(topic)}&srlimit=1&format=json&origin=*`;
		const search = await getJson(searchUrl);
		const hit = search?.query?.search?.[0];
		if (!hit) {
			index[id].push({ topic, error: 'no hit' });
			continue;
		}
		await sleep(700);
		const extractUrl = `https://es.wikipedia.org/w/api.php?action=query&prop=extracts&explaintext=1&redirects=1&format=json&origin=*&titles=${encodeURIComponent(hit.title)}`;
		const extract = await getJson(extractUrl);
		const page = Object.values(extract.query.pages)[0];
		const text = page.extract || '';
		const slug = topic.replace(/[^a-z0-9]+/gi, '_');
		const url = `https://es.wikipedia.org/wiki/${encodeURIComponent(page.title.replace(/ /g, '_'))}`;
		fs.writeFileSync(path.join(WIKI, `${id}__${slug}.txt`), `# ${page.title}\n${url}\n\n${text}`);
		index[id].push({ topic, title: page.title, url, chars: text.length });
	}
}
fs.writeFileSync(path.join(CACHE, 'wiki_index.json'), JSON.stringify(index, null, 1));
for (const [id, list] of Object.entries(index)) {
	console.log(id, list.map(entry => `${entry.topic} -> ${entry.title || entry.error}`).join(' | '));
}
console.log('saved to', WIKI);
