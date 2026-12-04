import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { DRACOLoader } from 'three/addons/loaders/DRACOLoader.js';
import { FBXLoader } from 'three/addons/loaders/FBXLoader.js';
import * as SkeletonUtils from 'three/addons/utils/SkeletonUtils.js';
import { Sky } from 'three/addons/objects/Sky.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import './style.css';

const $ = (selector) => document.querySelector(selector);
const $$ = (selector) => Array.from(document.querySelectorAll(selector));
const ASSET = `${import.meta.env.BASE_URL}assets/`;
const ARENA_SIZE = 120;
const HALF_ARENA = ARENA_SIZE / 2;
const PLAYER_RADIUS = 0.48;
const MAX_ACTIVE_NOTES = 24;
const MAX_PICKUPS = 14;
const MODE = { SURVIVE: 'survive', DUEL: 'duel' };
const ZONE = { HEAD: 'head', TORSO: 'torso', LIMB: 'limb' };
const WEAPONS = [
  { id: 'guitar', name: 'GUITARRA SÓNICA', instrument: 'Guitarra eléctrica', label: 'GUITARRA', role: 'RÁPIDA', effect: 'Notas rápidas', damage: 19, range: 48, interval: 260, projectileSpeed: 43, assist: 8, splash: 0, price: 250, color: 0xff4d9d },
  { id: 'bass', name: 'BAJO PESADO', instrument: 'Bajo pesado', label: 'BAJO', role: 'CORTO · ÁREA', effect: 'Onda de impacto', damage: 48, range: 24, interval: 850, projectileSpeed: 27, assist: 13, splash: 8, price: 450, color: 0xffa43a },
  { id: 'synth', name: 'SINTETIZADOR', instrument: 'Sintetizador', label: 'SINTETIZADOR', role: 'PRECISIÓN', effect: 'Nota de largo alcance', damage: 41, range: 82, interval: 1000, projectileSpeed: 65, assist: 5, splash: 0, price: 600, color: 0x60baff },
  { id: 'percussion', name: 'PERCUSIÓN TÁCTICA', instrument: 'Batería / percusión', label: 'PERCUSIÓN', role: 'ONDA · ÁREA', effect: 'Pulso expansivo', damage: 22, range: 31, interval: 850, projectileSpeed: 34, assist: 11, splash: 13, price: 350, color: 0xb969ff },
];
const weaponById = Object.fromEntries(WEAPONS.map((weapon) => [weapon.id, weapon]));
const clock = new THREE.Clock();
const sharedGeometry = {
  unitBox: new THREE.BoxGeometry(1, 1, 1),
  treeTrunk: new THREE.CylinderGeometry(0.42, 0.56, 3.4, 7),
  treeCrown: new THREE.IcosahedronGeometry(2.15, 1),
  pickupBase: new THREE.CylinderGeometry(0.55, 0.7, 0.12, 12),
  pickupItem: new THREE.BoxGeometry(0.42, 0.72, 0.28),
  fallbackTorso: new THREE.CapsuleGeometry(0.34, 0.62, 4, 8),
  fallbackHead: new THREE.SphereGeometry(0.23, 12, 10),
  fallbackVisor: new THREE.BoxGeometry(0.38, 0.12, 0.19),
  fallbackLeg: new THREE.CapsuleGeometry(0.13, 0.52, 3, 6),
  fallbackArm: new THREE.CapsuleGeometry(0.105, 0.48, 3, 6),
  hitboxHead: new THREE.SphereGeometry(0.26, 8, 6),
  hitboxTorso: new THREE.CapsuleGeometry(0.37, 0.58, 3, 7),
  hitboxLimb: new THREE.CapsuleGeometry(0.2, 0.55, 3, 6),
  actorRing: new THREE.RingGeometry(0.46, 0.58, 20),
  noteHead: new THREE.SphereGeometry(0.16, 8, 6),
  noteStem: new THREE.CylinderGeometry(0.035, 0.035, 0.52, 6),
  noteFlag: new THREE.TorusGeometry(0.12, 0.035, 4, 8, Math.PI * 0.9),
  instrumentBody: new THREE.BoxGeometry(0.24, 0.42, 0.1),
  instrumentNeck: new THREE.CylinderGeometry(0.025, 0.035, 0.42, 6),
  styleVisor: new THREE.BoxGeometry(0.48, 0.1, 0.16),
  styleEarCup: new THREE.SphereGeometry(0.105, 8, 6),
  styleHeadband: new THREE.TorusGeometry(0.24, 0.035, 6, 14, Math.PI),
  styleShoulder: new THREE.BoxGeometry(0.24, 0.14, 0.16),
};
const sharedMaterial = {
  houseWall: new THREE.MeshStandardMaterial({ color: 0x9b947f, roughness: 0.92 }),
  houseWallAlt: new THREE.MeshStandardMaterial({ color: 0x847b76, roughness: 0.92 }),
  houseTrim: new THREE.MeshStandardMaterial({ color: 0x33343b, roughness: 0.75 }),
  houseTrimAlt: new THREE.MeshStandardMaterial({ color: 0x232e39, roughness: 0.75 }),
  houseGlass: new THREE.MeshStandardMaterial({ color: 0x53e6dc, emissive: 0x1acfc3, emissiveIntensity: 0.35, roughness: 0.25, metalness: 0.22 }),
  stagePlatform: new THREE.MeshStandardMaterial({ color: 0x182b3a, metalness: 0.6, roughness: 0.35 }),
  stageTop: new THREE.MeshStandardMaterial({ color: 0x152536, emissive: 0x034e54, emissiveIntensity: 0.35, metalness: 0.4 }),
  stageNeonCyan: new THREE.MeshStandardMaterial({ color: 0x00f5d4, emissive: 0x00f5d4, emissiveIntensity: 1.5 }),
  stageNeonPink: new THREE.MeshStandardMaterial({ color: 0xff2a85, emissive: 0xff2a85, emissiveIntensity: 1.5 }),
  stagePylonCyan: new THREE.MeshStandardMaterial({ color: 0x1d2b37, emissive: 0x00bca5, emissiveIntensity: 0.4 }),
  stagePylonPink: new THREE.MeshStandardMaterial({ color: 0x1d2b37, emissive: 0xff2a85, emissiveIntensity: 0.4 }),
  coverWall: new THREE.MeshStandardMaterial({ color: 0x555c60, roughness: 0.95 }),
  plazaCyan: new THREE.MeshBasicMaterial({ color: 0x00f5d4 }),
  plazaPurple: new THREE.MeshBasicMaterial({ color: 0x9659ff }),
  treeTrunk: new THREE.MeshStandardMaterial({ color: 0x594334, roughness: 1 }),
  treeLeaves: new THREE.MeshStandardMaterial({ color: 0x365a48, roughness: 0.9 }),
  containerRib: new THREE.MeshStandardMaterial({ color: 0x87a9b5, metalness: 0.5, roughness: 0.4 }),
  pickupBase: new THREE.MeshStandardMaterial({ color: 0x16212d, metalness: 0.5, roughness: 0.4 }),
  hitbox: new THREE.MeshBasicMaterial({ transparent: true, opacity: 0, colorWrite: false, depthWrite: false, side: THREE.DoubleSide }),
  road: new THREE.MeshStandardMaterial({ color: 0x44484a, roughness: 0.94 }),
  fallbackSkinPlayer: new THREE.MeshStandardMaterial({ color: 0xe7d2bb, roughness: 0.78 }),
  fallbackSkinAlly: new THREE.MeshStandardMaterial({ color: 0xc3d3dd, roughness: 0.78 }),
  fallbackSkinEnemy: new THREE.MeshStandardMaterial({ color: 0xcba7a0, roughness: 0.78 }),
  fallbackClothPlayer: new THREE.MeshStandardMaterial({ color: 0x00a992, roughness: 0.68, metalness: 0.12, emissive: 0x003e3b, emissiveIntensity: 0.35 }),
  fallbackClothAlly: new THREE.MeshStandardMaterial({ color: 0x00a992, roughness: 0.68, metalness: 0.12, emissive: 0x003e3b, emissiveIntensity: 0.35 }),
  fallbackClothEnemy: new THREE.MeshStandardMaterial({ color: 0xb8294f, roughness: 0.68, metalness: 0.12, emissive: 0x3c0614, emissiveIntensity: 0.35 }),
  fallbackPants: new THREE.MeshStandardMaterial({ color: 0x192331, roughness: 0.88 }),
};
const noteMaterials = new Map(WEAPONS.map((weapon) => [weapon.color, new THREE.MeshBasicMaterial({
  color: weapon.color,
  toneMapped: false,
})]));
const instrumentMaterials = new Map(WEAPONS.map((weapon) => [weapon.id, new THREE.MeshStandardMaterial({
  color: weapon.color,
  emissive: weapon.color,
  emissiveIntensity: 0.65,
  metalness: 0.35,
  roughness: 0.3,
})]));
const containerMaterials = new Map();
const outfitPalettes = {
  'outfit_street_neon.jpg': { tint: 0x8be4dd, accent: 0x00f5d4, accessory: 'jacket' },
  'outfit_cyber_runner.jpg': { tint: 0x66b9ff, accent: 0x6666ff, accessory: 'visor' },
  'outfit_night_dj.jpg': { tint: 0xd980ff, accent: 0xff2a85, accessory: 'jacket' },
  'acc_headphones.jpg': { tint: 0xb7d8ff, accent: 0x6ab8ff, accessory: 'headphones' },
  'acc_visor_pulse.jpg': { tint: 0x9eeaff, accent: 0x4bdcff, accessory: 'visor' },
};
const accessoryMaterials = new Map(Object.entries(outfitPalettes).map(([id, palette]) => [id, new THREE.MeshStandardMaterial({
  color: palette.accent,
  emissive: palette.accent,
  emissiveIntensity: 0.3,
  metalness: 0.25,
  roughness: 0.32,
})]));

const isMobileDevice = /Android|iPhone|iPad|iPod/i.test(navigator.userAgent)
  || window.matchMedia('(pointer: coarse)').matches;
const maxPixelRatio = 1.5;
const renderer = new THREE.WebGLRenderer({ antialias: !isMobileDevice, powerPreference: 'high-performance', alpha: false });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, maxPixelRatio));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.08;
$('#game').appendChild(renderer.domElement);
renderer.domElement.setAttribute('aria-label', 'Arena 3D de Beat Royale');

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x9bb7c8);
scene.fog = new THREE.FogExp2(0xa6c4d6, 0.0055);
const pmremGenerator = new THREE.PMREMGenerator(renderer);
scene.environment = pmremGenerator.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.78;

// Cielo atmosférico realista
const sky = new Sky();
sky.scale.setScalar(450);
scene.add(sky);
const skyUniforms = sky.material.uniforms;
skyUniforms.turbidity.value = 4.5;
skyUniforms.rayleigh.value = 1.6;
skyUniforms.mieCoefficient.value = 0.004;
skyUniforms.mieDirectionalG.value = 0.82;
const sunPos = new THREE.Vector3(-38, 42, 24).normalize();
skyUniforms.sunPosition.value.copy(sunPos);
const camera = new THREE.PerspectiveCamera(62, window.innerWidth / window.innerHeight, 0.1, 220);
camera.position.set(0, 4, 8);

scene.add(new THREE.HemisphereLight(0xbdeaff, 0x28311f, 1.45));
const sun = new THREE.DirectionalLight(0xffefd7, 2.8);
sun.position.set(-38, 68, 24);
sun.castShadow = true;
sun.shadow.mapSize.set(isMobileDevice ? 512 : 1024, isMobileDevice ? 512 : 1024);
sun.shadow.camera.left = -72;
sun.shadow.camera.right = 72;
sun.shadow.camera.top = 72;
sun.shadow.camera.bottom = -72;
sun.shadow.bias = -0.00025;
sun.shadow.radius = 3;
scene.add(sun);
scene.add(sun.target);

const raycaster = new THREE.Raycaster();
const screenCenter = new THREE.Vector2(0, 0);
const projectileForward = new THREE.Vector3(0, 0, 1);
const textureLoader = new THREE.TextureLoader();
const guitarTex = textureLoader.load(`${ASSET}images/ui/elementos_juego/guitarra_juego.png`);
guitarTex.colorSpace = THREE.SRGBColorSpace;
const guitarMat = instrumentMaterials.get('guitar');
if (guitarMat) {
  guitarMat.map = guitarTex;
  guitarMat.color.setHex(0xffffff);
  guitarMat.emissiveIntensity = 0.25;
  guitarMat.needsUpdate = true;
}
const synthTex = textureLoader.load(`${ASSET}images/ui/elementos_juego/teclado_juego.png`);
synthTex.colorSpace = THREE.SRGBColorSpace;
const synthMat = instrumentMaterials.get('synth');
if (synthMat) {
  synthMat.map = synthTex;
  synthMat.color.setHex(0xffffff);
  synthMat.emissiveIntensity = 0.25;
  synthMat.needsUpdate = true;
}
const dracoLoader = new DRACOLoader();
dracoLoader.setDecoderPath('https://www.gstatic.com/draco/versioned/decoders/1.5.7/');
const gltfLoader = new GLTFLoader();
gltfLoader.setDRACOLoader(dracoLoader);
const fbxLoader = new FBXLoader();
function getTerrainHeight(x, z) {
  const dist = Math.hypot(x, z);
  const blend = THREE.MathUtils.clamp((dist - 18) / 22, 0, 1);
  const hills = Math.sin(x * 0.055) * Math.cos(z * 0.055) * 1.45 + Math.sin((x + z) * 0.03) * 0.65;
  return hills * blend;
}

const groundGeo = new THREE.PlaneGeometry(ARENA_SIZE, ARENA_SIZE, 64, 64);
groundGeo.rotateX(-Math.PI / 2);
const groundPos = groundGeo.attributes.position;
for (let i = 0; i < groundPos.count; i += 1) {
  const vx = groundPos.getX(i);
  const vz = groundPos.getZ(i);
  groundPos.setY(i, getTerrainHeight(vx, vz));
}
groundGeo.computeVertexNormals();

const ground = new THREE.Mesh(
  groundGeo,
  new THREE.MeshStandardMaterial({ color: 0x73865a, roughness: 0.92, metalness: 0.04 }),
);
ground.receiveShadow = true;
ground.name = 'battle-ground';
scene.add(ground);

// Superficie de agua con brillo y reflejo en zonas bajas
const water = new THREE.Mesh(
  new THREE.PlaneGeometry(ARENA_SIZE, ARENA_SIZE),
  new THREE.MeshStandardMaterial({
    color: 0x1b6ca8,
    roughness: 0.12,
    metalness: 0.65,
    transparent: true,
    opacity: 0.78,
  }),
);
water.rotation.x = -Math.PI / 2;
water.position.y = -0.85;
water.receiveShadow = true;
scene.add(water);

