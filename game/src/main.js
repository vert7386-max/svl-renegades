import * as THREE from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { CHARACTERS, CHARACTER_ORDER } from './config/characters.js';
import { pickThreeUpgrades } from './config/upgrades.js';
import { ArenaBuilder } from './scene/ArenaBuilder.js';
import { PlayerSystem } from './entities/PlayerSystem.js';
import { EnemySystem } from './entities/EnemySystem.js';
import { SkillSystem } from './combat/SkillSystem.js';
import { StyleSystem } from './combat/StyleSystem.js';
import { AudioSystem } from './audio/AudioSystem.js';
import { BandSite } from './site/BandSite.js';

// === Three.js Renderer, Scene & Isometric Camera ===
const canvas = document.getElementById('game-canvas');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.18;

const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.65;
pmrem.dispose();
const camera = new THREE.PerspectiveCamera(44, window.innerWidth / window.innerHeight, 0.5, 160);

// Selective HDR Neon Bloom Post-Processing (high threshold keeps anime faces sharp & clean)
let composer = null;
let bloomPass = null;
try {
  composer = new EffectComposer(renderer);
  composer.addPass(new RenderPass(scene, camera));
  bloomPass = new UnrealBloomPass(
    new THREE.Vector2(window.innerWidth, window.innerHeight),
    0.36,
    0.34,
    0.90
  );
  composer.addPass(bloomPass);
  composer.addPass(new OutputPass());
} catch (err) {
  console.warn('Bloom post-processing unavailable, falling back to direct render:', err);
  composer = null;
  bloomPass = null;
}

function renderFrame() {
  if (bloomPass) {
    const wantStrength = player.trioEncoreTimer > 0 ? 0.52 : state.slowMoTimer > 0 ? 0.48 : 0.36;
    bloomPass.strength += (wantStrength - bloomPass.strength) * 0.16;
  }
  if (composer) composer.render();
  else renderer.render(scene, camera);
}

// === Smooth Orbit / Swipe Camera Controller ===
const CAM_DEFAULTS = {
  yaw: 0,
  pitch: 0.64,
  distance: 19.2,
  minPitch: 0.18,
  maxPitch: 1.32,
  minDistance: 6.2,
  maxDistance: 30.0,
};
const camRig = {
  yaw: CAM_DEFAULTS.yaw,
  pitch: CAM_DEFAULTS.pitch,
  distance: CAM_DEFAULTS.distance,
  targetYaw: CAM_DEFAULTS.yaw,
  targetPitch: CAM_DEFAULTS.pitch,
  targetDistance: CAM_DEFAULTS.distance,
  velYaw: 0,
  velPitch: 0,
  dragging: false,
  pointerId: null,
  lastX: 0,
  lastY: 0,
  lastMoveTime: 0,
  focus: new THREE.Vector3(0, 0, 4),
};

function resetCameraView(immediate = false) {
  // Shortest angular path back to yaw = 0
  const modYaw = Math.atan2(Math.sin(camRig.yaw), Math.cos(camRig.yaw));
  camRig.yaw = modYaw;
  camRig.targetYaw = CAM_DEFAULTS.yaw;
  camRig.targetPitch = CAM_DEFAULTS.pitch;
  camRig.targetDistance = CAM_DEFAULTS.distance;
  camRig.velYaw = 0;
  camRig.velPitch = 0;
  if (immediate) {
    camRig.yaw = CAM_DEFAULTS.yaw;
    camRig.pitch = CAM_DEFAULTS.pitch;
    camRig.distance = CAM_DEFAULTS.distance;
  }
}

function applyCameraTransform(focusPos, shakeVal = 0) {
  const horiz = Math.cos(camRig.pitch) * camRig.distance;
  const lookY = THREE.MathUtils.lerp(
    1.28,
    0.9,
    THREE.MathUtils.clamp((camRig.distance - CAM_DEFAULTS.minDistance) / (CAM_DEFAULTS.maxDistance - CAM_DEFAULTS.minDistance), 0, 1)
  );
  const ox = Math.sin(camRig.yaw) * horiz;
  const oy = Math.sin(camRig.pitch) * camRig.distance;
  const oz = Math.cos(camRig.yaw) * horiz;

  camera.position.set(focusPos.x + ox, lookY + oy, focusPos.z + oz);
  if (shakeVal > 0) {
    camera.position.x += (Math.random() - 0.5) * shakeVal * 1.1;
    camera.position.z += (Math.random() - 0.5) * shakeVal * 1.1;
  }
  camera.lookAt(focusPos.x, lookY, focusPos.z);
}

applyCameraTransform(camRig.focus);

// Mouse / Touch drag to smoothly orbit & swipe the camera view
canvas.addEventListener('contextmenu', (e) => e.preventDefault());
canvas.addEventListener('pointerdown', (e) => {
  if (state.mode !== 'PLAYING') return;
  if (e.button !== 0 && e.button !== 2 && e.pointerType === 'mouse') return;
  camRig.dragging = true;
  camRig.pointerId = e.pointerId;
  camRig.lastX = e.clientX;
  camRig.lastY = e.clientY;
  camRig.lastMoveTime = performance.now();
  camRig.velYaw = 0;
  camRig.velPitch = 0;
  canvas.classList.add('dragging');
  try { canvas.setPointerCapture(e.pointerId); } catch {}
});
canvas.addEventListener('pointermove', (e) => {
  if (!camRig.dragging || e.pointerId !== camRig.pointerId) return;
  const now = performance.now();
  const moveDt = Math.max(0.008, Math.min(0.05, (now - camRig.lastMoveTime) / 1000));
  camRig.lastMoveTime = now;
  const dx = e.clientX - camRig.lastX;
  const dy = e.clientY - camRig.lastY;
  camRig.lastX = e.clientX;
  camRig.lastY = e.clientY;

  const sensX = 0.0065;
  const sensY = 0.0052;
  const dYaw = -dx * sensX;
  const dPitch = dy * sensY;
  camRig.targetYaw += dYaw;
  camRig.targetPitch = THREE.MathUtils.clamp(
    camRig.targetPitch + dPitch,
    CAM_DEFAULTS.minPitch,
    CAM_DEFAULTS.maxPitch
  );
  // Subtle glide velocity for smooth swipe feel after releasing
  camRig.velYaw = THREE.MathUtils.clamp((dYaw / moveDt) * 0.35, -6.0, 6.0);
  camRig.velPitch = THREE.MathUtils.clamp((dPitch / moveDt) * 0.28, -3.2, 3.2);
});
function endCameraDrag(e) {
  if (!camRig.dragging) return;
  if (e && camRig.pointerId !== null && e.pointerId !== camRig.pointerId) return;
  if (performance.now() - camRig.lastMoveTime > 90) {
    camRig.velYaw = 0;
    camRig.velPitch = 0;
  }
  camRig.dragging = false;
  if (camRig.pointerId !== null) {
    try { canvas.releasePointerCapture(camRig.pointerId); } catch {}
  }
  camRig.pointerId = null;
  canvas.classList.remove('dragging');
}
canvas.addEventListener('pointerup', endCameraDrag);
canvas.addEventListener('pointercancel', endCameraDrag);

