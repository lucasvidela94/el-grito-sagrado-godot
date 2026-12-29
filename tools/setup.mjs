// One-command setup: downloads the public game mirror, extracts data, builds Godot assets and imports the project.
import { execFileSync } from 'node:child_process';
import path from 'node:path';
import fs from 'node:fs';

const ROOT = path.resolve(import.meta.dirname, '..');
const only = new Set(process.argv.slice(2));

function run(label, cmd, args) {
	console.log(`\n== ${label}`);
	execFileSync(cmd, args, { cwd: ROOT, stdio: 'inherit' });
}

const steps = [
	['fetch', 'Fetch web mirror', process.execPath, ['tools/bajar.mjs']],
	['verify', 'Verify mirror', process.execPath, ['tools/verificar.mjs']],
	['data', 'Extract data', process.execPath, ['tools/extract_data.mjs']],
	['assets', 'Prepare Godot assets', process.execPath, ['tools/prepare_assets.mjs']],
];

for (const [key, label, cmd, args] of steps) {
	if (only.size === 0 || only.has(key)) {
		run(label, cmd, args);
	}
}

if (only.size === 0 || only.has('import')) {
	const godot = process.env.GODOT || 'godot';
	const project = path.join(ROOT, 'godot');
	if (!fs.existsSync(path.join(project, 'generated', 'data', 'game_data.json'))) {
		console.error('\nMissing generated data. Run: node tools/setup.mjs');
		process.exit(1);
	}
	try {
		run('Import Godot project', godot, ['--headless', '--path', project, '--import']);
		run('Re-import Godot project (theme fonts settle on first run)', godot, ['--headless', '--path', project, '--import']);
	} catch (error) {
		console.error('\nGodot import failed. Is Godot 4.7+ on PATH? Set GODOT=/path/to/godot if needed.');
		process.exit(1);
	}
	console.log('\nReady. Run: godot --path godot');
}