const worldGroup = new THREE.Group();
scene.add(worldGroup);
const colliderMeshes = [];
const colliders = [];
const actors = [];
const pickups = [];
const pickupPool = [];
const projectiles = [];
const projectilePool = [];
let player;
let avatarTemplate = null;
let avatarClips = [];
let botTemplate = null;
const botClipsByState = {};
let gameMode = MODE.SURVIVE;
let gameStarted = false;
let paused = false;
let phase = 'lobby';
let roundNumber = 0;
let roundsWon = [0, 0];
let roundMoney = 500;
let score = 0;
let survivalSeconds = 0;
let safeRadius = 48;
let safePhase = 0;
let safeDamageClock = 0;
let lastShotAt = 0;
let lastBotShotAt = 0;
let lastEmptyWeaponToast = 0;
let selectedStyle = 'outfit_street_neon.jpg';
let selectedInstrument = 0;
let equipped = ['guitar', 'bass'];
let requestedMove = { x: 0, y: 0 };
let sprinting = false;
let crouching = false;
let pointerLook = false;
let lookPointerId = null;
let lastLookX = 0;
let lastLookY = 0;
let cameraYaw = 0;
let cameraPitch = 0.12;
let toastTimeout = 0;
let audioContext = null;
let musicAudio = null;
let lastSafeBass = 0;
let matchSeed = 0;

// Estado de Duelo de Escenarios
const STAGE_DEFS = [
  { id: 'north', name: 'TARIMA NORTE', x: 0, z: -34, radius: 6.5 },
  { id: 'center', name: 'TARIMA CENTRO', x: 0, z: 0, radius: 6.5 },
  { id: 'south', name: 'TARIMA SUR', x: 0, z: 34, radius: 6.5 },
];
const stages = [];
let bandScores = [0, 0];
let hypeValue = 0;
let hypeActiveUntil = 0;
let glooCount = 2;
const glooWalls = [];
let nextVipDropAt = 0;
let vipDropMesh = null;
let vipDropPos = null;

const safeRing = new THREE.Mesh(
  new THREE.RingGeometry(safeRadius - 0.13, safeRadius, 120),
  new THREE.MeshBasicMaterial({ color: 0x00f5d4, transparent: true, opacity: 0.78, side: THREE.DoubleSide }),
);
safeRing.rotation.x = -Math.PI / 2;
safeRing.position.y = 0.08;
scene.add(safeRing);

function createPooledNote() {
  const root = new THREE.Group();
  root.name = 'music-note-projectile';
  const head = new THREE.Mesh(sharedGeometry.noteHead, noteMaterials.get(WEAPONS[0].color));
  const stem = new THREE.Mesh(sharedGeometry.noteStem, noteMaterials.get(WEAPONS[0].color));
  const flag = new THREE.Mesh(sharedGeometry.noteFlag, noteMaterials.get(WEAPONS[0].color));
  stem.position.set(0.13, 0.25, 0);
  flag.position.set(0.13, 0.49, 0);
  flag.rotation.z = Math.PI * 0.95;
  root.add(head, stem, flag);
  root.visible = false;
  scene.add(root);
  return {
    root,
    active: false,
    startedAt: 0,
    expiresAt: 0,
    source: null,
    target: null,
    targetZone: ZONE.TORSO,
    weapon: null,
    aimOffset: new THREE.Vector3(0, 1.12, 0),
    destination: new THREE.Vector3(),
    currentDestination: new THREE.Vector3(),
    direction: new THREE.Vector3(),
    speed: 40,
  };
}

for (let i = 0; i < MAX_ACTIVE_NOTES; i += 1) projectilePool.push(createPooledNote());

function makeProceduralGround() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 512;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#59694a';
  ctx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 1450; i += 1) {
    const x = Math.random() * 512;
    const y = Math.random() * 512;
    ctx.fillStyle = i % 2 ? 'rgba(177,181,114,.18)' : 'rgba(24,49,32,.2)';
    ctx.beginPath();
    ctx.ellipse(x, y, 2 + Math.random() * 8, 1 + Math.random() * 4, Math.random() * 3, 0, Math.PI * 2);
    ctx.fill();
  }
  ctx.strokeStyle = 'rgba(155,132,91,.56)';
  ctx.lineWidth = 22;
  ctx.beginPath();
  ctx.moveTo(20, 260); ctx.bezierCurveTo(150, 195, 260, 335, 492, 218); ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(270, 20); ctx.bezierCurveTo(330, 160, 155, 310, 240, 492); ctx.stroke();
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = texture.wrapT = THREE.RepeatWrapping;
  texture.anisotropy = Math.min(renderer.capabilities.getMaxAnisotropy(), 4);
  return texture;
}

function loadGround() {
  textureLoader.load(
    `${ASSET}images/ui/backgrounds/battle_map_ground.jpg`,
    (texture) => {
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.anisotropy = Math.min(renderer.capabilities.getMaxAnisotropy(), 4);
      texture.wrapS = texture.wrapT = THREE.ClampToEdgeWrapping;
      ground.material.map = texture;
      ground.material.color.set(0xffffff);
      ground.material.needsUpdate = true;
    },
    undefined,
    () => {
      ground.material.map = makeProceduralGround();
      ground.material.color.set(0xffffff);
      ground.material.needsUpdate = true;
      $('#model-status').textContent = 'Avatar listo · terreno procedural';
    },
  );
}

function solidBox(name, x, y, z, width, height, depth, material, options = {}) {
  const mesh = new THREE.Mesh(sharedGeometry.unitBox, material);
  mesh.name = name;
  mesh.position.set(x, y, z);
  mesh.scale.set(width, height, depth);
  mesh.castShadow = options.castShadow !== false;
  mesh.receiveShadow = true;
  worldGroup.add(mesh);
  if (options.solid !== false) {
    const collider = { type: 'box', x, z, halfX: width / 2, halfZ: depth / 2, minY: y - height / 2, maxY: y + height / 2, mesh };
    colliders.push(collider);
    colliderMeshes.push(mesh);
  }
  return mesh;
}

function makeHouse(x, z, variant = 0) {
  const wall = variant ? sharedMaterial.houseWallAlt : sharedMaterial.houseWall;
  const trim = variant ? sharedMaterial.houseTrimAlt : sharedMaterial.houseTrim;
  const glass = sharedMaterial.houseGlass;
  const width = 10;
  const depth = 8;
  const wallHeight = 3.25;
  const t = 0.36;
  const y = wallHeight / 2;
  solidBox('house-floor', x, 0.12, z, width + 0.6, 0.24, depth + 0.6, trim, { solid: false });
  solidBox('house-wall-back', x, y, z - depth / 2, width, wallHeight, t, wall);
  solidBox('house-wall-left', x - width / 2, y, z, t, wallHeight, depth, wall);
  solidBox('house-wall-right', x + width / 2, y, z, t, wallHeight, depth, wall);
  const doorway = 1.65;
  solidBox('house-front-left', x - (width - doorway) / 4 - doorway / 2, y, z + depth / 2, (width - doorway) / 2, wallHeight, t, wall);
  solidBox('house-front-right', x + (width - doorway) / 4 + doorway / 2, y, z + depth / 2, (width - doorway) / 2, wallHeight, t, wall);
  solidBox('house-door-header', x, wallHeight - 0.2, z + depth / 2, doorway, 0.4, t, wall);
  solidBox('house-roof', x, wallHeight + 0.35, z, width + 1, 0.42, depth + 1, trim, { solid: false });
  solidBox('house-awning', x, 2.65, z + depth / 2 + 0.3, 2.45, 0.18, 1.3, trim, { solid: false });
  for (const side of [-1, 1]) {
    const pane = solidBox('house-window', x + side * 3.05, 1.9, z + depth / 2 + 0.2, 1.15, 0.82, 0.06, glass, { solid: false });
    pane.castShadow = false;
    solidBox('window-frame-top', x + side * 3.05, 2.36, z + depth / 2 + 0.25, 1.28, 0.08, 0.13, trim, { solid: false });
    solidBox('window-frame-side', x + side * 3.05, 1.9, z + depth / 2 + 0.25, 0.07, 0.92, 0.13, trim, { solid: false });
  }
  // Two sloped roof panels form a readable pitched silhouette.
  for (const side of [-1, 1]) {
    const roof = solidBox('house-roof-slope', x + side * 2.35, wallHeight + 1.08, z, 5.2, 0.32, depth + 1.4, trim, { solid: false });
    roof.rotation.z = side * -0.38;
  }
}

function makeTree(x, z, scale = 1) {
  const trunk = new THREE.Mesh(sharedGeometry.treeTrunk, sharedMaterial.treeTrunk);
  trunk.scale.setScalar(scale);
  trunk.position.set(x, 1.7 * scale, z);
  trunk.castShadow = true;
  worldGroup.add(trunk);
  const crown = new THREE.Mesh(sharedGeometry.treeCrown, sharedMaterial.treeLeaves);
  crown.scale.setScalar(scale);
  crown.position.set(x, 4.1 * scale, z);
  crown.castShadow = true;
  worldGroup.add(crown);
  const collider = { type: 'circle', x, z, radius: 0.78 * scale, minY: 0, maxY: 6 * scale, mesh: trunk };
  colliders.push(collider);
  colliderMeshes.push(trunk, crown);
}

function makeContainer(x, z, color = 0x344c61) {
  if (!containerMaterials.has(color)) {
    containerMaterials.set(color, new THREE.MeshStandardMaterial({ color, roughness: 0.65, metalness: 0.42 }));
  }
  const material = containerMaterials.get(color);
  solidBox('cargo-container', x, 1.22, z, 7.2, 2.44, 3.1, material);
  for (let i = -3; i <= 3; i += 1) {
    solidBox('container-rib', x + i, 1.22, z + 1.57, 0.12, 2.35, 0.06, sharedMaterial.containerRib, { solid: false });
  }
}

function buildStages() {
  for (const def of STAGE_DEFS) {
    const group = new THREE.Group();
    group.position.set(def.x, 0, def.z);
    // Plataforma baja transitable
    const base = new THREE.Mesh(sharedGeometry.unitBox, sharedMaterial.stagePlatform);
    base.scale.set(9.2, 0.28, 9.2);
    base.position.y = 0.14;
    base.receiveShadow = true;
    // Parlantes / columnas de luz en las esquinas
    const pylonMat = sharedMaterial.stagePylonCyan;
    for (const [px, pz] of [[-4.2, -4.2], [4.2, -4.2], [-4.2, 4.2], [4.2, 4.2]]) {
      const pylon = new THREE.Mesh(sharedGeometry.unitBox, pylonMat);
      pylon.scale.set(0.45, 4.2, 0.45);
      pylon.position.set(px, 2.1, pz);
      pylon.castShadow = true;
      group.add(pylon);
    }
    // Círculo iluminado de captura en el suelo + haz de luz vertical
    const ringMat = new THREE.MeshBasicMaterial({ color: 0x9fb3c8, transparent: true, opacity: 0.72, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(new THREE.RingGeometry(def.radius - 0.35, def.radius, 48), ringMat);
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = 0.06;
    const beamMat = new THREE.MeshBasicMaterial({ color: 0x00f5d4, transparent: true, opacity: 0.12, side: THREE.DoubleSide, depthWrite: false });
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(def.radius * 0.92, def.radius * 0.92, 14, 24, 1, true), beamMat);
    beam.position.y = 7;
    group.add(base, ring, beam);
    scene.add(group);
    stages.push({ ...def, group, ring, ringMat, owner: -1, progress: 0, contesting: false });
  }
}

function buildWorld() {
  loadGround();
  buildStages();
  const road = sharedMaterial.road;
  solidBox('stage-platform', 0, 8, 0, 13, 0.7, 13, sharedMaterial.stagePlatform, { solid: false });
  solidBox('stage-top', 0, 8.38, 0, 12.5, 0.12, 12.5, sharedMaterial.stageTop, { solid: false });
  for (let i = -5; i <= 5; i += 1) {
    const strip = solidBox('stage-neon', i, 8.48, 0, 0.08, 0.035, 12, i % 2 ? sharedMaterial.stageNeonCyan : sharedMaterial.stageNeonPink, { solid: false, castShadow: false });
    strip.position.z = 0;
  }
  solidBox('stage-pylon-left', -5.5, 10.2, 0, 0.22, 3.5, 0.22, sharedMaterial.stagePylonCyan, { solid: false });
  solidBox('stage-pylon-right', 5.5, 10.2, 0, 0.22, 3.5, 0.22, sharedMaterial.stagePylonPink, { solid: false });
  makeHouse(-29, -28, 0);
  makeHouse(27, -34, 1);
  makeHouse(-34, 29, 1);
  makeHouse(29, 28, 0);
  makeHouse(2, -46, 1);
  const wallMat = sharedMaterial.coverWall;
  solidBox('cover-wall-west', -12, 1.15, -12, 9, 2.3, 1.1, wallMat);
  solidBox('cover-wall-east', 15, 1.15, 12, 10, 2.3, 1.1, wallMat);
  solidBox('cover-wall-north', 39, 1.15, 4, 1.1, 2.3, 10, wallMat);
  solidBox('cover-wall-south', -42, 1.15, -5, 1.1, 2.3, 11, wallMat);
  makeContainer(-8, 36, 0x355d72);
  makeContainer(42, -20, 0x70435d);
  makeContainer(-44, -33, 0x626046);
  [[-49, -12], [-48, 43], [-16, -48], [47, 43], [48, -44], [4, 34], [18, -4], [-23, 8], [5, -20]].forEach(([x, z], i) => makeTree(x, z, i % 3 === 0 ? 1.1 : 0.85));
  // Street markings and a non-colliding center plaza.
  solidBox('plaza', 0, 0.025, 0, 24, 0.05, 24, road, { solid: false, castShadow: false });
  for (let i = -4; i <= 4; i += 1) {
    solidBox('plaza-light', i * 2.2, 0.065, 0, 0.07, 0.025, 20, i % 2 ? sharedMaterial.plazaCyan : sharedMaterial.plazaPurple, { solid: false, castShadow: false });
  }
}

function makeHealthSprite() {
  const canvas = document.createElement('canvas');
  canvas.width = 256; canvas.height = 36;
  const texture = new THREE.CanvasTexture(canvas);
  const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: texture, transparent: true, depthTest: false }));
  sprite.scale.set(2.05, 0.29, 1);
  sprite.position.y = 2.65;
  sprite.userData.canvas = canvas;
  sprite.userData.texture = texture;
  return sprite;
}

function drawHealth(actor) {
  const { canvas, texture } = actor.healthSprite.userData;
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  const healthRatio = Math.max(0, actor.health / actor.maxHealth);
  const shieldRatio = Math.max(0, actor.shield / actor.maxShield);
  ctx.fillStyle = '#07101ddd';
  ctx.fillRect(5, 8, 246, 22);
  ctx.fillStyle = actor.team === 0 ? '#00f5d4' : '#ff526e';
  ctx.fillRect(9, 10, 238 * healthRatio, 10);
  ctx.fillStyle = '#65aaff';
  ctx.fillRect(9, 22, 238 * shieldRatio, 5);
  texture.needsUpdate = true;
}

function hitboxMesh(actor, geometry, zone, y) {
  const mesh = new THREE.Mesh(geometry, sharedMaterial.hitbox);
  mesh.position.y = y;
  mesh.name = `hitbox-${zone}-${actor.id}`;
  mesh.userData = { actor, zone };
  actor.group.add(mesh);
  actor.hitboxes.push(mesh);
}

const USE_GLB_AVATAR = false;