canvas.addEventListener('wheel', (e) => {
  e.preventDefault();
  const zoomStep = e.deltaY * 0.012;
  camRig.targetDistance = THREE.MathUtils.clamp(
    camRig.targetDistance + zoomStep,
    CAM_DEFAULTS.minDistance,
    CAM_DEFAULTS.maxDistance
  );
}, { passive: false });

canvas.addEventListener('dblclick', () => {
  if (state.mode !== 'PLAYING') return;
  resetCameraView(false);
  showToast('🎥 视角已重置回默认角度', 1.6);
});

// === Subsystems ===
const audio = new AudioSystem();
const arena = new ArenaBuilder(scene);

const ui = {
  titleOverlay: document.getElementById('title-overlay'),
  hud: document.getElementById('hud'),
  upgradeOverlay: document.getElementById('upgrade-overlay'),
  upgradeCards: document.getElementById('upgrade-cards'),
  upgradeLv: document.getElementById('upgrade-lv'),
  glbOverlay: document.getElementById('glb-overlay'),
  endOverlay: document.getElementById('end-overlay'),
  endBadge: document.getElementById('end-badge'),
  endTitle: document.getElementById('end-title'),
  endSummary: document.getElementById('end-summary'),
  hpFill: document.getElementById('hp-fill'),
  hpText: document.getElementById('hp-text'),
  xpFill: document.getElementById('xp-fill'),
  lvNum: document.getElementById('lv-num'),
  killText: document.getElementById('kill-text'),
  ultFill: document.getElementById('ult-fill'),
  ultText: document.getElementById('ult-text'),
  waveLabel: document.getElementById('wave-label'),
  timerLabel: document.getElementById('timer-label'),
  phasePill: document.getElementById('phase-pill'),
  bossWrap: document.getElementById('boss-bar-wrap'),
  bossTitle: document.getElementById('boss-title'),
  bossFill: document.getElementById('boss-hp-fill'),
  skillActiveName: document.getElementById('skill-active-name'),
  barDash: document.getElementById('bar-dash'),
  barActive: document.getElementById('bar-active'),
  skillUlt: document.getElementById('skill-ult'),
  quoteToast: document.getElementById('quote-toast'),
  dodgeFlash: document.getElementById('dodge-flash'),
  comboBanner: document.getElementById('combo-banner'),
  comboTitle: document.getElementById('combo-title'),
  comboSub: document.getElementById('combo-sub'),
  styleMeter: document.getElementById('style-meter'),
  styleRank: document.getElementById('style-rank'),
  styleHits: document.getElementById('style-hits'),
  styleTitle: document.getElementById('style-title'),
  styleFill: document.getElementById('style-fill'),
  stylePerks: document.getElementById('style-perks'),
  dmgLayer: document.getElementById('dmg-layer'),
  syncHint: document.getElementById('model-sync-hint'),
  btnBgm: document.getElementById('btn-bgm'),
  btnStart: document.getElementById('btn-start'),
  btnRestart: document.getElementById('btn-restart'),
  btnNextStage: document.getElementById('btn-next-stage'),
  btnStageSwitch: document.getElementById('btn-stage-switch'),
};

function updateModelStatusUI(charId, loaded, text) {
  const el = document.getElementById(`glb-status-${charId}`);
  if (el) {
    el.textContent = text;
    el.classList.toggle('loaded', loaded);
  }
}

const player = new PlayerSystem(scene, arena, updateModelStatusUI);
const enemies = new EnemySystem(scene, arena, (boss) => {
  if (!boss) {
    ui.bossWrap.classList.add('hidden');
    ui.bossWrap.classList.remove('phase2');
  } else {
    ui.bossWrap.classList.remove('hidden');
    const isP2 = boss.phase >= 2;
    const isArbiter = boss.type === 'arbiter';
    ui.bossWrap.classList.toggle('phase2', isP2);
    if (ui.bossTitle) {
      ui.bossTitle.textContent = isArbiter
        ? (isP2 ? 'BOSS // 黑石钟楼仲裁者 · ⚔️ 永夜之心解放' : 'BOSS // 黑石钟楼仲裁者 · 永夜之心守护机')
        : (isP2 ? 'BOSS // 夜影虹吸领主 · 🩸 血月狂暴二阶段' : 'BOSS // 夜影虹吸领主 · 永夜守卫');
    }
    ui.bossFill.style.width = `${Math.max(0, (boss.hp / boss.maxHp) * 100)}%`;
  }
});
enemies.setCamera(camera);
enemies.setAudio(audio);
const skills = new SkillSystem(scene, arena, audio);
const style = new StyleSystem();
let lastRenderedRank = '';
skills.onHit = (sourceTag) => {
  style.registerHit(sourceTag);
  const rankUp = style.consumeRankUp();
  if (rankUp) audio.playRankUp(rankUp);
};

// === Game State ===
const urlParams = new URLSearchParams(window.location.search);
const directPlay = urlParams.get('play') === '1' || window.location.hash === '#play';
let selectedTitleStage = urlParams.get('stage') === '2' ? 2 : 1;
const state = {
  mode: directPlay ? 'TITLE' : 'SITE', // SITE | TITLE | PLAYING | LEVEL_UP | GLB_MODAL | ENDED
  prevModeBeforeGlb: 'TITLE',
  stage: 1,
  hp: 120,
  maxHp: 120,
  xp: 0,
  xpNext: 55,
  level: 1,
  ult: 0,
  kills: 0,
  wave: 1,
  elapsed: 0,
  bossSpawned: false,
  shake: 0,
  hitstop: 0,
  slowMoTimer: 0,
  slowMoFactor: 1.0,
  quoteTimer: 0,
  bannerTimer: 0,
  manualEvernight: false,
};

