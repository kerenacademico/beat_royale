import { cp, mkdir, readFile, readdir, rm, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const buildAssets = join(projectRoot, 'dist', 'assets');
const destination = join(projectRoot, 'mobile_app', 'assets', 'web');
const mobileRuntimeAssets = [
  'audio/tracks/neon_pulse.mp3',
  'images/ui/backgrounds/arena_track_bg.jpg',
  'images/ui/backgrounds/battle_map_ground.jpg',
  'images/ui/backgrounds/lobby_stage_bg.jpg',
  'images/ui/badges/icono12.png',
  'images/ui/wardrobe/acc_headphones.jpg',
  'images/ui/wardrobe/acc_visor_pulse.jpg',
  'images/ui/wardrobe/outfit_cyber_runner.jpg',
  'images/ui/wardrobe/outfit_night_dj.jpg',
  'images/ui/wardrobe/outfit_street_neon.jpg',
];

await rm(destination, { recursive: true, force: true });
await mkdir(join(destination, 'assets'), { recursive: true });
const mobileIndex = join(destination, 'index.html');
await cp(join(projectRoot, 'dist', 'index.html'), mobileIndex);
const indexHtml = await readFile(mobileIndex, 'utf8');
const moduleScript = '<script type="module" crossorigin src="./assets/beat-royale.js"></script>';
if (!indexHtml.includes(moduleScript)) {
  throw new Error('Expected the Vite entry script in dist/index.html');
}
await writeFile(mobileIndex, indexHtml.replace(
  moduleScript,
  '<script defer src="./assets/beat-royale.js"></script>',
));

for (const entry of await readdir(buildAssets, { withFileTypes: true })) {
  if (entry.isFile() && /\.(css|js)$/.test(entry.name)) {
    await cp(join(buildAssets, entry.name), join(destination, 'assets', entry.name));
  }
}

for (const relativePath of mobileRuntimeAssets) {
  const source = join(buildAssets, relativePath);
  const target = join(destination, 'assets', relativePath);
  await mkdir(dirname(target), { recursive: true });
  await cp(source, target);
}

const mobileAvatar = join(projectRoot, 'mobile_assets', 'avatar_base.glb');
const bundledAvatar = join(destination, 'assets', 'models', 'avatar', 'base', 'avatar_base.glb');
await mkdir(dirname(bundledAvatar), { recursive: true });
await cp(mobileAvatar, bundledAvatar);

console.log(`Mobile bundle prepared in ${destination}`);