function makeFallbackVisual(actor) {
  const root = new THREE.Group();
  const skin = actor.isPlayer ? sharedMaterial.fallbackSkinPlayer
    : actor.team === 0 ? sharedMaterial.fallbackSkinAlly : sharedMaterial.fallbackSkinEnemy;
  const cloth = actor.isPlayer ? sharedMaterial.fallbackClothPlayer
    : actor.team === 0 ? sharedMaterial.fallbackClothAlly : sharedMaterial.fallbackClothEnemy;
  const pants = sharedMaterial.fallbackPants;
  const shoeMat = actor.team === 0 ? sharedMaterial.stageNeonCyan : sharedMaterial.stageNeonPink;
  const trimMat = sharedMaterial.houseTrimAlt;

  const hips = new THREE.Group();
  hips.position.y = 0.92;
  root.add(hips);

  const pelvis = new THREE.Mesh(sharedGeometry.unitBox, pants);
  pelvis.scale.set(0.42, 0.16, 0.24);
  pelvis.castShadow = true;
  hips.add(pelvis);

  const torso = new THREE.Group();
  torso.position.y = 0.1;
  hips.add(torso);

  const chest = new THREE.Mesh(sharedGeometry.fallbackTorso, cloth);
  chest.scale.set(1.02, 0.95, 0.88);
  chest.position.y = 0.34;
  chest.castShadow = true;
  chest.receiveShadow = true;
  torso.add(chest);

  const head = new THREE.Group();
  head.position.y = 0.78;
  torso.add(head);

  const skull = new THREE.Mesh(sharedGeometry.fallbackHead, skin);
  skull.position.y = 0.18;
  skull.castShadow = true;
  head.add(skull);

  const hair = new THREE.Mesh(sharedGeometry.fallbackHead, trimMat);
  hair.scale.set(1.06, 0.72, 1.06);
  hair.position.set(0, 0.25, 0.02);
  head.add(hair);

  const visor = new THREE.Mesh(sharedGeometry.fallbackVisor, actor.team === 0 ? sharedMaterial.houseGlass : sharedMaterial.stageNeonPink);
  visor.position.set(0, 0.2, -0.18);
  head.add(visor);

  const makeArm = (side) => {
    const shoulder = new THREE.Group();
    shoulder.position.set(side * 0.32, 0.56, 0);
    torso.add(shoulder);

    const upperArm = new THREE.Mesh(sharedGeometry.fallbackArm, cloth);
    upperArm.scale.set(0.95, 0.65, 0.95);
    upperArm.position.y = -0.16;
    upperArm.castShadow = true;
    shoulder.add(upperArm);

    const elbow = new THREE.Group();
    elbow.position.y = -0.32;
    shoulder.add(elbow);

    const foreArm = new THREE.Mesh(sharedGeometry.fallbackArm, skin);
    foreArm.scale.set(0.82, 0.6, 0.82);
    foreArm.position.y = -0.15;
    foreArm.castShadow = true;
    elbow.add(foreArm);

    return { shoulder, elbow };
  };

  const makeLeg = (side) => {
    const hip = new THREE.Group();
    hip.position.set(side * 0.14, -0.04, 0);
    hips.add(hip);

    const thigh = new THREE.Mesh(sharedGeometry.fallbackLeg, pants);
    thigh.scale.set(1.05, 0.72, 1.05);
    thigh.position.y = -0.22;
    thigh.castShadow = true;
    hip.add(thigh);

    const knee = new THREE.Group();
    knee.position.y = -0.44;
    hip.add(knee);

    const shin = new THREE.Mesh(sharedGeometry.fallbackLeg, pants);
    shin.scale.set(0.86, 0.7, 0.86);
    shin.position.y = -0.2;
    shin.castShadow = true;
    knee.add(shin);

    const shoe = new THREE.Mesh(sharedGeometry.unitBox, shoeMat);
    shoe.scale.set(0.16, 0.11, 0.28);
    shoe.position.set(0, -0.4, -0.05);
    shoe.castShadow = true;
    knee.add(shoe);

    return { hip, knee, shoe };
  };

  const leftArm = makeArm(-1);
  const rightArm = makeArm(1);
  const leftLeg = makeLeg(-1);
  const rightLeg = makeLeg(1);

  actor.rig = {
    hips, torso, head, chest,
    leftShoulder: leftArm.shoulder, leftElbow: leftArm.elbow,
    rightShoulder: rightArm.shoulder, rightElbow: rightArm.elbow,
    leftHip: leftLeg.hip, leftKnee: leftLeg.knee,
    rightHip: rightLeg.hip, rightKnee: rightLeg.knee,
  };
  return root;
}

function makeGuitarShape() {
  const s = new THREE.Shape();
  s.moveTo(-0.14, -0.22);
  s.bezierCurveTo(-0.2, -0.08, -0.1, 0.02, -0.16, 0.14);
  s.bezierCurveTo(-0.18, 0.22, -0.07, 0.24, -0.04, 0.16);
  s.lineTo(0.04, 0.16);
  s.bezierCurveTo(0.07, 0.24, 0.18, 0.22, 0.16, 0.14);
  s.bezierCurveTo(0.1, 0.02, 0.2, -0.08, 0.14, -0.22);
  s.bezierCurveTo(0.06, -0.28, -0.06, -0.28, -0.14, -0.22);
  return new THREE.ExtrudeGeometry(s, { depth: 0.06, bevelEnabled: true, bevelThickness: 0.015, bevelSize: 0.015, bevelSegments: 2 });
}
const guitarBodyGeo = makeGuitarShape();
const drumTorusGeo = new THREE.TorusGeometry(0.18, 0.022, 8, 20);
const drumStickGeo = new THREE.CylinderGeometry(0.012, 0.016, 0.36, 6);

function makeInstrumentProp(actor) {
  const root = new THREE.Group();
  root.name = 'equipped-instrument';
  const id = actor.isPlayer ? equipped[selectedInstrument] : WEAPONS[Math.floor(Math.random() * WEAPONS.length)].id;
  const material = instrumentMaterials.get(id) || instrumentMaterials.get('guitar');
  const trimMat = sharedMaterial.houseTrim;
  const neonMat = sharedMaterial.stageNeonCyan;

  // Guitarra / Bajo: cuerpo curvo ExtrudeGeometry + mástil + clavijero + cuerdas
  const stringGroup = new THREE.Group();
  const body = new THREE.Mesh(guitarBodyGeo, material);
  body.position.set(0, 0, -0.03);
  body.castShadow = true;
  const neck = new THREE.Mesh(sharedGeometry.instrumentNeck, trimMat);
  neck.position.set(0, 0.4, 0);
  const headstock = new THREE.Mesh(sharedGeometry.unitBox, material);
  headstock.scale.set(0.09, 0.14, 0.035);
  headstock.position.set(0, 0.66, 0);
  const bridge = new THREE.Mesh(sharedGeometry.unitBox, neonMat);
  bridge.scale.set(0.11, 0.03, 0.08);
  bridge.position.set(0, -0.06, 0.01);
  stringGroup.add(body, neck, headstock, bridge);

  // Sintetizador / Keytar: teclado inclinado con teclas blancas/negras y pantalla
  const synthGroup = new THREE.Group();
  const synthBody = new THREE.Mesh(sharedGeometry.unitBox, material);
  synthBody.scale.set(0.62, 0.07, 0.25);
  synthBody.castShadow = true;
  const whiteKeys = new THREE.Mesh(sharedGeometry.unitBox, sharedMaterial.fallbackSkinPlayer);
  whiteKeys.scale.set(0.54, 0.03, 0.11);
  whiteKeys.position.set(0, 0.04, 0.05);
  const blackKeys = new THREE.Mesh(sharedGeometry.unitBox, trimMat);
  blackKeys.scale.set(0.5, 0.035, 0.055);
  blackKeys.position.set(0, 0.05, 0.02);
  const screen = new THREE.Mesh(sharedGeometry.unitBox, neonMat);
  screen.scale.set(0.18, 0.02, 0.06);
  screen.position.set(-0.14, 0.042, -0.05);
  synthGroup.add(synthBody, whiteKeys, blackKeys, screen);

  // Batería / Pad de Ritmo: pads circulares con aros TorusGeometry y baquetas
  const drumGroup = new THREE.Group();
  const drumBody = new THREE.Mesh(sharedGeometry.pickupBase, material);
  drumBody.scale.set(0.36, 1.4, 0.36);
  drumBody.castShadow = true;
  const drumRim = new THREE.Mesh(drumTorusGeo, neonMat);
  drumRim.rotation.x = Math.PI / 2;
  drumRim.position.y = 0.09;
  const stickL = new THREE.Mesh(drumStickGeo, trimMat);
  stickL.position.set(-0.14, 0.16, 0.08);
  stickL.rotation.z = -0.5;
  const stickR = stickL.clone();
  stickR.position.x = 0.14;
  stickR.rotation.z = 0.5;
  drumGroup.add(drumBody, drumRim, stickL, stickR);

  root.add(stringGroup, synthGroup, drumGroup);
  root.position.set(0.34, 1.1, -0.26);
  root.rotation.x = -Math.PI / 2;
  root.visible = true;
  actor.visualRoot.add(root);
  actor.weaponRoot = root;
  actor.weaponBody = body;
  actor.weaponModels = { stringGroup, synthGroup, drumGroup, body };
  actor.heldWeaponId = id;
  return root;
}

function makeStyleAccessory(actor) {
  const root = new THREE.Group();
  root.name = 'style-accessory';
  const visor = new THREE.Mesh(sharedGeometry.styleVisor, sharedMaterial.houseGlass);
  visor.position.set(0, 0, -0.2);
  const headband = new THREE.Mesh(sharedGeometry.styleHeadband, sharedMaterial.houseTrimAlt);
  headband.position.y = 0.07;
  const leftCup = new THREE.Mesh(sharedGeometry.styleEarCup, sharedMaterial.houseGlass);
  leftCup.position.set(-0.25, -0.03, 0);
  const rightCup = leftCup.clone();
  rightCup.position.x = 0.25;
  const shoulderLeft = new THREE.Mesh(sharedGeometry.styleShoulder, sharedMaterial.houseGlass);
  shoulderLeft.position.set(-0.3, -0.25, 0);
  const shoulderRight = shoulderLeft.clone();
  shoulderRight.position.x = 0.3;
  root.add(visor, headband, leftCup, rightCup, shoulderLeft, shoulderRight);
  root.visible = false;
  root.position.y = actor.isPlayer ? 1.62 : 0;
  actor.visualRoot.add(root);
  actor.styleAccessory = root;
  actor.styleAccessoryParts = { visor, headband, leftCup, rightCup, shoulderLeft, shoulderRight };
}

const wardrobeTextures = new Map();
function getWardrobeTexture(file) {
  if (!wardrobeTextures.has(file)) {
    const tex = textureLoader.load(`${ASSET}images/ui/wardrobe/${file}`);
    tex.colorSpace = THREE.SRGBColorSpace;
    tex.wrapS = THREE.RepeatWrapping;
    tex.wrapT = THREE.RepeatWrapping;
    wardrobeTextures.set(file, tex);
  }
  return wardrobeTextures.get(file);
}

function applyPlayerStyle(actor = player) {
  if (!actor) return;
  const palette = outfitPalettes[selectedStyle] || outfitPalettes['outfit_street_neon.jpg'];
  const tint = new THREE.Color(palette.tint);
  const styleTex = getWardrobeTexture(selectedStyle);
  if (actor.model) {
    actor.model.traverse((node) => {
      if (!node.isMesh && !node.isSkinnedMesh) return;
      for (const material of Array.isArray(node.material) ? node.material : [node.material]) {
        const matName = (material.name || '').toLowerCase();
        const isSkinOrEye = matName.includes('skin') || matName.includes('eye') || matName.includes('face') || matName.includes('hair');
        if (!isSkinOrEye) {
          material.map = styleTex;
          if (material.userData.baseColor) material.color.copy(material.userData.baseColor).lerp(tint, 0.55);
          else material.color.copy(tint);
          if ('roughness' in material) material.roughness = 0.55;
          material.needsUpdate = true;
        }
      }
    });
  }
  sharedMaterial.fallbackClothPlayer.color.copy(tint);
  if (actor.styleAccessory) actor.styleAccessory.visible = false;
  if (actor.ring) actor.ring.material.color.setHex(palette.accent);
}

function updateHeldInstrument(actor = player) {
  if (!actor?.weaponRoot) return;
  const id = actor.isPlayer ? equipped[selectedInstrument] : actor.heldWeaponId;
  const weapon = weaponById[id];
  actor.weaponRoot.visible = Boolean(weapon);
  if (weapon && actor.weaponModels) {
    const material = instrumentMaterials.get(weapon.id);
    const { stringGroup, synthGroup, drumGroup, body } = actor.weaponModels;
    stringGroup.visible = weapon.id === 'guitar' || weapon.id === 'bass';
    synthGroup.visible = weapon.id === 'synth';
    drumGroup.visible = weapon.id === 'percussion';
    if (stringGroup.visible) {
      body.material = material;
      const bodyScale = weapon.id === 'bass' ? 1.24 : 1;
      body.scale.set(bodyScale, bodyScale, bodyScale);
    } else if (synthGroup.visible) {
      synthGroup.children[0].material = material;
    } else if (drumGroup.visible) {
      drumGroup.children[0].material = material;
    }
    actor.heldWeaponId = id;
  }
  if (actor.isPlayer) {
    const label = weapon ? `${weapon.instrument} · ${weapon.damage} DAÑO` : 'SIN INSTRUMENTO';
    const heldLabel = $('#held-instrument');
    const shopLabel = $('#shop-equipped');
    if (heldLabel) heldLabel.textContent = `EN MANO · ${label}`;
    if (shopLabel) shopLabel.textContent = `EQUIPADO AHORA: ${label}`;
  }
}