function createDefaultMods() {
  return {
    damageMult: 1.0,
    fireRateMult: 1.0,
    speedMult: 1.0,
    cdMult: 1.0,
    critChance: 0.1,
    ultChargeMult: 1.0,
    pickupRadius: 3.4,
    xpMult: 1.0,
    lunaRadius: 0,
    skylerExtraArc: 0,
    velvetButterflies: 0,
    freezeBonus: 0,
    orbitGears: 1,
    dashNova: false,
    dashHeal: 0,
    maxHpBonus: 0,
  };
}
let mods = createDefaultMods();

// === Toast & Floating Damage Numbers ===
function showToast(text, dur = 2.6) {
  ui.quoteToast.textContent = text;
  ui.quoteToast.classList.remove('hidden');
  state.quoteTimer = dur;
}

function showComboBanner(title, sub, accentColor = '#00e6a8', isEncore = false, dur = 1.9) {
  if (!ui.comboBanner) return;
  ui.comboTitle.textContent = title;
  ui.comboSub.textContent = sub;
  ui.comboBanner.style.setProperty('--banner-accent', accentColor);
  ui.comboBanner.classList.toggle('encore', isEncore);
  ui.comboBanner.classList.remove('hidden');
  // Restart subtle slide-in animation
  ui.comboBanner.classList.remove('pop');
  void ui.comboBanner.offsetWidth;
  ui.comboBanner.classList.add('pop');
  state.bannerTimer = dur;
}

function addHitstop(sec = 0.045) {
  state.hitstop = Math.max(state.hitstop, sec);
}

function healPlayer(healVal, label = '血月虹吸') {
  if (healVal <= 0) return;
  if (state.hp < state.maxHp) {
    state.hp = Math.min(state.maxHp, state.hp + healVal);
    spawnDamagePop(player.getPosition(), `+${healVal} ${label}`, '#f43f5e');
  }
}

function spawnDamagePop(worldPos, text, color = '#ffffff') {
  const p = worldPos.clone();
  p.y += 1.65;
  p.project(camera);
  if (p.z > 1) return;
  const x = (p.x * 0.5 + 0.5) * window.innerWidth;
  const y = (-p.y * 0.5 + 0.5) * window.innerHeight;
  const el = document.createElement('div');
  el.className = 'dmg-pop';
  el.style.left = `${x + (Math.random() - 0.5) * 24}px`;
  el.style.top = `${y}px`;
  el.style.color = color;
  el.textContent = String(text);
  ui.dmgLayer.appendChild(el);
  setTimeout(() => el.remove(), 660);
}

// === HUD Sync ===
function syncHud() {
  const hpPct = Math.max(0, Math.min(100, (state.hp / state.maxHp) * 100));
  ui.hpFill.style.width = `${hpPct}%`;
  ui.hpText.textContent = `${Math.ceil(state.hp)} / ${state.maxHp}`;

  const xpPct = Math.max(0, Math.min(100, (state.xp / state.xpNext) * 100));
  ui.xpFill.style.width = `${xpPct}%`;
  ui.lvNum.textContent = String(state.level);
  ui.killText.textContent = `击破 ${state.kills}`;

  const ultPct = Math.max(0, Math.min(100, state.ult));
  ui.ultFill.style.width = `${ultPct}%`;
  ui.ultText.textContent = `${Math.floor(ultPct)}%`;
  ui.skillUlt.classList.toggle('ready', state.ult >= 100);

  ui.waveLabel.textContent = `L${state.stage} · WAVE ${state.wave} / 5`;
  const m = String(Math.floor(state.elapsed / 60)).padStart(2, '0');
  const s = String(Math.floor(state.elapsed % 60)).padStart(2, '0');
  ui.timerLabel.textContent = `${m}:${s}`;

  const cfg = player.getActiveConfig();
  ui.skillActiveName.textContent = cfg.activeName;
  ui.barDash.style.width = `${Math.max(0, 1 - player.dashCooldown / (1.25 * mods.cdMult)) * 100}%`;
  ui.barActive.style.width = `${Math.max(0, 1 - skills.activeCooldown / (cfg.activeCooldown * mods.cdMult)) * 100}%`;

  const isRift = state.manualEvernight || state.wave >= 4;
  arena.setEvernightMode(isRift);
  if (state.stage === 2) {
    const inZone = state.mode === 'PLAYING' && arena.isInSanctuaryZone(player.getPosition());
    ui.phasePill.textContent = inZone
      ? '✦ 星轨共鸣区 · 充能×2'
      : isRift
        ? '永夜之心 · 仲裁降临'
        : '倒悬齿轮城 · 黑石圣所';
    ui.phasePill.classList.toggle('sanctuary', inZone);
    ui.phasePill.classList.toggle('stage2', !inZone && !isRift);
    ui.phasePill.classList.toggle('evernight', isRift && !inZone);
  } else {
    ui.phasePill.textContent = isRift ? '永夜镇 · 倒悬齿轮裂隙' : '现实天台 · 暴雨夜';
    ui.phasePill.classList.remove('stage2', 'sanctuary');
    ui.phasePill.classList.toggle('evernight', isRift);
  }
  if (ui.btnStageSwitch) {
    ui.btnStageSwitch.textContent = state.stage === 2 ? '🏙️ 返回第一关' : '⛪ 前往第二关';
  }

  // Sync ZZZ-style Tag-In Assist Ready badges & cooldown curtains on all 3 bottom member cards
  for (const id of CHARACTER_ORDER) {
    const slotEl = document.getElementById(`slot-${id}`);
    const cdEl = document.getElementById(`cd-${id}`);
    const cd = player.swapStrikeCds[id] ?? 0;
    const pct = Math.max(0, Math.min(100, (cd / player.swapStrikeMaxCd) * 100));
    if (cdEl) cdEl.style.height = `${pct}%`;
    if (slotEl) {
      slotEl.classList.toggle('assist-ready', cd <= 0.01 && id !== player.activeId && state.mode === 'PLAYING');
    }
  }

  // Sync DMC / ZZZ Style Rank & Combo Meter
  if (ui.styleMeter) {
    const snap = style.getSnapshot();
    const show = snap.active && state.mode === 'PLAYING';
    ui.styleMeter.classList.toggle('hidden', !show);
    if (show) {
      ui.styleMeter.style.setProperty('--style-color', snap.color);
      ui.styleRank.textContent = snap.rank;
      ui.styleHits.textContent = `${snap.hits} HIT`;
      ui.styleTitle.textContent = snap.title;
      ui.styleFill.style.width = `${snap.progressPct}%`;
      ui.stylePerks.textContent = `暴击 +${Math.round(snap.critBonus * 100)}% · 充能 ×${snap.ultBonus.toFixed(2)}`;
      if (snap.rank !== lastRenderedRank) {
        lastRenderedRank = snap.rank;
        ui.styleMeter.classList.remove('pop');
        void ui.styleMeter.offsetWidth;
        ui.styleMeter.classList.add('pop');
      }
    } else {
      lastRenderedRank = '';
    }
  }
}