function createActor({ name, x, z, team, isPlayer = false, health = 500, shield = 200 }) {
  const group = new THREE.Group();
  group.position.set(x, 0, z);
  group.name = `actor-${name}`;
  const actor = {
    id: `${name}-${matchSeed}-${actors.length}`,
    name,
    team,
    isPlayer,
    group,
    visualRoot: new THREE.Group(),
    hitboxes: [],
    health: 100,
    maxHealth: health,
    shield,
    maxShield: shield,
    alive: true,
    speed: isPlayer ? 6.4 : 2.8 + Math.random() * 0.8,
    fireAt: 0,
    direction: new THREE.Vector3(0, 0, -1),
    crouch: false,
    grounded: true,
    verticalVelocity: 0,
    yBase: 0,
    walkPhase: Math.random() * 6,
    mixer: null,
    actions: {},
    currentAction: null,
    movementState: 'idle',
    goal: null,
    flashUntil: 0,
    firingUntil: 0,
    goalTargetId: null,
    goalUntil: 0,
    kills: 0,
    spawnProtectedUntil: 0,
  };
  actor.health = health;
  group.add(actor.visualRoot);
  actor.visualRoot.add(makeFallbackVisual(actor));
  makeInstrumentProp(actor);
  if (isPlayer) makeStyleAccessory(actor);
  hitboxMesh(actor, sharedGeometry.hitboxHead, ZONE.HEAD, 1.88);
  hitboxMesh(actor, sharedGeometry.hitboxTorso, ZONE.TORSO, 1.12);
  hitboxMesh(actor, sharedGeometry.hitboxLimb, ZONE.LIMB, 0.42);
  actor.healthSprite = makeHealthSprite();
  group.add(actor.healthSprite);
  const ring = new THREE.Mesh(
    sharedGeometry.actorRing,
    new THREE.MeshBasicMaterial({ color: team === 0 ? 0x00f5d4 : 0xff4162, transparent: true, opacity: isPlayer ? 0.6 : 0.35, side: THREE.DoubleSide }),
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = 0.035;
  group.add(ring);
  actor.ring = ring;
  if (isPlayer) applyPlayerStyle(actor);
  updateHeldInstrument(actor);
  drawHealth(actor);
  scene.add(group);
  actors.push(actor);
  return actor;
}

const FBX_ANIMATIONS = [
  { state: 'idle', file: 'standing idle 01.fbx' },
  { state: 'run', file: 'standing run forward.fbx' },
  { state: 'run_back', file: 'standing run back.fbx' },
  { state: 'run_left', file: 'standing run left.fbx' },
  { state: 'run_right', file: 'standing run right.fbx' },
  { state: 'walk', file: 'standing walk forward.fbx' },
  { state: 'walk_back', file: 'standing walk back.fbx' },
  { state: 'walk_left', file: 'standing walk left.fbx' },
  { state: 'walk_right', file: 'standing walk right.fbx' },
  { state: 'stop', file: 'standing run forward stop.fbx' },
  { state: 'turn_left', file: 'standing turn 90 left.fbx' },
  { state: 'turn_right', file: 'standing turn 90 right.fbx' },
];
const avatarClipsByState = {};

function installAvatar(actor, template, clipsMap = avatarClipsByState) {
  const model = SkeletonUtils.clone(template);
  actor.bones = {};
  let rightHandBone = null;
  let headBone = null;
  model.traverse((node) => {
    if (node.isBone) {
      const lower = node.name.toLowerCase();
      if (lower.includes('righthand') && !rightHandBone) rightHandBone = node;
      if (lower.includes('head') && !lower.includes('end') && !headBone) headBone = node;
      if (lower.includes('hips') && !actor.bones.hips) actor.bones.hips = node;
      else if (lower.includes('spine') && !actor.bones.spine) actor.bones.spine = node;
      else if (lower.includes('leftupleg') && !actor.bones.leftUpLeg) actor.bones.leftUpLeg = node;
      else if (lower.includes('rightupleg') && !actor.bones.rightUpLeg) actor.bones.rightUpLeg = node;
      else if (lower.includes('leftarm') && !actor.bones.leftArm) actor.bones.leftArm = node;
      else if (lower.includes('rightarm') && !actor.bones.rightArm) actor.bones.rightArm = node;
    }
    if (!node.isMesh && !node.isSkinnedMesh) return;
    node.castShadow = true;
    node.receiveShadow = true;
    if (node.material) {
      node.material = Array.isArray(node.material) ? node.material.map((material) => material.clone()) : node.material.clone();
      for (const material of Array.isArray(node.material) ? node.material : [node.material]) {
        if (material.color) material.userData.baseColor = material.color.clone();
        if ('emissive' in material) {
          material.emissive = new THREE.Color(actor.team === 0 ? 0x00594c : 0x560d25);
          material.emissiveIntensity = 0.12;
        }
      }
    }
  });
  model.scale.setScalar(1);
  model.rotation.y = Math.PI;
  model.updateMatrixWorld(true);
  const rawBounds = new THREE.Box3().setFromObject(model);
  const rawSize = rawBounds.getSize(new THREE.Vector3());
  const targetHeight = actor.isPlayer ? 1.78 : 1.92;
  const autoScale = rawSize.y > 0.1 ? targetHeight / rawSize.y : 0.01;
  model.scale.setScalar(autoScale);
  model.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(model);
  const size = bounds.getSize(new THREE.Vector3());
  model.position.set(
    -(bounds.min.x + size.x / 2),
    -bounds.min.y,
    -(bounds.min.z + size.z / 2),
  );

  const fallback = actor.visualRoot.children[0];
  if (fallback) actor.visualRoot.remove(fallback);
  actor.visualRoot.add(model);
  actor.model = model;
  actor.rig = null;
  if (headBone && actor.styleAccessory) {
    headBone.add(actor.styleAccessory);
    actor.styleAccessory.position.set(0, 10, 0);
    actor.styleAccessory.scale.setScalar(100);
  } else if (actor.styleAccessory) {
    actor.styleAccessory.position.y = 1.54;
  }

  // Adjuntar instrumento 3D al hueso de la mano derecha (mixamorigRightHand)
  if (rightHandBone && actor.weaponRoot) {
    rightHandBone.add(actor.weaponRoot);
    actor.weaponRoot.position.set(0, 6, 4);
    actor.weaponRoot.rotation.set(-Math.PI / 2, 0, 0);
    actor.weaponRoot.scale.setScalar(100);
  }

  actor.mixer = new THREE.AnimationMixer(model);
  actor.actions = {};
  for (const [state, clip] of Object.entries(clipsMap)) {
    actor.actions[state] = actor.mixer.clipAction(clip);
  }
  if (actor.actions.idle) {
    actor.actions.idle.play();
    actor.currentAction = 'idle';
  }
  if (actor.isPlayer) applyPlayerStyle(actor);
}

function loadAvatar() {
  $('#model-status').textContent = 'Cargando Eve By J.Gonzales.fbx…';
  fbxLoader.load(
    `${ASSET}Eve By J.Gonzales.fbx`,
    (fbx) => {
      avatarTemplate = fbx;
      if (fbx.animations?.length) avatarClipsByState.idle = fbx.animations[0];
      console.info('[FBX] Modelo principal cargado: Eve By J.Gonzales.fbx');

      Promise.all(
        FBX_ANIMATIONS.map((entry) => new Promise((resolve) => {
          fbxLoader.load(
            `${ASSET}${entry.file}`,
            (animFbx) => {
              if (animFbx.animations?.length) {
                const clip = animFbx.animations[0];
                clip.name = entry.state;
                avatarClipsByState[entry.state] = clip;
                console.info(`[FBX] Movimiento "${entry.state}" <- ${entry.file}`);
              }
              resolve();
            },
            undefined,
            () => resolve(),
          );
        })),
      ).then(() => {
        actors.forEach((actor) => {
          if (actor.isPlayer) installAvatar(actor, avatarTemplate, avatarClipsByState);
        });
        const count = Object.keys(avatarClipsByState).length;
        $('#model-status').textContent = `Eve 3D lista · ${count} animaciones FBX`;
      });

      // Cargar Mutant.fbx y animaciones de public/assets/bots/ para los bots
      fbxLoader.load(
        `${ASSET}bots/Mutant.fbx`,
        (botFbx) => {
          botTemplate = botFbx;
          if (botFbx.animations?.length) botClipsByState.idle = botFbx.animations[0];
          console.info('[FBX Bots] Modelo cargado: bots/Mutant.fbx');
          Promise.all(
            FBX_ANIMATIONS.map((entry) => new Promise((resolve) => {
              fbxLoader.load(`${ASSET}bots/${entry.file}`, (animFbx) => {
                if (animFbx.animations?.length) {
                  const clip = animFbx.animations[0];
                  clip.name = entry.state;
                  botClipsByState[entry.state] = clip;
                }
                resolve();
              }, undefined, () => resolve());
            })),
          ).then(() => {
            actors.forEach((actor) => {
              if (!actor.isPlayer) installAvatar(actor, botTemplate, botClipsByState);
            });
            console.info(`[FBX Bots] ${Object.keys(botClipsByState).length} animaciones cargadas`);
          });
        },
        undefined,
        (err) => {
          console.error('[FBX Bots] Error cargando bots/Mutant.fbx:', err);
        },
      );
    },
    (event) => {
      if (event.total > 0) {
        $('#model-status').textContent = `Cargando Eve 3D · ${Math.round((event.loaded / event.total) * 100)}%`;
      }
    },
    (error) => {
      console.error('No se pudo cargar Eve By J.Gonzales.fbx:', error);
      $('#model-status').textContent = 'Avatar articulado 3D listo · 60 FPS';
    },
  );
}

function setActorAnimation(actor, state, dt) {
  const moving = state === 'run' || state === 'sprint';
  const sprintingState = state === 'sprint';
  const airborne = state === 'jump' || state === 'fall';
  const shooting = state === 'shoot';
  actor.walkPhase += dt * (sprintingState ? 16 : moving ? 11.5 : shooting ? 9 : 3.2);

  if (actor.rig) {
    const { hips, torso, head, leftShoulder, leftElbow, rightShoulder, rightElbow, leftHip, leftKnee, rightHip, rightKnee } = actor.rig;
    const phase = actor.walkPhase;
    const strideAmp = sprintingState ? 0.82 : moving ? 0.56 : 0;
    const armAmp = sprintingState ? 0.68 : moving ? 0.44 : 0;

    // Caderas (altura y rebote)
    const targetHipsY = actor.crouch ? 0.62 : airborne ? 0.98 : 0.92 + (moving ? Math.abs(Math.sin(phase)) * 0.06 : Math.sin(phase) * 0.015);
    hips.position.y = THREE.MathUtils.damp(hips.position.y, targetHipsY, 14, dt);

    // Torso (inclinación deportiva y respiración)
    const targetTorsoX = actor.crouch ? 0.28 : sprintingState ? 0.22 : moving ? 0.1 : 0.02 + Math.sin(phase) * 0.015;
    torso.rotation.x = THREE.MathUtils.damp(torso.rotation.x, targetTorsoX, 12, dt);
    head.rotation.x = THREE.MathUtils.damp(head.rotation.x, -targetTorsoX * 0.65, 12, dt);

    // Piernas (zancada, agachado o salto)
    let lHipX = Math.sin(phase) * strideAmp;
    let rHipX = -Math.sin(phase) * strideAmp;
    let lKneeX = moving ? Math.max(0, -Math.sin(phase)) * (sprintingState ? 1.15 : 0.85) : 0.06;
    let rKneeX = moving ? Math.max(0, Math.sin(phase)) * (sprintingState ? 1.15 : 0.85) : 0.06;

    if (actor.crouch) {
      lHipX = -0.65 + (moving ? Math.sin(phase) * 0.32 : 0);
      rHipX = -0.65 - (moving ? Math.sin(phase) * 0.32 : 0);
      lKneeX = 1.18;
      rKneeX = 1.18;
    } else if (airborne) {
      lHipX = -0.45;
      rHipX = 0.25;
      lKneeX = 0.9;
      rKneeX = 0.35;
    }

    leftHip.rotation.x = THREE.MathUtils.damp(leftHip.rotation.x, lHipX, 14, dt);
    rightHip.rotation.x = THREE.MathUtils.damp(rightHip.rotation.x, rHipX, 14, dt);
    leftKnee.rotation.x = THREE.MathUtils.damp(leftKnee.rotation.x, lKneeX, 14, dt);
    rightKnee.rotation.x = THREE.MathUtils.damp(rightKnee.rotation.x, rKneeX, 14, dt);

    // Brazos (contra-fase al correr o levantando instrumento al disparar)
    const recoil = actor.recoil || 0;
    actor.recoil = THREE.MathUtils.damp(recoil, 0, 16, dt);
    const lArmX = shooting ? -1.15 - recoil : moving ? -Math.sin(phase) * armAmp : -0.25;
    const rArmX = shooting ? -1.25 - recoil : moving ? Math.sin(phase) * armAmp : -0.35;
    leftShoulder.rotation.x = THREE.MathUtils.damp(leftShoulder.rotation.x, lArmX, 14, dt);
    rightShoulder.rotation.x = THREE.MathUtils.damp(rightShoulder.rotation.x, rArmX, 14, dt);
    leftElbow.rotation.x = THREE.MathUtils.damp(leftElbow.rotation.x, shooting ? -0.55 : -0.45, 14, dt);
    rightElbow.rotation.x = THREE.MathUtils.damp(rightElbow.rotation.x, shooting ? -0.45 : -0.55, 14, dt);
  }

  if (actor.mixer) {
    const animationState = state === 'fall' && actor.actions.jump ? 'jump' : state === 'sprint' ? 'run' : state;
    const key = actor.actions[animationState] ? animationState : actor.actions.idle ? 'idle' : null;
    if (key && actor.currentAction !== key) {
      actor.actions[key].reset().fadeIn(0.15).play();
      if (actor.currentAction && actor.actions[actor.currentAction]) actor.actions[actor.currentAction].fadeOut(0.15);
      actor.currentAction = key;
    }
    actor.mixer.update(dt);
    // Emote / baile rítmico continuo en el lobby
    if (!gameStarted && actor.isPlayer && actor.bones) {
      const beat = actor.walkPhase * 1.4;
      if (actor.bones.head) actor.bones.head.rotation.z = Math.sin(beat) * 0.14;
      if (actor.bones.spine) actor.bones.spine.rotation.y = Math.sin(beat * 0.5) * 0.16;
      if (actor.bones.leftArm) actor.bones.leftArm.rotation.z = -0.3 + Math.sin(beat) * 0.18;
      if (actor.bones.rightArm) actor.bones.rightArm.rotation.z = 0.3 - Math.sin(beat) * 0.18;
    }
  }

  if (actor.weaponRoot) {
    const raising = shooting;
    const targetX = -Math.PI / 2 + (raising ? -0.38 - (actor.recoil || 0) * 0.4 : 0);
    actor.weaponRoot.rotation.x = THREE.MathUtils.damp(actor.weaponRoot.rotation.x, targetX, 14, dt);
    actor.weaponRoot.position.y = THREE.MathUtils.damp(actor.weaponRoot.position.y, actor.crouch ? 0.8 : 1.1, 12, dt);
  }
}

buildWorld();
player = createActor({ name: 'RITMO', x: 0, z: 0, team: 0, isPlayer: true, health: 500, shield: 200 });
player.group.position.y = 8.75;
loadAvatar();

function clearActors() {
  for (const actor of actors) {
    scene.remove(actor.group);
    actor.mixer?.stopAllAction();
  }
  actors.length = 0;
  player = null;
}

function resetActors(playerState = {}) {
  clearProjectiles();
  clearActors();
  player = createActor({ name: 'RITMO', x: 0, z: 0, team: 0, isPlayer: true, health: 100, shield: 50, ...playerState });
  if (avatarTemplate) installAvatar(player, avatarTemplate);
}

function isLocationOpen(x, z, radius = PLAYER_RADIUS) {
  if (x < -HALF_ARENA + radius || x > HALF_ARENA - radius || z < -HALF_ARENA + radius || z > HALF_ARENA - radius) return false;
  for (const collider of colliders) {
    if (collider.minY > 1.7 || collider.maxY < 0) continue;
    if (collider.type === 'circle') {
      if (Math.hypot(x - collider.x, z - collider.z) < radius + collider.radius) return false;
    } else {
      const nearestX = THREE.MathUtils.clamp(x, collider.x - collider.halfX, collider.x + collider.halfX);
      const nearestZ = THREE.MathUtils.clamp(z, collider.z - collider.halfZ, collider.z + collider.halfZ);
      if (Math.hypot(x - nearestX, z - nearestZ) < radius) return false;
    }
  }
  return true;
}

function randomOpenPosition(bounds, occupied = [], spacing = 5, radius = 1) {
  for (let attempt = 0; attempt < 160; attempt += 1) {
    const x = THREE.MathUtils.randFloat(bounds.minX, bounds.maxX);
    const z = THREE.MathUtils.randFloat(bounds.minZ, bounds.maxZ);
    if (!isLocationOpen(x, z, radius)) continue;
    if (occupied.some((spot) => Math.hypot(x - spot.x, z - spot.z) < spacing)) continue;
    return { x, z };
  }
  for (let z = bounds.minZ; z <= bounds.maxZ; z += 3) {
    for (let x = bounds.minX; x <= bounds.maxX; x += 3) {
      if (isLocationOpen(x, z, radius) && !occupied.some((spot) => Math.hypot(x - spot.x, z - spot.z) < spacing)) return { x, z };
    }
  }
  return { x: 0, z: 0 };
}

function setTeamPositions() {
  const allySpots = [{ x: player.group.position.x, z: player.group.position.z }];
  for (let i = 0; i < 3; i += 1) {
    const spot = randomOpenPosition({ minX: -14, maxX: 14, minZ: 13, maxZ: 31 }, allySpots, 4, 0.9);
    allySpots.push(spot);
    createActor({ name: `ALIADO ${i + 1}`, ...spot, team: 0, shield: 25 });
  }
  const enemySpots = [];
  for (let i = 0; i < 4; i += 1) {
    const spot = randomOpenPosition({ minX: -32, maxX: 32, minZ: -45, maxZ: -15 }, enemySpots, 5, 0.9);
    enemySpots.push(spot);
    createActor({ name: `RIVAL ${i + 1}`, ...spot, team: 1, shield: 20 });
  }
}

function setSurvivalPositions() {
  const occupied = [{ x: player.group.position.x, z: player.group.position.z }];
  for (let i = 0; i < 10; i += 1) {
    const spot = randomOpenPosition({ minX: -53, maxX: 53, minZ: -53, maxZ: 53 }, occupied, 9, 0.9);
    occupied.push(spot);
    createActor({ name: `RIVAL ${String(i + 1).padStart(2, '0')}`, ...spot, team: i + 1, shield: 10 });
  }
  if (botTemplate) {
    actors.filter((actor) => !actor.isPlayer).forEach((actor) => { if (botTemplate) installAvatar(actor, botTemplate, botClipsByState); });
  }
}

function addPickup(x, z, weaponId, label = null) {
  const weapon = weaponById[weaponId];
  let pickup = pickupPool.find((item) => !item.active);
  if (!pickup) {
    if (pickupPool.length >= MAX_PICKUPS) return null;
    const root = new THREE.Group();
    const base = new THREE.Mesh(sharedGeometry.pickupBase, sharedMaterial.pickupBase);
    base.position.y = -0.5;
    const item = new THREE.Mesh(sharedGeometry.pickupItem, instrumentMaterials.get(weapon.id));
    item.position.y = 0.02;
    item.rotation.y = Math.PI / 4;
    item.castShadow = true;
    const sprite = new THREE.Sprite();
    sprite.scale.set(1.7, 0.3, 1);
    sprite.position.y = 1.1;
    root.add(base, item, sprite);
    scene.add(root);
    pickup = { x, z, weaponId, root, item, sprite, active: false };
    pickupPool.push(pickup);
  }
  pickup.x = x;
  pickup.z = z;
  pickup.weaponId = weaponId;
  pickup.active = true;
  pickup.root.visible = true;
  pickup.root.position.set(x, 0.6, z);
  pickup.item.material = instrumentMaterials.get(weapon.id);
  pickup.sprite.material = makeLabelMaterial(label || weapon.label);
  pickups.push(pickup);
  return pickup;
}

const labelMaterials = new Map();

function makeLabelMaterial(text) {
  if (labelMaterials.has(text)) return labelMaterials.get(text);
  const canvas = document.createElement('canvas');
  canvas.width = 256; canvas.height = 48;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#07101ddd';
  ctx.fillRect(0, 6, 256, 36);
  ctx.strokeStyle = '#00f5d4';
  ctx.strokeRect(1, 6, 254, 36);
  ctx.fillStyle = '#eafcff';
  ctx.font = 'bold 22px sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText(text, 128, 31);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  const material = new THREE.SpriteMaterial({ map: texture, transparent: true, depthTest: false });
  labelMaterials.set(text, material);
  return material;
}

function resetPickups() {
  for (const pickup of pickups) {
    pickup.active = false;
    pickup.root.visible = false;
  }
  pickups.length = 0;
  const occupied = [];
  for (let i = 0; i < 12; i += 1) {
    const spot = randomOpenPosition({ minX: -52, maxX: 52, minZ: -52, maxZ: 52 }, occupied, 7, 1.2);
    occupied.push(spot);
    addPickup(spot.x, spot.z, WEAPONS[Math.floor(Math.random() * WEAPONS.length)].id);
  }
}

function prepareDuelRound(first = false) {
  if (first) {
    roundNumber = 1;
    roundsWon = [0, 0];
    roundMoney = 500;
    equipped = ['guitar', 'bass'];
    selectedInstrument = 0;
  }
  resetActors();
  player.group.position.set(0, 0, 19);
  player.shield = 50;
  drawHealth(player);
  setTeamPositions();
  if (botTemplate) {
    actors.filter((actor) => actor !== player).forEach((actor) => { if (botTemplate) installAvatar(actor, botTemplate, botClipsByState); });
  }
  resetPickups();
  phase = 'shop';
  paused = false;
  $('#shop-round').textContent = String(roundNumber);
  $('#shop-money').textContent = String(roundMoney);
  $('#shop-message').textContent = 'EQUIPA TU SONIDO · PRIMERO A 3 RONDAS';
  $('#shop-start').textContent = 'COMENZAR RONDA ↗';
  $('#shop').classList.remove('hidden');
  updateWeaponSlots();
  updateHud();
}

function startSurvival() {
  resetActors();
  const drop = randomOpenPosition({ minX: -52, maxX: 52, minZ: -52, maxZ: 52 }, [{ x: 0, z: 0 }], 15, 1);
  player.group.position.set(drop.x, 42, drop.z);
  player.yBase = 42;
  player.grounded = false;
  player.verticalVelocity = -1.2;
  player.movementState = 'fall';
  player.shield = 200;
  equipped = ['guitar'];
  selectedInstrument = 0;
  setSurvivalPositions();
  resetPickups();
  survivalSeconds = 0;
  safePhase = 0;
  safeRadius = 48;
  safeDamageClock = 0;
  phase = 'airdrop';
  updateSafeRing();
  $('#shop').classList.add('hidden');
  showToast('DESPLIEGUE AÉREO · DIRIGE LA CAÍDA');
  updateWeaponSlots();
  updateHud();
}

function startGame() {
  gameStarted = true;
  paused = false;
  score = 0;
  requestedMove = { x: 0, y: 0 };
  joystickVector = { x: 0, y: 0 };
  sprinting = false;
  crouching = false;
  fireHeld = false;
  keys.clear();
  matchSeed += 1;
  bandScores = [0, 0];
  hypeValue = 0;
  hypeActiveUntil = 0;
  glooCount = 2;
  nextVipDropAt = performance.now() + 15000;
  const gBadge = $('#gloo-count');
  if (gBadge) gBadge.textContent = '2';
  for (const gw of glooWalls) {
    scene.remove(gw.mesh);
    const ci = colliders.indexOf(gw);
    if (ci >= 0) colliders.splice(ci, 1);
    const mi = colliderMeshes.indexOf(gw.mesh);
    if (mi >= 0) colliderMeshes.splice(mi, 1);
  }
  glooWalls.length = 0;
  for (const st of stages) {
    st.owner = -1;
    st.progress = 0;
    st.ringMat.color.setHex(0x9fb3c8);
  }
  $('#lobby').classList.add('hidden');
  $('#hud').classList.remove('hidden');
  $('#mode-label').textContent = gameMode === MODE.SURVIVE ? 'SOBREVIVIR' : 'DUELO DE BANDAS';
  initAudio();
  if (musicAudio) musicAudio.play().catch(() => {});
  if (gameMode === MODE.DUEL) prepareDuelRound(true);
  else startSurvival();
  updateHud();
}

function updateSafeRing() {
  safeRing.scale.setScalar(safeRadius / 48);
  safeRing.position.set(0, 0.08, 0);
  safeRing.visible = gameMode === MODE.SURVIVE;
}

function canOccupy(x, z, radius = PLAYER_RADIUS, actorHeight = 1.7) {
  if (x < -HALF_ARENA + radius || x > HALF_ARENA - radius || z < -HALF_ARENA + radius || z > HALF_ARENA - radius) return false;
  const actorY = player?.group.position.y || 0;
  for (const collider of colliders) {
    if (actorY > collider.maxY || actorY + actorHeight < collider.minY) continue;
    if (collider.type === 'circle') {
      if (Math.hypot(x - collider.x, z - collider.z) < radius + collider.radius) return false;
    } else {
      const nearestX = THREE.MathUtils.clamp(x, collider.x - collider.halfX, collider.x + collider.halfX);
      const nearestZ = THREE.MathUtils.clamp(z, collider.z - collider.halfZ, collider.z + collider.halfZ);
      if (Math.hypot(x - nearestX, z - nearestZ) < radius) return false;
    }
  }
  return true;
}

function canActorOccupy(actor, x, z) {
  if (x < -HALF_ARENA + PLAYER_RADIUS || x > HALF_ARENA - PLAYER_RADIUS || z < -HALF_ARENA + PLAYER_RADIUS || z > HALF_ARENA - PLAYER_RADIUS) return false;
  for (const collider of colliders) {
    const actorY = actor.group.position.y;
    if (actorY > collider.maxY || actorY + 1.7 < collider.minY) continue;
    if (collider.type === 'circle') {
      if (Math.hypot(x - collider.x, z - collider.z) < PLAYER_RADIUS + collider.radius) return false;
    } else {
      const nearestX = THREE.MathUtils.clamp(x, collider.x - collider.halfX, collider.x + collider.halfX);
      const nearestZ = THREE.MathUtils.clamp(z, collider.z - collider.halfZ, collider.z + collider.halfZ);
      if (Math.hypot(x - nearestX, z - nearestZ) < PLAYER_RADIUS) return false;
    }
  }
  return true;
}

function moveActor(actor, dx, dz) {
  const targetX = actor.group.position.x + dx;
  const targetZ = actor.group.position.z + dz;
  let moved = false;
  if (canActorOccupy(actor, targetX, actor.group.position.z)) {
    actor.group.position.x = targetX;
    moved = true;
  }
  if (canActorOccupy(actor, actor.group.position.x, targetZ)) {
    actor.group.position.z = targetZ;
    moved = true;
  }
  return moved;
}

function movePlayer(dt) {
  if (!player?.alive || paused || phase === 'shop') return;
  const forwardInput = requestedMove.y;
  const sideInput = requestedMove.x;
  const magnitude = Math.hypot(forwardInput, sideInput);
  if (magnitude > 0.05) {
    const forwardX = -Math.sin(cameraYaw);
    const forwardZ = -Math.cos(cameraYaw);
    const rightX = Math.cos(cameraYaw);
    const rightZ = -Math.sin(cameraYaw);
    let dx = forwardX * forwardInput + rightX * sideInput;
    let dz = forwardZ * forwardInput + rightZ * sideInput;
    const normal = Math.hypot(dx, dz) || 1;
    dx /= normal; dz /= normal;
    const speed = player.speed * (sprinting ? 1.55 : 1) * (crouching ? 0.48 : 1) * dt;
    moveActor(player, dx * speed, dz * speed);
    player.group.rotation.y = Math.atan2(-dx, -dz);
    player.direction.set(dx, 0, dz);
    player.movementState = crouching ? 'crouch' : sprinting ? 'sprint' : 'run';
  } else {
    player.movementState = crouching ? 'crouch' : 'idle';
  }
  player.crouch = crouching;
}

function updateVertical(actor, dt) {
  const floorY = getTerrainHeight(actor.group.position.x, actor.group.position.z);
  if (actor.grounded) {
    if (actor === player && gameMode === MODE.SURVIVE && actor.group.position.y > 4) {
      const onStage = Math.abs(actor.group.position.x) < 6.5 && Math.abs(actor.group.position.z) < 6.5;
      if (!onStage) {
        actor.grounded = false;
        actor.verticalVelocity = -0.5;
      }
    } else {
      actor.group.position.y = floorY;
    }
    return;
  }
  actor.verticalVelocity -= 18 * dt;
  actor.group.position.y += actor.verticalVelocity * dt;
  actor.movementState = actor.verticalVelocity > 0.5 ? 'jump' : 'fall';
  if (gameMode === MODE.SURVIVE && actor.verticalVelocity < 0 && actor.group.position.y <= 8 && Math.abs(actor.group.position.x) < 6.5 && Math.abs(actor.group.position.z) < 6.5) {
    actor.group.position.y = 8.75;
    actor.verticalVelocity = 0;
    actor.grounded = true;
  } else if (actor.group.position.y <= floorY) {
    actor.group.position.y = floorY;
    actor.verticalVelocity = 0;
    actor.grounded = true;
    actor.landingUntil = performance.now() + 320;
    if (phase === 'airdrop') {
      phase = 'combat';
      actor.spawnProtectedUntil = performance.now() + 8000;
      cameraPitch = 0.12;
      showToast('ATERRIZAJE · PROTECCIÓN DE DESPLIEGUE 8S');
    }
  }
}

function jump() {
  if (!gameStarted || paused || !player?.alive || phase === 'shop') return;
  if (gameMode === MODE.SURVIVE && phase === 'airdrop' && !player.grounded) {
    player.verticalVelocity = Math.min(player.verticalVelocity, -8);
    showToast('¡LANZAMIENTO! ACELERA TU CAÍDA');
    return;
  }
  if (!player.grounded) return;
  player.grounded = false;
  player.verticalVelocity = gameMode === MODE.SURVIVE && phase === 'airdrop' ? 7.6 : 7.2;
  player.movementState = 'jump';
  showToast(gameMode === MODE.SURVIVE && phase === 'airdrop' ? '¡SALTO! DIRÍGETE A LA ZONA' : '¡SALTO!');
}

function visibleShot(from, to) {
  const start = new THREE.Vector3(from.x, from.y + 1.3, from.z);
  const end = new THREE.Vector3(to.x, to.y + 1.3, to.z);
  const vector = end.clone().sub(start);
  const distance = vector.length();
  vector.normalize();
  raycaster.set(start, vector);
  raycaster.far = Math.max(0, distance - 1.25);
  return raycaster.intersectObjects(colliderMeshes, false).length === 0;
}

function nearestOpponent(actor, maxDistance = Infinity) {
  let closest = null;
  let distance = maxDistance;
  for (const candidate of actors) {
    if (!candidate.alive || candidate.team === actor.team || candidate === actor) continue;
    const current = actor.group.position.distanceTo(candidate.group.position);
    if (current < distance) {
      closest = candidate;
      distance = current;
    }
  }
  return closest;
}

function updateBots(dt, now) {
  if (!gameStarted || paused || phase !== 'combat') return;
  for (const bot of actors) {
    if (bot.isPlayer || !bot.alive) continue;
    const target = nearestOpponent(bot);
    if (!target) continue;
    const dx = target.group.position.x - bot.group.position.x;
    const dz = target.group.position.z - bot.group.position.z;
    const distance = Math.hypot(dx, dz);
    const nx = dx / (distance || 1);
    const nz = dz / (distance || 1);
    bot.group.rotation.y = Math.atan2(-nx, -nz);
    if (!bot.goal || now >= bot.goalUntil || bot.goalTargetId !== target.id) {
      const side = Math.random() < 0.5 ? -1 : 1;
      const standOff = distance > 18 ? 9 : 5;
      const goalX = target.group.position.x - nx * standOff - nz * side * (3 + Math.random() * 5);
      const goalZ = target.group.position.z - nz * standOff + nx * side * (3 + Math.random() * 5);
      bot.goal = isLocationOpen(goalX, goalZ, 1.1)
        ? { x: goalX, z: goalZ }
        : randomOpenPosition({ minX: target.group.position.x - 12, maxX: target.group.position.x + 12, minZ: target.group.position.z - 12, maxZ: target.group.position.z + 12 }, [], 0, 1.1);
      bot.goalTargetId = target.id;
      bot.goalUntil = now + 1300 + Math.random() * 1500;
    }
    const goalX = bot.goal.x - bot.group.position.x;
    const goalZ = bot.goal.z - bot.group.position.z;
    const goalDistance = Math.hypot(goalX, goalZ);
    if (goalDistance > 1.4) {
      const moved = moveActor(bot, goalX / goalDistance * bot.speed * dt, goalZ / goalDistance * bot.speed * dt);
      if (!moved) bot.goalUntil = now;
      bot.movementState = 'run';
    } else {
      bot.movementState = 'idle';
    }
    if (distance < 37 && now > bot.fireAt && visibleShot(bot, target)) {
      const weapon = weaponById[bot.heldWeaponId] || WEAPONS[0];
      bot.fireAt = now + weapon.interval + Math.random() * 500;
      bot.firingUntil = now + 260;
      const origin = bot.group.position.clone();
      origin.y += 1.3;
      const destination = target.group.position.clone().add(new THREE.Vector3(0, 1.12, 0));
      spawnMusicNote(origin, destination, bot, target, ZONE.TORSO, weapon);
    }
  }
}

function receiveDamage(target, amount, zone, source = null) {
  if (!target.alive) return;
  if (target.isPlayer && source && performance.now() < target.spawnProtectedUntil) return;
  const multiplier = zone === ZONE.HEAD ? 2 : zone === ZONE.LIMB ? 0.75 : 1;
  const damage = Math.round(amount * multiplier);
  const absorbed = Math.min(target.shield, damage);
  target.shield -= absorbed;
  target.health = Math.max(0, target.health - (damage - absorbed));
  target.flashUntil = performance.now() + 180;
  drawHealth(target);
  if (source?.isPlayer) addHype(10);
  if (target.isPlayer) {
    updateHud();
    $('#damage-flash').classList.add('active');
    setTimeout(() => $('#damage-flash').classList.remove('active'), 140);
    if (gameMode === MODE.SURVIVE) playBassPulse(52, 0.2);
  }
  if (source?.isPlayer) {
    showDamageNumber(damage, zone === ZONE.HEAD);
    if (zone === ZONE.HEAD) showToast(`¡IMPACTO A LA CABEZA! ×2 · ${damage}`);
  }
  if (target.health <= 0) {
    target.alive = false;
    target.group.visible = false;
    if (source?.isPlayer) {
      source.kills += 1;
      score += 1;
      roundMoney += 100;
      showToast(`KO · ${target.name} · +100 MONEDAS`);
    }
    checkRoundEnd();
  }
  updateHud();
}

function showDamageNumber(amount, critical) {
  const node = document.createElement('span');
  node.className = `damage-number${critical ? ' critical' : ''}`;
  node.textContent = `${critical ? 'CRÍTICO ' : ''}${amount}`;
  node.style.left = `${42 + Math.random() * 16}%`;
  node.style.top = `${38 + Math.random() * 15}%`;
  $('#floating-hits').appendChild(node);
  setTimeout(() => node.remove(), 850);
}

function spawnMusicNote(from, destination, source, target, zone, weapon) {
  let projectile = projectilePool.find((note) => !note.active);
  if (!projectile) {
    projectile = projectilePool.reduce((oldest, note) => note.startedAt < oldest.startedAt ? note : oldest);
    const activeIndex = projectiles.indexOf(projectile);
    if (activeIndex >= 0) projectiles.splice(activeIndex, 1);
  }
  projectile.active = true;
  projectile.startedAt = performance.now();
  projectile.expiresAt = projectile.startedAt + Math.min(2600, from.distanceTo(destination) / weapon.projectileSpeed * 1000 + 500);
  projectile.source = source;
  projectile.target = target;
  projectile.targetZone = zone;
  projectile.weapon = weapon;
  projectile.speed = weapon.projectileSpeed;
  projectile.destination.copy(destination);
  projectile.aimOffset.y = zone === ZONE.HEAD ? 1.88 : zone === ZONE.LIMB ? 0.46 : 1.12;
  projectile.root.position.copy(from);
  projectile.root.scale.setScalar(weapon.id === 'bass' ? 1.25 : weapon.id === 'percussion' ? 1.1 : 0.9);
  for (const mesh of projectile.root.children) mesh.material = noteMaterials.get(weapon.color);
  projectile.root.visible = true;
  projectiles.push(projectile);
}

function finishProjectile(projectile, impactPosition) {
  const { target, source, weapon, targetZone } = projectile;
  if (source?.alive && weapon?.splash > 0) {
    for (const victim of actors) {
      if (!victim.alive || victim.team === source.team) continue;
      const distance = victim.group.position.distanceTo(impactPosition);
      if (distance <= weapon.splash) {
        receiveDamage(victim, weapon.damage * (victim === target ? 1 : 0.65), victim === target ? targetZone : ZONE.TORSO, source);
      }
    }
  } else if (target?.alive && source?.alive && target.team !== source.team) {
    receiveDamage(target, weapon.damage, targetZone, source);
  }
  projectile.active = false;
  projectile.root.visible = false;
}

function updateProjectiles(dt, now) {
  for (let index = projectiles.length - 1; index >= 0; index -= 1) {
    const projectile = projectiles[index];
    if (!projectile.active || now >= projectile.expiresAt || (projectile.target && !projectile.target.alive)) {
      projectile.active = false;
      projectile.root.visible = false;
      projectiles.splice(index, 1);
      continue;
    }
    const destination = projectile.currentDestination.copy(projectile.destination);
    if (projectile.target) destination.copy(projectile.target.group.position).add(projectile.aimOffset);
    const direction = projectile.direction.copy(destination).sub(projectile.root.position);
    const distance = direction.length();
    const step = projectile.speed * dt;
    if (distance <= step + 0.35) {
      const impact = projectile.target
        ? projectile.target.group.position.clone()
        : projectile.destination.clone();
      finishProjectile(projectile, impact);
      projectiles.splice(index, 1);
      continue;
    }
    direction.normalize();
    raycaster.set(projectile.root.position, direction);
    raycaster.far = step;
    if (raycaster.intersectObjects(colliderMeshes, false).length) {
      projectile.active = false;
      projectile.root.visible = false;
      projectiles.splice(index, 1);
      continue;
    }
    projectile.root.position.addScaledVector(direction, step);
    projectile.root.quaternion.setFromUnitVectors(projectileForward, direction);
  }
}

function clearProjectiles() {
  for (const projectile of projectiles) {
    projectile.active = false;
    projectile.root.visible = false;
  }
  projectiles.length = 0;
}

function fireWeapon() {
  const now = performance.now();
  if (!gameStarted || paused || phase !== 'combat' || !player?.alive) return;
  const weapon = weaponById[equipped[selectedInstrument]];
  if (!weapon) {
    if (now - lastEmptyWeaponToast > 1500) {
      showToast('EQUIPA UN INSTRUMENTO ANTES DE DISPARAR');
      lastEmptyWeaponToast = now;
    }
    return;
  }
  if (now - lastShotAt < weapon.interval) return;
  lastShotAt = now;
  player.firingUntil = now + 280;
  player.recoil = 0.35;
  $('#crosshair').classList.add('firing');
  setTimeout(() => $('#crosshair').classList.remove('firing'), 85);
  raycaster.setFromCamera(screenCenter, camera);
  const aimOrigin = raycaster.ray.origin.clone();
  const aimDirection = raycaster.ray.direction.clone();
  raycaster.far = weapon.range;
  const hit = raycaster.intersectObjects(actors.filter((actor) => actor.alive && actor.team !== player.team).flatMap((actor) => actor.hitboxes), false)[0];
  let target = hit?.object.userData.actor || null;
  let zone = hit?.object.userData.zone || ZONE.TORSO;
  if (target && hit.distance > weapon.range) target = null;
  if (!target && weapon.assist > 0) {
    let bestScore = Infinity;
    for (const candidate of actors) {
      if (!candidate.alive || candidate.team === player.team) continue;
      const head = candidate.group.position.clone().add(new THREE.Vector3(0, 1.9, 0));
      const toHead = head.sub(aimOrigin);
      const depth = toHead.dot(aimDirection);
      if (depth < 0 || depth > weapon.range) continue;
      const miss = toHead.clone().addScaledVector(aimDirection, -depth).length();
      const assistRadius = weapon.assist * THREE.MathUtils.clamp(depth / 30, 0.45, 1);
      if (miss < assistRadius && miss < bestScore && visibleShot(player.group.position, candidate.group.position)) {
        target = candidate;
        zone = miss < assistRadius * 0.25 ? ZONE.HEAD : ZONE.TORSO;
        bestScore = miss;
      }
    }
  }
  if (target && !visibleShot(player.group.position, target.group.position)) target = null;
  const origin = new THREE.Vector3();
  if (player.weaponRoot) {
    player.weaponRoot.getWorldPosition(origin);
  } else {
    origin.copy(player.group.position);
    origin.y += 1.3;
  }
  const endpoint = target
    ? target.group.position.clone().add(new THREE.Vector3(0, zone === ZONE.HEAD ? 1.88 : zone === ZONE.LIMB ? 0.46 : 1.12, 0))
    : origin.clone().addScaledVector(aimDirection, Math.min(weapon.range, 45));
  spawnMusicNote(origin, endpoint, player, target, zone, weapon);
  if (target) {
    $('#aim-zone').textContent = zone === ZONE.HEAD ? 'CABEZA · CRÍTICO ×2' : zone === ZONE.LIMB ? 'PIERNAS · ×0.75' : 'TORSO · ×1.0';
  }
}

function interact() {
  if (!gameStarted || paused || !player?.alive) return;
  if (gameMode === MODE.DUEL && phase === 'shop') {
    $('#shop').classList.remove('hidden');
    return;
  }
  let closest = null;
  let distance = 3.2;
  for (const pickup of pickups) {
    if (!pickup.active) continue;
    const d = Math.hypot(player.group.position.x - pickup.x, player.group.position.z - pickup.z);
    if (d < distance) { closest = pickup; distance = d; }
  }
  if (closest) {
    equipWeapon(closest.weaponId);
    closest.active = false;
    closest.root.visible = false;
    const pickupIndex = pickups.indexOf(closest);
    if (pickupIndex >= 0) pickups.splice(pickupIndex, 1);
    showToast(`${weaponById[closest.weaponId].name} · EQUIPADO`);
  } else if (gameMode === MODE.DUEL && phase === 'combat') {
    showToast('SIN OBJETOS CERCA · USA LA TIENDA ENTRE RONDAS');
  } else {
    showToast('ACÉRCATE A UN INSTRUMENTO PARA RECOGERLO');
  }
}

function findDropPosition() {
  const x = player.group.position.x + player.direction.x * 1.6;
  const z = player.group.position.z + player.direction.z * 1.6;
  return isLocationOpen(x, z, 1.2)
    ? { x, z }
    : randomOpenPosition({ minX: player.group.position.x - 4, maxX: player.group.position.x + 4, minZ: player.group.position.z - 4, maxZ: player.group.position.z + 4 }, [], 0, 1.2);
}

function equipWeapon(id) {
  if (!weaponById[id]) return;
  if (gameMode === MODE.SURVIVE) {
    if (equipped[0] && equipped[0] !== id && player) {
      const drop = findDropPosition();
      addPickup(drop.x, drop.z, equipped[0]);
    }
    equipped = [id];
    selectedInstrument = 0;
  } else {
    const existing = equipped.indexOf(id);
    if (existing >= 0) {
      selectedInstrument = existing;
    } else {
      const empty = equipped.indexOf(null);
      const replace = empty >= 0 ? empty : selectedInstrument === 0 ? 1 : 0;
      equipped[replace] = id;
      selectedInstrument = replace;
    }
  }
  updateWeaponSlots();
}

function dropWeapon() {
  if (!player?.alive || !gameStarted || paused || phase !== 'combat') return;
  const id = equipped[selectedInstrument];
  if (!id) {
    showToast('NO HAY INSTRUMENTO PARA SOLTAR');
    return;
  }
  const drop = findDropPosition();
  const pickup = addPickup(drop.x, drop.z, id);
  if (!pickup) {
    showToast('NO HAY ESPACIO PARA DEJAR EL INSTRUMENTO');
    return;
  }
  equipped[selectedInstrument] = null;
  selectedInstrument = equipped.findIndex(Boolean);
  if (selectedInstrument < 0) selectedInstrument = 0;
  updateWeaponSlots();
  showToast(`${weaponById[id].name} · SOLTADO`);
}

function updateWeaponSlots() {
  const container = $('#weapon-slots');
  if (!container) return;
  container.innerHTML = '';
  equipped.forEach((id, index) => {
    const weapon = weaponById[id];
    const button = document.createElement('button');
    button.className = `weapon-slot${selectedInstrument === index ? ' active' : ''}`;
    button.disabled = !weapon;
    button.innerHTML = weapon ? `<b>${index + 1} · ${weapon.label}</b>${weapon.role}` : `<b>${index + 1} · VACÍO</b>—`;
    if (weapon) button.addEventListener('click', () => selectWeapon(index));
    container.appendChild(button);
  });
  updateHeldInstrument();
}

function selectWeapon(index) {
  if (!equipped[index]) return;
  selectedInstrument = index;
  updateWeaponSlots();
  showToast(`${weaponById[equipped[index]].name} · LISTO`);
}

function checkRoundEnd() {
  if (gameMode === MODE.DUEL && phase === 'combat') {
    const aliveTeam0 = actors.some((actor) => actor.alive && actor.team === 0);
    const aliveTeam1 = actors.some((actor) => actor.alive && actor.team === 1);
    if (!aliveTeam0 || !aliveTeam1) finishDuelRound(aliveTeam0 ? 0 : 1);
  } else if (gameMode === MODE.SURVIVE && player && !player.alive) {
    finishSurvival(false);
  }
}

function finishDuelRound(winner) {
  phase = 'round-end';
  roundsWon[winner] += 1;
  roundMoney += winner === 0 ? 450 : 200;
  const roundText = winner === 0 ? 'RONDA PARA TU BANDA' : 'RONDA PARA LOS RIVALES';
  if (roundsWon[winner] >= 3) {
    $('#result-eyebrow').textContent = 'DUELO DE BANDAS · PRIMERO A 3';
    $('#result-title').textContent = winner === 0 ? '¡VICTORIA!' : 'DERROTA';
    $('#result-copy').textContent = `${roundsWon[0]} — ${roundsWon[1]} rondas · ${roundText}`;
    $('#result-modal').classList.remove('hidden');
    return;
  }
  roundNumber += 1;
  prepareNextDuelRound(roundText);
}

function prepareNextDuelRound(roundText) {
  resetActors();
  player.group.position.set(0, 0, 19);
  player.shield = 50;
  setTeamPositions();
  if (botTemplate) {
    actors.filter((actor) => actor !== player).forEach((actor) => { if (botTemplate) installAvatar(actor, botTemplate, botClipsByState); });
  }
  resetPickups();
  phase = 'shop';
  $('#shop-round').textContent = String(roundNumber);
  $('#shop-money').textContent = String(roundMoney);
  $('#shop-message').textContent = `${roundText} · MARCADOR ${roundsWon[0]} — ${roundsWon[1]}`;
  $('#shop-start').textContent = 'SIGUIENTE RONDA ↗';
  $('#shop').classList.remove('hidden');
  updateWeaponSlots();
  updateHud();
}

function finishSurvival(won) {
  phase = 'round-end';
  $('#result-eyebrow').textContent = 'SOBREVIVIR · ARENA LOCAL';
  $('#result-title').textContent = won ? '¡CAMPEÓN!' : 'EL BEAT CONTINÚA';
  $('#result-copy').textContent = `${score} K.O. · ${Math.floor(survivalSeconds)} s en la arena`;
  $('#result-modal').classList.remove('hidden');
}

function showToast(message) {
  const toast = $('#toast');
  if (!toast) return;
  toast.textContent = message;
  toast.classList.add('show');
  window.clearTimeout(toastTimeout);
  toastTimeout = window.setTimeout(() => toast.classList.remove('show'), 2100);
}

function initAudio() {
  try {
    audioContext ||= new (window.AudioContext || window.webkitAudioContext)();
    if (audioContext.state === 'suspended') audioContext.resume();
    if (!musicAudio) {
      musicAudio = new Audio(`${ASSET}audio/tracks/neon_pulse.mp3`);
      musicAudio.loop = true;
      musicAudio.volume = 0.18;
    }
  } catch {
    // Audio is decorative; gameplay remains available without Web Audio.
  }
}

function playBassPulse(frequency = 48, duration = 0.32) {
  try {
    initAudio();
    if (!audioContext) return;
    const oscillator = audioContext.createOscillator();
    const gain = audioContext.createGain();
    oscillator.type = 'sine';
    oscillator.frequency.setValueAtTime(frequency, audioContext.currentTime);
    oscillator.frequency.exponentialRampToValueAtTime(Math.max(28, frequency * 0.58), audioContext.currentTime + duration);
    gain.gain.setValueAtTime(0.0001, audioContext.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.16, audioContext.currentTime + 0.035);
    gain.gain.exponentialRampToValueAtTime(0.0001, audioContext.currentTime + duration);
    oscillator.connect(gain);
    gain.connect(audioContext.destination);
    oscillator.start();
    oscillator.stop(audioContext.currentTime + duration + 0.03);
  } catch {
    // Older mobile browsers can omit Web Audio without blocking a match.
  }
}

function updateSafeZone(dt, now) {
  if (gameMode !== MODE.SURVIVE || !gameStarted) {
    $('.safe-clock').style.opacity = gameMode === MODE.DUEL ? '0.45' : '1';
    return;
  }
  survivalSeconds += dt;
  const nextPhase = Math.min(5, Math.floor(survivalSeconds / 38));
  if (nextPhase !== safePhase) {
    safePhase = nextPhase;
    safeRadius = Math.max(12, 48 - safePhase * 7.2);
    updateSafeRing();
    showToast(`¡LA ZONA SEGURA SE CIERRA! FASE ${safePhase + 1}`);
    playBassPulse(43, 0.6);
  }
  const secondsLeft = Math.max(0, 38 - Math.floor(survivalSeconds % 38));
  $('#safe-timer').textContent = `FASE ${safePhase + 1} · 00:${String(secondsLeft).padStart(2, '0')}`;
  if (player?.alive && Math.hypot(player.group.position.x, player.group.position.z) > safeRadius) {
    safeDamageClock += dt;
    $('#damage-flash').classList.add('active');
    $('#safe-label').textContent = '¡FUERA DE ZONA!';
    if (safeDamageClock >= 1.05) {
      safeDamageClock = 0;
      receiveDamage(player, 4 + safePhase * 1.5, ZONE.TORSO);
    }
    if (now - lastSafeBass > 2300) {
      lastSafeBass = now;
      playBassPulse(42, 0.36);
    }
  } else {
    $('#damage-flash').classList.remove('active');
    $('#safe-label').textContent = 'ZONA SEGURA';
    safeDamageClock = 0;
  }
  if (phase === 'combat' && actors.filter((actor) => actor.alive && actor.team !== player?.team).length === 0) finishSurvival(true);
}

function buyShopItem(itemId) {
  if (phase !== 'shop') return;
  if (itemId === 'shield') {
    const price = 250;
    if (roundMoney < price) { showToast('MONEDAS INSUFICIENTES'); return; }
    roundMoney -= price;
    player.shield = Math.min(100, player.shield + 35);
    drawHealth(player);
    showToast('ESCUDO RÍTMICO +35');
  } else {
    const weapon = weaponById[itemId];
    if (!weapon || roundMoney < weapon.price) { showToast('MONEDAS INSUFICIENTES'); return; }
    roundMoney -= weapon.price;
    equipWeapon(weapon.id);
    showToast(`${weapon.name} · COMPRADO`);
  }
  $('#shop-money').textContent = String(roundMoney);
  updateHud();
}

function drawShop() {
  const container = $('#shop-items');
  container.innerHTML = '';
  [...WEAPONS, { id: 'shield', name: 'ESCUDO RÍTMICO', role: '+35 ESCUDO', price: 250 }].forEach((item) => {
    const button = document.createElement('button');
    button.className = 'shop-item';
    const details = item.id === 'shield'
      ? `<small>${item.role}</small>`
      : `<small>${item.instrument} · ${item.effect}</small><small>DAÑO BASE ${item.damage} · CABEZA ×2 · TORSO ×1 · PIERNAS ×0.75</small>`;
    button.innerHTML = `<span class="shop-item-info"><b>${item.name}</b>${details}</span><b class="shop-price">♪ ${item.price}</b>`;
    button.addEventListener('click', () => buyShopItem(item.id));
    container.appendChild(button);
  });
  updateHeldInstrument();
}

const mapImage = new Image();
mapImage.src = `${ASSET}images/ui/backgrounds/battle_map_ground.jpg`;
let lastMinimapDraw = 0;

function drawMinimap(now) {
  if (now - lastMinimapDraw < 180) return;
  lastMinimapDraw = now;
  const canvas = $('#minimap');
  const ctx = canvas.getContext('2d');
  const size = canvas.width;
  const center = size / 2;
  const scale = size / ARENA_SIZE;
  ctx.clearRect(0, 0, size, size);
  ctx.save();
  ctx.beginPath();
  ctx.arc(center, center, center - 2, 0, Math.PI * 2);
  ctx.clip();
  if (mapImage.complete && mapImage.naturalWidth) {
    ctx.globalAlpha = 0.62;
    ctx.drawImage(mapImage, 0, 0, size, size);
    ctx.globalAlpha = 1;
  } else {
    ctx.fillStyle = '#283b34';
    ctx.fillRect(0, 0, size, size);
    ctx.strokeStyle = '#67705a';
    ctx.lineWidth = 2;
    for (let i = 1; i < 6; i += 1) {
      ctx.beginPath(); ctx.moveTo(i * size / 6, 0); ctx.lineTo(i * size / 6, size); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(0, i * size / 6); ctx.lineTo(size, i * size / 6); ctx.stroke();
    }
  }
  ctx.fillStyle = '#0810184f';
  ctx.fillRect(0, 0, size, size);
  const ringRadius = safeRadius * scale;
  ctx.beginPath();
  ctx.arc(center, center, ringRadius, 0, Math.PI * 2);
  ctx.strokeStyle = gameMode === MODE.SURVIVE ? '#53ffe2' : '#8d9db3';
  ctx.lineWidth = 2;
  ctx.setLineDash([5, 4]);
  ctx.stroke();
  ctx.setLineDash([]);
  for (const actor of actors) {
    if (!actor.alive || actor === player) continue;
    const x = center + actor.group.position.x * scale;
    const y = center + actor.group.position.z * scale;
    ctx.fillStyle = actor.team === player?.team ? '#63e8ff' : '#ff526e';
    ctx.beginPath();
    ctx.arc(x, y, actor.team === player?.team ? 3.4 : 3.6, 0, Math.PI * 2);
    ctx.fill();
    if (actor.team !== player?.team) {
      ctx.strokeStyle = '#f9c5cc';
      ctx.lineWidth = 1;
      ctx.stroke();
    }
  }
  if (player) {
    const px = center + player.group.position.x * scale;
    const py = center + player.group.position.z * scale;
    ctx.save();
    ctx.translate(px, py);
    ctx.rotate(-player.group.rotation.y);
    ctx.fillStyle = '#f7fff9';
    ctx.strokeStyle = '#00f5d4';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0, -7);
    ctx.lineTo(5, 6);
    ctx.lineTo(0, 3);
    ctx.lineTo(-5, 6);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.restore();
  }
  ctx.restore();
}

function deployGlooWall() {
  if (!gameStarted || paused || !player?.alive || glooCount <= 0) {
    if (gameStarted && glooCount <= 0) showToast('SIN PAREDES GLOO · RECARGA EN DROP VIP');
    return;
  }
  glooCount -= 1;
  const gBadge = $('#gloo-count');
  if (gBadge) gBadge.textContent = String(glooCount);

  const forwardX = -Math.sin(cameraYaw);
  const forwardZ = -Math.cos(cameraYaw);
  const wx = player.group.position.x + forwardX * 2.6;
  const wz = player.group.position.z + forwardZ * 2.6;

  const mat = new THREE.MeshStandardMaterial({
    color: 0x00f5d4,
    emissive: 0x00f5d4,
    emissiveIntensity: 0.6,
    transparent: true,
    opacity: 0.72,
    roughness: 0.2,
    metalness: 0.3,
  });
  const mesh = new THREE.Mesh(sharedGeometry.unitBox, mat);
  mesh.scale.set(3.4, 2.2, 0.35);
  mesh.position.set(wx, 1.1, wz);
  mesh.rotation.y = cameraYaw;
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  scene.add(mesh);

  const collider = {
    x: wx, z: wz, halfX: 1.7, halfZ: 0.9, minY: 0, maxY: 2.3,
    isGloo: true, hp: 160, mesh,
  };
  colliders.push(collider);
  colliderMeshes.push(mesh);
  glooWalls.push(collider);
  playBassPulse(92, 0.22);
  showToast('PARED GLOO MUSICAL DESPLEGADA');
}