function triggerExtremeDodge() {
  if (player.extremeDodgeUsed) return;
  player.extremeDodgeUsed = true;
  player.invulnTimer = Math.max(player.invulnTimer, 0.92);
  player.refreshSwapStrikes();
  state.slowMoTimer = 0.62;
  state.slowMoFactor = 0.25;
  addHitstop(0.032);
  addShake(0.24);
  const pos = player.getPosition();
  skills.spawnExtremeDodgePulse(pos);
  audio.playExtremeDodge();
  style.registerAction('extreme_dodge', 34);
  const rankUp = style.consumeRankUp();
  if (rankUp) audio.playRankUp(rankUp);
  const snap = style.getSnapshot();
  state.ult = Math.min(100, state.ult + 12 * mods.ultChargeMult * snap.ultBonus);
  spawnDamagePop(pos, '✦ 极限闪避! 连携刷新', '#00e6a8');
  showComboBanner(
    '⚡ EXTREME DODGE · 极限完美闪避',
    '子弹时间凝滞 · 队友「⚡连携登场」全刷新 +12% 共振！',
    '#00e6a8',
    false,
    1.45
  );
  if (ui.dodgeFlash) {
    ui.dodgeFlash.classList.remove('hidden', 'active');
    void ui.dodgeFlash.offsetWidth;
    ui.dodgeFlash.classList.add('active');
  }
  syncHud();
}

function selectMember(charId, allowSwapStrike = true) {
  const isPlaying = state.mode === 'PLAYING';
  const willSwap = player.activeId !== charId;
  const assistReady = isPlaying && allowSwapStrike && willSwap && player.canTriggerSwapStrike(charId);

  const changed = player.selectCharacter(charId, isPlaying);
  document.querySelectorAll('.member-slot').forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.char === charId);
  });

  if (changed && isPlaying) {
    if (assistReady) {
      style.registerAction(`swap_${charId}`, 28);
      const rankUp = style.consumeRankUp();
      if (rankUp) audio.playRankUp(rankUp);
      const info = skills.triggerSwapStrike(
        charId,
        player,
        enemies,
        mods,
        spawnDamagePop,
        onEnemyKilled,
        addShake,
        healPlayer
      );
      addHitstop(0.045);
      const ultBonus = style.getSnapshot().ultBonus;
      state.ult = Math.min(100, state.ult + 7 * mods.ultChargeMult * ultBonus);
      if (info) showComboBanner(info.title, info.sub, info.color, false, 1.85);
      showToast(CHARACTERS[charId].swapQuote, 1.9);
    } else {
      audio.playSwap(charId);
      showToast(CHARACTERS[charId].swapQuote, 1.8);
    }
  }
  syncHud();
}

function triggerTrioUltimate() {
  if (state.mode !== 'PLAYING' || state.ult < 100) return;
  state.ult = 0;
  style.registerAction('ult', 48);
  const rankUp = style.consumeRankUp();
  if (rankUp) audio.playRankUp(rankUp);
  showComboBanner(
    '✦ S.V.L TRIPLE RESONANCE · 三人同台合奏 ✦',
    '露娜重拳 × 斯凯勒赛博电吉他 × 薇洛蒂血月蝠蝶 — 三重共振爆发！',
    '#00e6a8',
    true,
    2.9
  );
  showToast('⚡ 故障蝴蝶 · 三重共振 — 秩序外的擂台没有裁判！', 3.0);
  skills.triggerUltimate(
    player,
    enemies,
    mods,
    spawnDamagePop,
    onEnemyKilled,
    addShake,
    healPlayer,
    addHitstop
  );
  syncHud();
}

function openUpgradeModal() {
  endCameraDrag();
  state.mode = 'LEVEL_UP';
  audio.playLevelUp();
  ui.upgradeLv.textContent = String(state.level);
  ui.upgradeCards.innerHTML = '';

  const choices = pickThreeUpgrades();
  choices.forEach((up, idx) => {
    const card = document.createElement('button');
    card.className = 'upgrade-card';
    card.innerHTML = `
      <div>
        <div class="uc-tag" style="color:${up.tagColor}">${up.tag}</div>
        <div class="uc-title">${up.title}</div>
        <div class="uc-desc">${up.desc}</div>
      </div>
      <div class="uc-footer">[点击或按 ${idx + 1} 选择]</div>
    `;
    card.addEventListener('click', () => chooseUpgrade(up));
    ui.upgradeCards.appendChild(card);
  });
  ui.upgradeOverlay.classList.add('active');
}

function chooseUpgrade(up) {
  up.apply(mods, state);
  if (mods.maxHpBonus > 0) {
    state.maxHp += mods.maxHpBonus;
    state.hp = Math.min(state.maxHp, state.hp + mods.maxHpBonus);
    mods.maxHpBonus = 0;
  }
  ui.upgradeOverlay.classList.remove('active');
  state.mode = 'PLAYING';
  showToast(`已激活强化：${up.title}`, 2.2);
  syncHud();
}

function startRun(targetStage = selectedTitleStage, carryOver = false, startHeroId = 'luna') {
  audio.init();
  if (ui.btnBgm) ui.btnBgm.textContent = audio.bgmEnabled ? '♪ BGM: 开' : '♪ BGM: 关';
  state.stage = targetStage === 2 ? 2 : 1;
  arena.setStage(state.stage);
  state.manualEvernight = false;

  if (!carryOver) {
    mods = createDefaultMods();
    state.hp = 120;
    state.maxHp = 120;
    state.xp = 0;
    state.xpNext = 55;
    state.level = 1;
    state.ult = 45;
    state.kills = 0;
    if (state.stage === 2) {
      // Direct Layer 2 entry grants SVL Sanctuary Blessing so LV.1 players match Stage 2 tempo!
      state.maxHp = 150;
      state.hp = 150;
      state.ult = 60;
      state.level = 3;
      mods.damageMult = 1.32;
      mods.fireRateMult = 1.15;
      mods.speedMult = 1.10;
      mods.orbitGears = 2;
    }
  } else {
    state.maxHp += 20;
    state.hp = Math.min(state.maxHp, state.hp + 60);
    state.ult = Math.max(state.ult, 65);
  }

  state.wave = 1;
  state.elapsed = 0;
  state.bossSpawned = false;
  state.shake = 0;
  state.hitstop = 0;
  state.slowMoTimer = 0;
  state.slowMoFactor = 1.0;
  state.bannerTimer = 0;
  if (ui.comboBanner) ui.comboBanner.classList.add('hidden');
  if (ui.dodgeFlash) ui.dodgeFlash.classList.add('hidden');
  lastRenderedRank = '';
  style.reset();
  state.mode = 'PLAYING';

  player.getPosition().set(0, 0, 4);
  player.resetRunState();
  camRig.focus.set(0, 0, 4);
  resetCameraView(true);
  enemies.reset();
  skills.reset();
  selectMember(CHARACTER_ORDER.includes(startHeroId) ? startHeroId : 'luna', false);

  ui.titleOverlay.classList.remove('active');
  ui.endOverlay.classList.remove('active');
  ui.upgradeOverlay.classList.remove('active');
  ui.hud.classList.remove('hidden');

  if (state.stage === 2) {
    showComboBanner(
      '⛪ LAYER 02 // 倒悬齿轮城 · 黑石圣所',
      carryOver ? '继承全套强化深入永夜核心！站在「青蓝星轨共鸣区」加速充能！' : '已激活永夜备战祝福（+32% 伤 / 双齿轮）· 迎战黑石仲裁者！',
      '#60a5fa',
      false,
      2.6
    );
    showToast('第二层启动 — 夺取地面「✦ 星轨共鸣区」使共振与冷却翻倍加速！', 3.8);
    for (let i = 0; i < 4; i++) enemies.spawnEnemy('stalker', 1, null, 2);
    for (let i = 0; i < 2; i++) enemies.spawnEnemy('caster', 1, null, 2);
  } else {
    showToast('第一层启动 — 贴脸 [Space] 触发「极限闪避」刷新连携 · 按 1/2/3 连携登场！', 3.8);
    for (let i = 0; i < 6; i++) enemies.spawnEnemy('stalker', 1, null, 1);
  }
  syncHud();
}

function endRun(victory) {
  endCameraDrag();
  state.slowMoTimer = 0;
  state.slowMoFactor = 1.0;
  if (ui.dodgeFlash) ui.dodgeFlash.classList.add('hidden');
  state.mode = 'ENDED';

  const canAdvance = victory && state.stage === 1;
  if (ui.btnNextStage) ui.btnNextStage.classList.toggle('hidden', !canAdvance);
  if (ui.btnRestart) {
    ui.btnRestart.className = canAdvance ? 'btn-secondary' : 'btn-primary';
    ui.btnRestart.textContent = state.stage === 2 ? '重玩第二层' : '再来一局';
  }

  ui.endBadge.textContent = victory
    ? (state.stage === 2 ? 'LAYER 02 CLEAR // 永夜之心破晓' : 'LAYER 01 CLEAR // 永夜裂隙已净化')
    : `LAYER 0${state.stage} SIGNAL LOST // 演出中断`;
  ui.endTitle.textContent = victory
    ? (state.stage === 2 ? '第二层制霸！秩序外叛逃全胜！' : '第一层通关！SVL 演出胜利')
    : '防线失守，重新登台！';
  ui.endSummary.textContent = `LAYER 0${state.stage} · 存活 ${ui.timerLabel.textContent} · 击破 ${state.kills} 只 · LV.${state.level} · 最高连击 ${style.maxCombo} HIT`;
  ui.endOverlay.classList.add('active');
  syncHud();
}

// === Input Handling ===
const keys = new Set();
window.addEventListener('keydown', (e) => {
  const tag = e.target?.tagName;
  if (tag === 'INPUT' || tag === 'TEXTAREA' || e.target?.isContentEditable) return;
  const k = e.key.toLowerCase();
  keys.add(k);

  if (state.mode === 'LEVEL_UP') {
    if (k === '1' || k === '2' || k === '3') {
      const btn = ui.upgradeCards.children[Number(k) - 1];
      if (btn) btn.click();
    }
    return;
  }

  if (state.mode !== 'PLAYING') return;

  if (k === '1') selectMember('luna');
  else if (k === '2') selectMember('skyler');
  else if (k === '3') selectMember('velvet');
  else if (k === ' ') {
    e.preventDefault();
    const dir = getInputDir();
    const dashed = player.tryDash(dir.x, dir.z, mods, audio);
    if (dashed) {
      if (enemies.checkNearThreat(player.getPosition(), 0.75)) {
        triggerExtremeDodge();
      }
      if (mods.dashHeal > 0) state.hp = Math.min(state.maxHp, state.hp + mods.dashHeal);
      if (mods.dashNova) {
        skills.spawnDashNova(player.getPosition(), enemies, mods, spawnDamagePop, onEnemyKilled);
      }
    }
  } else if (k === 'e') {
    if (skills.triggerActiveSkill(player, enemies, mods, spawnDamagePop, onEnemyKilled, addShake, healPlayer, addHitstop)) {
      style.registerAction(`skill_${player.activeId}`, 22);
      const rankUp = style.consumeRankUp();
      if (rankUp) audio.playRankUp(rankUp);
    }
  } else if (k === 'q' && state.ult >= 100) {
    triggerTrioUltimate();
  } else if (k === 'r') {
    resetCameraView(false);
    showToast('🎥 视角已重置回默认角度', 1.6);
  }
});
window.addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase()));
window.addEventListener('blur', () => {
  keys.clear();
  endCameraDrag();
});