function addHype(amount) {
  if (!player?.alive) return;
  const now = performance.now();
  if (now < hypeActiveUntil) return;
  hypeValue = Math.min(100, hypeValue + amount);
  if (hypeValue >= 100) {
    hypeValue = 0;
    hypeActiveUntil = now + 8000;
    showToast('★ ESTRELLA DEL SHOW ACTIVADA (+VELOCIDAD Y ESCUDO) ★');
    playBassPulse(130, 0.35);
  }
}

function spawnVipDrop() {
  if (vipDropMesh) {
    scene.remove(vipDropMesh);
    vipDropMesh = null;
  }
  const spot = randomOpenPosition({ minX: -40, maxX: 40, minZ: -40, maxZ: 40 }, [], 4, 1.5);
  vipDropPos = { x: spot.x, z: spot.z };
  const mat = new THREE.MeshStandardMaterial({
    color: 0xffd166,
    emissive: 0xffb703,
    emissiveIntensity: 0.9,
    metalness: 0.85,
    roughness: 0.2,
  });
  vipDropMesh = new THREE.Mesh(sharedGeometry.pickupItem, mat);
  vipDropMesh.scale.set(1.5, 1.5, 1.5);
  vipDropMesh.position.set(spot.x, 1.1, spot.z);
  scene.add(vipDropMesh);
  showToast('DROP VIP (DISCO DE ORO) EN LA ARENA');
}