function getInputDir() {
  let rightInput = 0, forwardInput = 0;
  if (keys.has('w') || keys.has('arrowup')) forwardInput += 1;
  if (keys.has('s') || keys.has('arrowdown')) forwardInput -= 1;
  if (keys.has('a') || keys.has('arrowleft')) rightInput -= 1;
  if (keys.has('d') || keys.has('arrowright')) rightInput += 1;
  if (rightInput === 0 && forwardInput === 0) return new THREE.Vector3(0, 0, 0);

  // Move relative to the current dragged camera yaw so W always moves forward on screen
  const sinY = Math.sin(camRig.yaw);
  const cosY = Math.cos(camRig.yaw);
  const worldX = rightInput * cosY - forwardInput * sinY;
  const worldZ = -rightInput * sinY - forwardInput * cosY;
  return new THREE.Vector3(worldX, 0, worldZ);
}

function addShake(val) {
  state.shake = Math.min(1.0, state.shake + val);
}

function onEnemyKilled(enemy) {
  state.kills += 1;
  style.registerKill();
  const ultBonus = style.getSnapshot().ultBonus;
  state.ult = Math.min(100, state.ult + (enemy.type === 'sentinel' ? 9 : 4.2) * mods.ultChargeMult * ultBonus);
  if (enemy.type === 'boss' || enemy.type === 'arbiter') {
    endRun(true);
  }
}

// === UI Button Bindings ===
document.querySelectorAll('.stage-pick-btn').forEach((btn) => {
  btn.addEventListener('click', () => {
    selectedTitleStage = Number(btn.dataset.stage) === 2 ? 2 : 1;
    document.querySelectorAll('.stage-pick-btn').forEach((b) => {
      b.classList.toggle('active', Number(b.dataset.stage) === selectedTitleStage);
    });
    if (ui.btnStart) {
      ui.btnStart.textContent = selectedTitleStage === 2
        ? '进入第二层 · 倒悬齿轮圣所'
        : '进入第一层 · 开始演出战斗';
    }
    arena.setStage(selectedTitleStage);
  });
});

ui.btnStart.addEventListener('click', () => startRun(selectedTitleStage, false));
ui.btnRestart.addEventListener('click', () => startRun(state.stage, false));
if (ui.btnNextStage) {
  ui.btnNextStage.addEventListener('click', () => startRun(2, true));
}
if (ui.btnStageSwitch) {
  ui.btnStageSwitch.addEventListener('click', () => {
    const next = state.stage === 1 ? 2 : 1;
    startRun(next, false);
  });
}

function resizeGameViewport() {
  const w = window.innerWidth || 1280;
  const h = window.innerHeight || 720;
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.setSize(w, h);
  if (composer) {
    composer.setPixelRatio(renderer.getPixelRatio());
    composer.setSize(w, h);
  }
}

function enterGameMode({ stage = 1, startImmediately = false, heroId = 'luna' } = {}) {
  document.body.classList.remove('mode-site', 'uv-active');
  document.body.classList.add('mode-game');
  selectedTitleStage = stage === 2 ? 2 : 1;
  document.querySelectorAll('.stage-pick-btn').forEach((b) => {
    b.classList.toggle('active', Number(b.dataset.stage) === selectedTitleStage);
  });
  if (ui.btnStart) {
    ui.btnStart.textContent = selectedTitleStage === 2
      ? '进入第二层 · 倒悬齿轮圣所'
      : '进入第一层 · 开始演出战斗';
  }
  arena.setStage(selectedTitleStage);
  resizeGameViewport();
  if (startImmediately) {
    startRun(selectedTitleStage, false, heroId);
  } else {
    state.mode = 'TITLE';
    ui.hud.classList.add('hidden');
    ui.endOverlay.classList.remove('active');
    ui.upgradeOverlay.classList.remove('active');
    ui.glbOverlay.classList.remove('active');
    ui.titleOverlay.classList.add('active');
  }
}

function returnToSiteMode() {
  endCameraDrag();
  keys.clear();
  state.mode = 'SITE';
  ui.hud.classList.add('hidden');
  ui.titleOverlay.classList.remove('active');
  ui.endOverlay.classList.remove('active');
  ui.upgradeOverlay.classList.remove('active');
  ui.glbOverlay.classList.remove('active');
  document.body.classList.remove('mode-game');
  document.body.classList.add('mode-site');
  if (bandSite?.uvMode) document.body.classList.add('uv-active');
  bandSite?.syncAudioUI();
  window.scrollTo({ top: 0, behavior: 'smooth' });
}

document.getElementById('btn-back-site-title')?.addEventListener('click', returnToSiteMode);
document.getElementById('btn-back-site-hud')?.addEventListener('click', returnToSiteMode);
document.getElementById('btn-back-site-end')?.addEventListener('click', returnToSiteMode);

const bandSite = new BandSite({
  audio,
  onLaunchGame: (opts) => enterGameMode(opts),
});
bandSite.init();
if (directPlay) {
  enterGameMode({ stage: selectedTitleStage, startImmediately: false });
}

document.querySelectorAll('.member-slot').forEach((btn) => {
  btn.addEventListener('click', () => {
    if (state.mode === 'PLAYING') selectMember(btn.dataset.char);
  });
});

if (ui.skillUlt) {
  ui.skillUlt.style.cursor = 'pointer';
  ui.skillUlt.addEventListener('click', () => triggerTrioUltimate());
}

ui.btnBgm.addEventListener('click', () => {
  audio.init();
  const on = audio.toggleBgm();
  ui.btnBgm.textContent = on ? '♪ BGM: 开' : '♪ BGM: 关';
});

document.getElementById('btn-rift-toggle').addEventListener('click', () => {
  state.manualEvernight = !state.manualEvernight;
  showToast(state.manualEvernight ? '☾ 已切换至「永夜镇 · 180° 倒悬血月裂隙」氛围' : '☔ 已切回「现实天台 · 暴雨霓虹」氛围', 2.2);
  syncHud();
});

document.getElementById('btn-cam-reset').addEventListener('click', () => {
  resetCameraView(false);
  showToast('🎥 视角已重置回默认角度', 1.6);
});

function openGlbModal() {
  endCameraDrag();
  state.prevModeBeforeGlb = state.mode;
  state.mode = 'GLB_MODAL';
  ui.glbOverlay.classList.add('active');
}
function closeGlbModal() {
  ui.glbOverlay.classList.remove('active');
  state.mode = state.prevModeBeforeGlb;
}

document.getElementById('btn-open-glb-title').addEventListener('click', openGlbModal);
document.getElementById('btn-glb-panel').addEventListener('click', openGlbModal);
document.getElementById('btn-end-glb').addEventListener('click', openGlbModal);
document.getElementById('btn-close-glb').addEventListener('click', closeGlbModal);

document.querySelectorAll('.glb-file-input').forEach((inp) => {
  inp.addEventListener('change', async (e) => {
    const files = e.target.files;
    if (!files || files.length === 0) return;
    const charId = inp.dataset.char;
    const ok = await player.loadUserModelFiles(charId, files);
    if (ok) {
      selectMember(charId);
      showToast(`🎉 已成功换装 3D 角色与动画：${CHARACTERS[charId].cnName}`, 3.0);
    }
  });
});

window.addEventListener('resize', resizeGameViewport);