function updateStagesAndMechanics(dt, now) {
  if (!gameStarted || paused || phase === 'ended') return;

  // Hype activo: regenera escudo
  if (now < hypeActiveUntil && player?.alive) {
    player.shield = Math.min(player.maxShield, player.shield + 8 * dt);
  }

  // Drop VIP periódico
  if (now > nextVipDropAt) {
    nextVipDropAt = now + 25000;
    spawnVipDrop();
  }
  if (vipDropMesh && vipDropPos && player?.alive) {
    vipDropMesh.rotation.y += dt * 2.5;
    const dist = Math.hypot(player.group.position.x - vipDropPos.x, player.group.position.z - vipDropPos.z);
    if (dist < 2.2) {
      scene.remove(vipDropMesh);
      vipDropMesh = null;
      vipDropPos = null;
      player.shield = Math.min(player.maxShield, player.shield + 50);
      glooCount = Math.min(4, glooCount + 2);
      const gBadge = $('#gloo-count');
      if (gBadge) gBadge.textContent = String(glooCount);
      addHype(35);
      showToast('DROP VIP RECOGIDO: +50 ESCUDO · +2 GLOO');
      playBassPulse(160, 0.3);
    }
  }

  // 3 Tarimas Musicales (solo en modo Duelo de Escenarios / o siempre activas en partida)
  let playerStage = null;
  for (const stage of stages) {
    let team0 = 0;
    let team1 = 0;
    for (const actor of actors) {
      if (!actor.alive) continue;
      const d = Math.hypot(actor.group.position.x - stage.x, actor.group.position.z - stage.z);
      if (d <= stage.radius) {
        if (actor.team === 0) team0 += 1;
        else team1 += 1;
        if (actor.isPlayer) playerStage = stage;
      }
    }
    if (team0 > 0 && team1 === 0) {
      if (stage.owner !== 0) {
        stage.progress = Math.min(100, stage.progress + 22 * dt * team0);
        if (stage.progress >= 100) {
          stage.owner = 0;
          stage.ringMat.color.setHex(0x00f5d4);
          addHype(25);
          showToast(`¡${stage.name} DOMINADA POR TU BANDA!`);
        }
      }
    } else if (team1 > 0 && team0 === 0) {
      if (stage.owner !== 1) {
        stage.progress = Math.min(100, stage.progress + 20 * dt * team1);
        if (stage.progress >= 100) {
          stage.owner = 1;
          stage.ringMat.color.setHex(0xff2a85);
          showToast(`${stage.name} DOMINADA POR EL RIVAL`);
        }
      }
    }
    if (stage.owner === 0) bandScores[0] = Math.min(100, bandScores[0] + 2.5 * dt);
    else if (stage.owner === 1) bandScores[1] = Math.min(100, bandScores[1] + 2.5 * dt);
  }

  const objLabel = $('#match-status');
  if (objLabel && gameMode === MODE.DUEL) {
    if (playerStage) {
      objLabel.textContent = `CAPTURANDO ${playerStage.name} · ${Math.round(playerStage.progress)}%`;
    } else {
      objLabel.textContent = `DUELO DE ESCENARIOS · TU BANDA ${Math.floor(bandScores[0])} — ${Math.floor(bandScores[1])} RIVAL`;
    }
  }

  if (gameMode === MODE.DUEL && (bandScores[0] >= 100 || bandScores[1] >= 100)) {
    const won = bandScores[0] >= 100;
    phase = 'ended';
    showToast(won ? '¡TU BANDA GANÓ EL DUELO DE ESCENARIOS!' : 'LA BANDA RIVAL DOMINÓ EL SHOW');
    setTimeout(() => returnToLobby(), 3200);
  }
}