// === Main Loop ===
let lastTime = performance.now();
function animate(now) {
  requestAnimationFrame(animate);
  const dt = Math.min(0.05, (now - lastTime) / 1000);
  lastTime = now;

  if (state.mode === 'SITE') {
    return;
  }

  if (state.quoteTimer > 0) {
    state.quoteTimer -= dt;
    if (state.quoteTimer <= 0) ui.quoteToast.classList.add('hidden');
  }
  if (state.bannerTimer > 0) {
    state.bannerTimer -= dt;
    if (state.bannerTimer <= 0 && ui.comboBanner) ui.comboBanner.classList.add('hidden');
  }

  let worldDt = dt;

  if (state.mode === 'PLAYING') {
    // Tactile hitstop freeze-frame on Swap-Strike impact, Extreme Dodge & Trio Finale!
    if (state.hitstop > 0) {
      state.hitstop = Math.max(0, state.hitstop - dt);
      applyCameraTransform(camRig.focus, state.shake);
      renderFrame();
      return;
    }

    // Bullet-Time Slow Motion during Extreme Dodge!
    if (state.slowMoTimer > 0) {
      state.slowMoTimer = Math.max(0, state.slowMoTimer - dt);
      state.slowMoFactor = state.slowMoTimer > 0.16
        ? 0.25
        : THREE.MathUtils.lerp(1.0, 0.25, state.slowMoTimer / 0.16);
    } else {
      state.slowMoFactor = 1.0;
    }
    worldDt = dt * state.slowMoFactor;
    const playerDt = dt * Math.max(0.68, state.slowMoFactor);
    const skillDt = dt * Math.max(0.76, state.slowMoFactor);

    state.elapsed += worldDt;

    // Wave progression: 0-25s W1, 25-55s W2, 55-85s W3, 85-115s W4 (Evernight!), 115s+ W5 BOSS!
    const targetWave = state.elapsed < 25 ? 1
      : state.elapsed < 55 ? 2
      : state.elapsed < 85 ? 3
      : state.elapsed < 115 ? 4 : 5;
    if (targetWave > state.wave) {
      state.wave = targetWave;
      if (state.wave === 4) {
        showToast(state.stage === 2
          ? '⚔️ 警告：永夜之心共鸣失控，仲裁圣裁前奏开启！'
          : '☾ 警告：齿轮裂隙撕开，已翻转进入「永夜镇」相位！', 3.4);
      } else if (state.wave === 5 && !state.bossSpawned) {
        state.bossSpawned = true;
        if (state.stage === 2) {
          enemies.spawnEnemy('arbiter', 5, null, 2);
          showComboBanner(
            '⚔️ ARBITER OF EVERNIGHT · 黑石钟楼仲裁者降临',
            '留意交叉红圈圣裁预警 · 夺取星轨共鸣区加速合奏！',
            '#3b82f6',
            false,
            2.8
          );
          showToast('⚔️ 第二层最终 BOSS 降临：黑石钟楼仲裁者！', 3.8);
        } else {
          enemies.spawnEnemy('boss', 5, null, 1);
          showComboBanner(
            '🔥 NIGHTSHADE LORD · 夜影虹吸领主降临',
            '留意地面红圈钟锤重砸预警 · 半血触发狂暴二阶段！',
            '#f43f5e',
            false,
            2.6
          );
          showToast('🔥 BOSS 降临：夜影虹吸领主！注意闪避红圈重砸！', 3.8);
        }
      } else {
        showToast(`L${state.stage} WAVE ${state.wave} 来袭 — 演出升级！`, 2.2);
      }
    }

    // Stage 2 Tactical Zone Perk: standing inside Star-Track Sanctuary Zone doubles Ult charge & hastens CDs!
    if (state.stage === 2 && arena.isInSanctuaryZone(player.getPosition())) {
      state.ult = Math.min(100, state.ult + 6.5 * worldDt * mods.ultChargeMult);
      skills.activeCooldown = Math.max(0, skills.activeCooldown - 0.55 * playerDt);
      player.dashCooldown = Math.max(0, player.dashCooldown - 0.45 * playerDt);
      for (const id of CHARACTER_ORDER) {
        player.swapStrikeCds[id] = Math.max(0, (player.swapStrikeCds[id] ?? 0) - 0.45 * playerDt);
      }
    }

    style.update(worldDt);
    const styleSnap = style.getSnapshot();
    skills.styleCritBonus = styleSnap.critBonus;

    const inputDir = getInputDir();
    player.update(playerDt, state.elapsed, inputDir, mods);
    if (player.dashTimer > 0 && !player.extremeDodgeUsed) {
      if (enemies.checkNearThreat(player.getPosition(), 0)) {
        triggerExtremeDodge();
      }
    }
    skills.update(
      skillDt,
      state.elapsed,
      player,
      enemies,
      mods,
      spawnDamagePop,
      onEnemyKilled,
      addShake,
      healPlayer,
      addHitstop,
      (deltaUlt) => {
        state.ult = Math.min(100, state.ult + deltaUlt * mods.ultChargeMult * style.getSnapshot().ultBonus);
      }
    );
    enemies.update(worldDt, state.elapsed, state.wave, player.getPosition(), mods, {
      onShake: addShake,
      onBossPhase2(bossType) {
        addHitstop(0.06);
        const isArb = bossType === 'arbiter';
        showComboBanner(
          isArb ? '⚔️ INVERTED HEART UNLEASHED · 黑石仲裁者二阶段' : '🩸 BLOOD-MOON FRENZY · 夜影领主狂暴二阶段',
          isArb ? '永夜之心完全解放 · 重装守卫增援 + 四向圣裁轰炸！' : '弹幕密度剧增 + 三连钟锤轰炸 + 召唤永夜增援！',
          isArb ? '#3b82f6' : '#a855f7',
          false,
          2.6
        );
        showToast(isArb ? '⚔️ 警告：黑石钟楼仲裁者解放「永夜之心」二阶段！' : '🩸 警告：夜影虹吸领主进入「血月狂暴」二阶段！', 3.4);
      },
      onPlayerHit(dmg) {
        if (player.invulnTimer > 0) return;
        style.onPlayerDamaged();
        // Luna passive: LM-07 Bandage Guard reduces incoming melee/ranged damage by 30%!
        const isLunaGuard = player.activeId === 'luna';
        const finalDmg = isLunaGuard ? Math.max(1, Math.round(dmg * 0.70)) : dmg;
        state.hp = Math.max(0, state.hp - finalDmg);
        player.invulnTimer = isLunaGuard ? 0.85 : 0.72;
        audio.playHitPlayer();
        addShake(isLunaGuard ? 0.24 : 0.35);
        spawnDamagePop(player.getPosition(), isLunaGuard ? `-${finalDmg} 护体` : `-${finalDmg}`, isLunaGuard ? '#f472b6' : '#f43f5e');
        if (state.hp <= 0) endRun(false);
      },
      onPickup(kind, val) {
        if (kind === 'heal') {
          state.hp = Math.min(state.maxHp, state.hp + val);
          audio.playPickup(true);
          spawnDamagePop(player.getPosition(), `+${val} 番茄汁`, '#fb7185');
        } else {
          state.xp += val * mods.xpMult;
          audio.playPickup(false);
          if (state.xp >= state.xpNext) {
            state.xp -= state.xpNext;
            state.level += 1;
            state.xpNext = Math.round(state.xpNext * 1.38);
            openUpgradeModal();
          }
        }
      },
    }, state.stage);

    // Smooth orbital camera follow with swipe inertia + screen shake
    if (!camRig.dragging) {
      if (Math.abs(camRig.velYaw) > 0.001 || Math.abs(camRig.velPitch) > 0.001) {
        camRig.targetYaw += camRig.velYaw * dt;
        camRig.targetPitch = THREE.MathUtils.clamp(
          camRig.targetPitch + camRig.velPitch * dt,
          CAM_DEFAULTS.minPitch,
          CAM_DEFAULTS.maxPitch
        );
        const glideDecay = Math.exp(-dt * 9.5);
        camRig.velYaw *= glideDecay;
        camRig.velPitch *= glideDecay;
      }
    }
    const orbitEase = 1 - Math.exp(-dt * 15);
    camRig.yaw += (camRig.targetYaw - camRig.yaw) * orbitEase;
    camRig.pitch += (camRig.targetPitch - camRig.pitch) * orbitEase;
    // Cinematic slight stage pull-back during Q Trio Encore so all 3 bandmates frame gloriously!
    const encoreExtra = player.trioEncoreTimer > 0 ? 3.2 : 0;
    const desiredDist = Math.min(CAM_DEFAULTS.maxDistance, camRig.targetDistance + encoreExtra);
    camRig.distance += (desiredDist - camRig.distance) * (1 - Math.exp(-dt * 8));

    const followEase = 1 - Math.exp(-dt * 9.0);
    camRig.focus.lerp(player.getPosition(), followEase);

    if (state.shake > 0) {
      state.shake = Math.max(0, state.shake - dt * 2.4);
    }
    applyCameraTransform(camRig.focus, state.shake);

    syncHud();
  } else {
    // Keep character breathing smoothly on Title / End screens + cinematic orbit
    player.updateIdlePreview(dt);
    const t = now * 0.00025;
    camera.position.set(Math.sin(t) * 20, 15.5, Math.cos(t) * 20);
    camera.lookAt(0, 1.2, 0);
  }

  arena.update(worldDt, now * 0.001);
  renderFrame();
}

// === Boot ===
async function boot() {
  await arena.build();
  player.attachScultaCompanion();
  const loaded = await player.tryAutoLoadAllGlbs();
  const names = CHARACTER_ORDER.filter((id) => loaded[id]).map((id) => CHARACTERS[id].name);
  ui.syncHint.textContent = names.length > 0
    ? `✅ 已自动载入你的 3D 角色模型：${names.join(' / ')}`
    : '💡 当前使用 S.V.L 风格化替身预览；将 Tripo3D/混元 3D 导出的 .glb 放入 characters/*/glb/ 或点击上方按钮即可即时换装！';
  requestAnimationFrame(animate);
}

if (import.meta.env.DEV) {
  window.__svlDev = {
    state,
    enemies,
    player,
    skills,
    style,
    bloomPass,
    spawnEnemy: (type, wave = state.wave, atPos = null) => enemies.spawnEnemy(type, wave, atPos, state.stage),
    startStage2: () => startRun(2, false),
    jumpToBoss: () => {
      state.wave = 5;
      state.elapsed = Math.max(state.elapsed, 115);
      if (!enemies.boss) {
        state.bossSpawned = true;
        enemies.spawnEnemy(state.stage === 2 ? 'arbiter' : 'boss', 5, null, state.stage);
      }
      syncHud();
    },
  };
}

boot();