function updateHud() {
  if (!player) return;
  $('#hp-fill').style.width = `${Math.max(0, player.health / player.maxHealth * 100)}%`;
  $('#shield-fill').style.width = `${Math.max(0, player.shield / Math.max(1, player.maxShield) * 100)}%`;
  $('#hp-value').textContent = String(Math.ceil(player.health));
  $('#shield-value').textContent = String(Math.ceil(player.shield));
  $('#round-money').textContent = gameMode === MODE.DUEL ? `♪ ${roundMoney}` : `${player.kills} K.O.`;
  if (gameMode === MODE.DUEL) {
    $('#score-label').textContent = 'RONDA';
    $('#score-value').textContent = `${roundsWon[0]} — ${roundsWon[1]}`;
    $('#safe-label').textContent = 'DUELO 4 VS 4';
    $('#safe-timer').textContent = phase === 'shop' ? `TIENDA · RONDA ${roundNumber}` : 'PRIMERO A 3';
    $('#match-status').textContent = phase === 'shop' ? 'TIENDA MUSICAL · PREPARA TU EQUIPO' : `RONDA ${roundNumber} · COMBATE`;
  } else {
    $('#score-label').textContent = 'VIVOS';
    $('#score-value').textContent = String(actors.filter((actor) => actor.alive).length);
    $('#match-status').textContent = phase === 'airdrop' ? 'DESPLIEGUE AÉREO · CAE A LA ISLA' : 'ARENA · LOOT · ZONA SEGURA';
  }
}

function updateCamera(dt) {
  if (!player) return;
  if (!gameStarted) {
    const px = player.group.position.x;
    const py = player.group.position.y;
    const pz = player.group.position.z;
    camera.position.set(px - 1.35, py + 1.35, pz + 3.6);
    camera.lookAt(px - 1.35, py + 1.05, pz);
    return;
  }
  const shoulderOffset = 0.65;
  const target = new THREE.Vector3(
    player.group.position.x + Math.cos(cameraYaw) * shoulderOffset,
    player.group.position.y + (crouching ? 1.08 : 1.48),
    player.group.position.z - Math.sin(cameraYaw) * shoulderOffset,
  );
  const aerial = phase === 'airdrop';
  const distance = aerial ? 16 : 5.6;
  const pitch = aerial ? 0.52 : cameraPitch;
  const desired = new THREE.Vector3(
    target.x + Math.sin(cameraYaw) * distance * Math.cos(pitch),
    target.y + distance * (0.32 + Math.sin(pitch)),
    target.z + Math.cos(cameraYaw) * distance * Math.cos(pitch),
  );
  const rayDirection = desired.clone().sub(target);
  const fullDistance = rayDirection.length();
  rayDirection.normalize();
  raycaster.set(target, rayDirection);
  raycaster.far = fullDistance;
  const obstruction = raycaster.intersectObjects(colliderMeshes, false)[0];
  if (obstruction) desired.copy(target).addScaledVector(rayDirection, Math.max(1.05, obstruction.distance - 0.32));
  const smooth = 1 - Math.exp(-dt * 8);
  camera.position.lerp(desired, smooth);
  camera.lookAt(target);
}

function updateActorVisuals(dt) {
  const now = performance.now();
  for (const actor of actors) {
    if (!actor.alive) continue;
    const state = now < actor.firingUntil ? 'shoot' : actor.movementState;
    setActorAnimation(actor, state, dt);
    if (actor.landingUntil > now) {
      const progress = 1 - (actor.landingUntil - now) / 320;
      actor.visualRoot.scale.y = THREE.MathUtils.lerp(0.82, 1, THREE.MathUtils.smoothstep(progress, 0, 1));
    }
    actor.healthSprite.visible = !actor.isPlayer && actor.group.position.distanceTo(camera.position) < 55;
    actor.healthSprite.material.rotation = 0;
    actor.healthSprite.position.y = 2.65;
    actor.ring.material.opacity = actor.team === 0 ? 0.47 : 0.36;
    if (performance.now() < actor.flashUntil) {
      actor.ring.material.color.setHex(0xffffff);
    } else {
      actor.ring.material.color.setHex(actor.team === 0 ? 0x00f5d4 : 0xff4162);
    }
  }
}

function updatePickups(dt, now) {
  for (const pickup of pickups) {
    if (!pickup.active) continue;
    pickup.root.rotation.y += dt * 0.75;
    pickup.root.position.y = 0.62 + Math.sin(now * 0.002 + pickup.x) * 0.12;
  }
}

function animate() {
  requestAnimationFrame(animate);
  const dt = Math.min(clock.getDelta(), 0.05);
  const now = performance.now();
  if (gameStarted && !paused) {
    movePlayer(dt);
    for (const actor of actors) {
      if (actor === player && actor.alive) updateVertical(actor, dt);
    }
    updateBots(dt, now);
    updateSafeZone(dt, now);
    updateStagesAndMechanics(dt, now);
    updatePickups(dt, now);
    updateProjectiles(dt, now);
    if (fireHeld) fireWeapon();
    updateHud();
  }
  updateActorVisuals(dt);
  updateCamera(dt);
  drawMinimap(now);
  renderer.render(scene, camera);
}

let fireHeld = false;
let joystickPointer = null;
let joystickVector = { x: 0, y: 0 };
const keys = new Set();

function updateMoveInput() {
  const keyX = (keys.has('KeyD') ? 1 : 0) - (keys.has('KeyA') ? 1 : 0);
  const keyY = (keys.has('KeyW') ? 1 : 0) - (keys.has('KeyS') ? 1 : 0);
  let x = keyX + joystickVector.x;
  let y = keyY + joystickVector.y;
  const length = Math.hypot(x, y);
  if (length > 1) { x /= length; y /= length; }
  requestedMove = { x, y };
}

function handleLookDelta(dx, dy) {
  cameraYaw -= dx * 0.0045;
  cameraPitch = THREE.MathUtils.clamp(cameraPitch - dy * 0.0035, -0.32, 0.54);
}

function setJoystick(event) {
  const rect = $('#joystick').getBoundingClientRect();
  const radius = rect.width * 0.31;
  const centerX = rect.left + rect.width / 2;
  const centerY = rect.top + rect.height / 2;
  let dx = event.clientX - centerX;
  let dy = event.clientY - centerY;
  const magnitude = Math.hypot(dx, dy);
  if (magnitude > radius) { dx = dx / magnitude * radius; dy = dy / magnitude * radius; }
  joystickVector = { x: dx / radius, y: -dy / radius };
  $('#joystick-knob').style.transform = `translate(${dx}px, ${dy}px)`;
  updateMoveInput();
}

function clearJoystick() {
  joystickPointer = null;
  joystickVector = { x: 0, y: 0 };
  $('#joystick-knob').style.transform = 'translate(0, 0)';
  updateMoveInput();
}

function togglePause() {
  if (!gameStarted || phase === 'round-end') return;
  paused = !paused;
  $('#pause-modal').classList.toggle('hidden', !paused);
}

function returnToLobby() {
  gameStarted = false;
  paused = false;
  phase = 'lobby';
  $('#hud').classList.add('hidden');
  $('#pause-modal').classList.add('hidden');
  $('#result-modal').classList.add('hidden');
  $('#shop').classList.add('hidden');
  $('#lobby').classList.remove('hidden');
  resetActors();
  player.group.position.set(0, 8.75, 0);
  cameraYaw = 0;
  cameraPitch = 0.12;
  if (musicAudio) { musicAudio.pause(); musicAudio.currentTime = 0; }
  updateSafeRing();
}

function onResize() {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, maxPixelRatio));
  renderer.setSize(window.innerWidth, window.innerHeight);
}

$('#play-button').addEventListener('click', startGame);
$$('.mode-card').forEach((button) => button.addEventListener('click', () => {
  $$('.mode-card').forEach((card) => card.classList.toggle('selected', card === button));
  gameMode = button.dataset.mode === 'duel' ? MODE.DUEL : MODE.SURVIVE;
  updateSafeRing();
}));
$$('.style-card').forEach((button) => button.addEventListener('click', () => {
  $$('.style-card').forEach((card) => card.classList.toggle('active', card === button));
  selectedStyle = button.dataset.style;
  applyPlayerStyle();
}));

$('#pause-button').addEventListener('click', togglePause);
$('#exit-button').addEventListener('click', togglePause);
$('#resume-button').addEventListener('click', togglePause);
$('#pause-exit').addEventListener('click', returnToLobby);
$('#result-button').addEventListener('click', returnToLobby);
$('#shop-start').addEventListener('click', () => {
  if (gameMode !== MODE.DUEL || phase !== 'shop') return;
  phase = 'combat';
  $('#shop').classList.add('hidden');
  player.health = 500;
  player.maxHealth = 500;
  player.shield = 200;
  player.maxShield = 200;
  drawHealth(player);
  showToast(`RONDA ${roundNumber} · ¡A COMBATIR!`);
  updateHud();
});
$('#sprint-button').addEventListener('pointerdown', (event) => { event.preventDefault(); sprinting = true; });
['pointerup', 'pointercancel', 'pointerleave'].forEach((name) => $('#sprint-button').addEventListener(name, () => { sprinting = false; }));
$('#jump-button').addEventListener('pointerdown', (event) => { event.preventDefault(); jump(); });
$('#crouch-button').addEventListener('pointerdown', (event) => { event.preventDefault(); crouching = !crouching; $('#crouch-button').classList.toggle('active', crouching); });
$('#fire-button').addEventListener('pointerdown', (event) => { event.preventDefault(); fireHeld = true; fireWeapon(); });
['pointerup', 'pointercancel', 'pointerleave'].forEach((name) => $('#fire-button').addEventListener(name, () => { fireHeld = false; }));
$('#interact-button').addEventListener('pointerdown', (event) => { event.preventDefault(); interact(); });
$('#drop-button').addEventListener('pointerdown', (event) => { event.preventDefault(); dropWeapon(); });
$('#gloo-button')?.addEventListener('pointerdown', (event) => { event.preventDefault(); deployGlooWall(); });
$('#weapon-1').addEventListener('pointerdown', () => selectWeapon(0));
$('#weapon-2').addEventListener('pointerdown', () => selectWeapon(1));
$('#joystick').addEventListener('pointerdown', (event) => {
  event.preventDefault();
  joystickPointer = event.pointerId;
  $('#joystick').setPointerCapture(event.pointerId);
  setJoystick(event);
});
$('#joystick').addEventListener('pointermove', (event) => { if (event.pointerId === joystickPointer) setJoystick(event); });
['pointerup', 'pointercancel', 'lostpointercapture'].forEach((name) => $('#joystick').addEventListener(name, clearJoystick));

const lookZone = $('#mobile-look-zone');
if (window.matchMedia('(pointer: coarse)').matches) lookZone.style.display = 'block';
lookZone.addEventListener('pointerdown', (event) => {
  lookPointerId = event.pointerId;
  lastLookX = event.clientX;
  lastLookY = event.clientY;
  lookZone.setPointerCapture(event.pointerId);
});
lookZone.addEventListener('pointermove', (event) => {
  if (event.pointerId !== lookPointerId) return;
  handleLookDelta(event.clientX - lastLookX, event.clientY - lastLookY);
  lastLookX = event.clientX;
  lastLookY = event.clientY;
});
['pointerup', 'pointercancel', 'lostpointercapture'].forEach((name) => lookZone.addEventListener(name, () => { lookPointerId = null; }));

document.addEventListener('contextmenu', (event) => {
  if (!(event.target instanceof Element) || !event.target.closest('button, .modal, .lobby, #minimap')) event.preventDefault();
});
document.addEventListener('pointerdown', (event) => {
  const isUiTarget = event.target instanceof Element && event.target.closest('button, .modal, .lobby, #minimap, #joystick, .mobile-look-zone');
  if (event.pointerType === 'mouse' && event.button === 0 && gameStarted && !isUiTarget) {
    fireHeld = true;
    fireWeapon();
    if (document.pointerLockElement !== renderer.domElement && renderer.domElement.requestPointerLock) {
      renderer.domElement.requestPointerLock();
    }
  }
  if (event.pointerType === 'mouse' && event.button === 2 && gameStarted && !isUiTarget) {
    pointerLook = true;
    lastLookX = event.clientX;
    lastLookY = event.clientY;
  }
});
document.addEventListener('pointerup', (event) => {
  fireHeld = false;
  if (event.pointerType === 'mouse') pointerLook = false;
});
document.addEventListener('pointercancel', () => { fireHeld = false; });
document.addEventListener('pointerlockchange', () => {
  if (document.pointerLockElement !== renderer.domElement) pointerLook = false;
});
document.addEventListener('pointermove', (event) => {
  if (document.pointerLockElement === renderer.domElement) handleLookDelta(event.movementX, event.movementY);
  else if (pointerLook) {
    handleLookDelta(event.clientX - lastLookX, event.clientY - lastLookY);
    lastLookX = event.clientX;
    lastLookY = event.clientY;
  }
});
window.addEventListener('keydown', (event) => {
  if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(event.code)) event.preventDefault();
  keys.add(event.code);
  if (event.code === 'Space' && !event.repeat) jump();
  if (event.code === 'ShiftLeft' || event.code === 'ShiftRight') sprinting = true;
  if (event.code === 'ControlLeft' || event.code === 'ControlRight') crouching = true;
  if (event.code === 'KeyE' && !event.repeat) interact();
  if (event.code === 'KeyQ' && !event.repeat) dropWeapon();
  if ((event.code === 'KeyG' || event.code === 'Digit2') && !event.repeat) deployGlooWall();
  if (event.code === 'Digit1') selectWeapon(0);
  if (event.code === 'Escape') togglePause();
  updateMoveInput();
});
window.addEventListener('keyup', (event) => {
  keys.delete(event.code);
  if (event.code === 'ShiftLeft' || event.code === 'ShiftRight') sprinting = false;
  if (event.code === 'ControlLeft' || event.code === 'ControlRight') crouching = false;
  updateMoveInput();
});
window.addEventListener('blur', () => {
  fireHeld = false; sprinting = false; keys.clear(); updateMoveInput();
});
window.addEventListener('resize', onResize);
drawShop();
updateWeaponSlots();
updateSafeRing();
updateCamera(1);
animate();
