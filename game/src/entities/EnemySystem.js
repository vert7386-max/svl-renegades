import * as THREE from 'three';
import { ARENA_RADIUS } from '../scene/ArenaBuilder.js';

// Per-type visual config for the Sculta-sculpted Nightshade clockwork bestiary
const TYPE_VIS = {
  stalker: { template: 'enemyStalker', scale: 1.0, bar: { w: 0.9, h: 1.95 }, shards: 9, palette: [0xa855f7, 0x6b21a8, 0xf43f5e, 0xd4a24c] },
  caster: { template: 'enemyCaster', scale: 1.0, bar: { w: 0.95, h: 2.35 }, shards: 10, palette: [0xf43f5e, 0x4a0d33, 0xfbbf24] },
  sentinel: { template: 'enemySentinel', scale: 1.08, bar: { w: 1.35, h: 2.6, elite: true }, shards: 16, palette: [0xd4a24c, 0x1e202d, 0xf43f5e, 0x6b7280] },
  boss: { template: 'enemyBoss', scale: 1.0, bar: null, shards: 70, palette: [0xf43f5e, 0xa855f7, 0xfbbf24, 0x2a0a1e] },
  arbiter: { template: 'enemyArbiter', scale: 1.02, bar: null, shards: 90, palette: [0x3b82f6, 0xf43f5e, 0xfbbf24, 0x1e1b4b] },
};

const isBossType = (t) => t === 'boss' || t === 'arbiter';
const BOSS_MAX_HP = 4200;
const ARBITER_MAX_HP = 5600;

export class EnemySystem {
  constructor(scene, arena, onBossUpdate) {
    this.scene = scene;
    this.arena = arena;
    this.onBossUpdate = onBossUpdate || (() => {});
    this.camera = null;
    this.audio = null;
    this.enemies = [];
    this.enemyProjectiles = [];
    this.pickups = [];
    this.shards = [];
    this.fx = [];
    this.telegraphs = [];
    this.boss = null;
    this.spawnAccum = 0;
    this._lastShatterSfx = 0;

    // Shared geometries / materials (never disposed per-instance)
    this._barBgGeo = new THREE.PlaneGeometry(1, 0.17);
    this._barFillGeo = new THREE.PlaneGeometry(1, 0.1).translate(0.5, 0, 0);
    const barMat = (color, opacity) => new THREE.MeshBasicMaterial({
      color, transparent: true, opacity, depthTest: false, depthWrite: false,
    });
    this._barBgMat = barMat(0x070a14, 0.78);
    this._barFillMat = barMat(0xf43f5e, 0.95);
    this._barFillEliteMat = barMat(0xfbbf24, 0.95);

    this._shardGeos = [new THREE.TetrahedronGeometry(0.13, 0), new THREE.OctahedronGeometry(0.1, 0)];
    this._shardMats = new Map();

    this._fxRingGeo = new THREE.RingGeometry(0.62, 0.8, 40);
    this._fxPillarGeo = new THREE.CylinderGeometry(0.5, 0.8, 1, 16, 1, true);

    this._orbCoreGeo = new THREE.SphereGeometry(0.17, 12, 10);
    this._orbGlowGeo = new THREE.SphereGeometry(0.34, 12, 10);
    this._orbCoreMat = new THREE.MeshBasicMaterial({ color: 0xffd6e2 });
    this._orbGlowMat = new THREE.MeshBasicMaterial({
      color: 0xf43f5e, transparent: true, opacity: 0.55, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    this._orbGlowBossMat = new THREE.MeshBasicMaterial({
      color: 0xa855f7, transparent: true, opacity: 0.6, blending: THREE.AdditiveBlending, depthWrite: false,
    });
  }

  setCamera(camera) {
    this.camera = camera;
  }

  setAudio(audio) {
    this.audio = audio;
  }

  reset() {
    this.enemies.forEach((e) => this._disposeEnemy(e));
    this.enemyProjectiles.forEach((p) => this.scene.remove(p.mesh));
    this.pickups.forEach((p) => this.scene.remove(p.mesh));
    this.shards.forEach((s) => this.scene.remove(s.mesh));
    this.fx.forEach((f) => { this.scene.remove(f.mesh); f.mesh.material.dispose(); });
    this.telegraphs.forEach((t) => this._disposeTelegraph(t));
    this.enemies = [];
    this.enemyProjectiles = [];
    this.pickups = [];
    this.shards = [];
    this.fx = [];
    this.telegraphs = [];
    this.boss = null;
    this.spawnAccum = 0;
    this.onBossUpdate(null);
  }

  // ---------- Model construction ----------
  _buildEnemyMesh(type) {
    const vis = TYPE_VIS[type];
    const template = this.arena.templates[vis.template];
    const outer = new THREE.Group();
    let visual;
    const mats = [];
    const parts = {};

    if (template) {
      visual = template.clone(true);
      visual.scale.setScalar(vis.scale);
      visual.traverse((obj) => {
        if (obj.isMesh && obj.material) {
          obj.material = obj.material.clone();
          obj.castShadow = true;
          if (obj.material.emissive) {
            mats.push({ m: obj.material, emissive: obj.material.emissive.clone(), intensity: obj.material.emissiveIntensity ?? 1 });
          }
        }
      });
      ['gear_ring', 'wings', 'clock_halo', 'blood_orb', 'chest_gear', 'halo_a', 'halo_b', 'clock_hands', 'eye', 'heart_core', 'astro_gear', 'astro_ring_blue', 'astro_ring_crimson', 'wing_blades', 'pendulums'].forEach((n) => {
        const o = visual.getObjectByName(n);
        if (o) parts[n] = o;
      });
    } else {
      const fb = this._buildFallbackMesh(type);
      visual = fb.group;
      mats.push({ m: fb.mat, emissive: fb.mat.emissive.clone(), intensity: fb.mat.emissiveIntensity ?? 1 });
    }

    outer.add(visual);
    return { group: outer, visual, mats, parts };
  }

  _buildFallbackMesh(type) {
    // Primitive stand-ins (only used if the Sculta .glb fails to load)
    const g = new THREE.Group();
    const geo = type === 'sentinel' ? new THREE.BoxGeometry(1.05, 1.35, 0.95)
      : type === 'caster' ? new THREE.ConeGeometry(0.48, 1.4, 8)
        : isBossType(type) ? new THREE.DodecahedronGeometry(1.45, 0)
          : new THREE.OctahedronGeometry(0.55, 0);
    const mat = new THREE.MeshStandardMaterial({ color: 0x1e0f28, emissive: 0xbe123c, emissiveIntensity: 0.7, roughness: 0.35 });
    const body = new THREE.Mesh(geo, mat);
    body.position.y = isBossType(type) ? 1.9 : 0.85;
    body.castShadow = true;
    g.add(body);
    return { group: g, mat };
  }

  _createHpBar(cfg) {
    const group = new THREE.Group();
    const bg = new THREE.Mesh(this._barBgGeo, this._barBgMat);
    bg.scale.set(cfg.w + 0.08, 1, 1);
    bg.renderOrder = 998;
    const fill = new THREE.Mesh(this._barFillGeo, cfg.elite ? this._barFillEliteMat : this._barFillMat);
    fill.position.set(-cfg.w / 2, 0, 0.001);
    fill.scale.set(cfg.w, 1, 1);
    fill.renderOrder = 999;
    group.add(bg, fill);
    group.visible = false;
    this.scene.add(group);
    return { group, fill, w: cfg.w, h: cfg.h };
  }

  // ---------- Spawning ----------
  spawnEnemy(type, wave, atPos = null, stage = 1) {
    let pos;
    if (atPos) {
      pos = atPos.clone();
    } else {
      const angle = Math.random() * Math.PI * 2;
      const dist = ARENA_RADIUS - 1.4;
      pos = new THREE.Vector3(Math.cos(angle) * dist, 0, Math.sin(angle) * dist);
    }
    const { group, visual, mats, parts } = this._buildEnemyMesh(type);
    group.position.set(pos.x, 0, pos.z);
    this.scene.add(group);

    const isBoss = isBossType(type);
    const scaleHp = (1 + (wave - 1) * 0.28) * (stage === 2 ? 1.32 : 1.0);
    const stats = type === 'arbiter'
      ? { hp: ARBITER_MAX_HP, speed: 2.8, radius: 2.0, dmg: 26, xp: 180 }
      : type === 'boss'
        ? { hp: BOSS_MAX_HP, speed: 2.6, radius: 1.85, dmg: 22, xp: 120 }
        : type === 'sentinel'
          ? { hp: Math.round(92 * scaleHp), speed: stage === 2 ? 2.85 : 2.6, radius: 0.85, dmg: 16, xp: 24 }
          : type === 'caster'
            ? { hp: Math.round(52 * scaleHp), speed: stage === 2 ? 3.55 : 3.3, radius: 0.65, dmg: 12, xp: 18 }
            : { hp: Math.round(42 * scaleHp), speed: stage === 2 ? 4.65 : 4.35, radius: 0.62, dmg: 11, xp: 12 };

    const vis = TYPE_VIS[type];
    const enemy = {
      type,
      mesh: group,
      visual,
      parts,
      mats,
      visState: 'normal',
      hp: stats.hp,
      maxHp: stats.hp,
      speed: stats.speed,
      radius: stats.radius,
      dmg: stats.dmg,
      xp: stats.xp,
      hitFlash: 0,
      freezeTimer: 0,
      knockVel: new THREE.Vector3(),
      shootCd: 1.8 + Math.random(),
      spawnT: 0,
      spawnDur: isBoss ? 1.3 : 0.38,
      seed: Math.random() * 10,
      orbBaseY: parts.blood_orb ? parts.blood_orb.position.y : 0,
      pendBaseY: parts.pendulums ? parts.pendulums.position.y : 0,
      hpBar: vis.bar ? this._createHpBar(vis.bar) : null,
      // Boss-only state
      phase: 1,
      rage: false,
      pendingPhase2: false,
      slamCd: 3.0,
      chargeT: 0,
      charge: 0,
      patternIdx: 0,
      rageScale: 1,
    };
    visual.scale.multiplyScalar(0.15);
    enemy.baseVisScale = vis.scale;
    this.enemies.push(enemy);

    if (isBoss) {
      this.boss = enemy;
      this.onBossUpdate(enemy);
      this._spawnFxPillar(pos, type === 'arbiter' ? 0x3b82f6 : 0xf43f5e, 10, 1.0, 2.5);
      this._spawnFxRing(pos, 7.0, type === 'arbiter' ? 0xfbbf24 : 0xa855f7, 0.9);
      this._spawnFxRing(pos, 4.5, 0xf43f5e, 0.7);
    } else {
      // Small Evernight portal swirl where each Nightshade crawls out
      this._spawnFxRing(pos, 1.5, stage === 2 ? 0x3b82f6 : 0x7c3aed, 0.45);
    }
    return enemy;
  }

  // ---------- Damage / status ----------
  damageEnemy(enemy, amount, knockDir = null, knockForce = 0, spawnDamagePop = null, colorHex = '#fff') {
    if (enemy.hp <= 0) return false;
    enemy.hp -= amount;
    enemy.hitFlash = 0.12;
    if (knockDir && knockForce > 0) {
      const resist = isBossType(enemy.type) ? 0.12 : enemy.type === 'sentinel' ? 0.35 : 1.0;
      enemy.knockVel.addScaledVector(knockDir, knockForce * resist);
    }
    if (spawnDamagePop) {
      spawnDamagePop(enemy.mesh.position, Math.round(amount), colorHex);
    }
    if (isBossType(enemy.type)) {
      if (enemy.phase === 1 && enemy.hp > 0 && enemy.hp <= enemy.maxHp * 0.5) {
        // Phase 2: Blood-Moon Rage / Arbiter Overdrive!
        enemy.phase = 2;
        enemy.rage = true;
        enemy.pendingPhase2 = true;
        enemy.speed = enemy.type === 'arbiter' ? 4.2 : 3.9;
        enemy.visState = 'dirty';
      }
      this.onBossUpdate(enemy.hp > 0 ? enemy : null);
    }
    if (enemy.hp <= 0) {
      this._killEnemy(enemy);
      return true;
    }
    return false;
  }

  freezeEnemy(enemy, duration) {
    enemy.freezeTimer = Math.max(enemy.freezeTimer, isBossType(enemy.type) ? duration * 0.45 : duration);
  }

  checkNearThreat(pos, extraMargin = 0) {
    for (const p of this.enemyProjectiles) {
      const d = Math.hypot(p.mesh.position.x - pos.x, p.mesh.position.z - pos.z);
      if (d <= 2.85 + extraMargin) return { kind: 'orb', pos: p.mesh.position };
    }
    for (const tg of this.telegraphs) {
      if (tg.delay - tg.t < 0.85) {
        const d = Math.hypot(tg.pos.x - pos.x, tg.pos.z - pos.z);
        if (d <= tg.radius + 1.45 + extraMargin) return { kind: 'telegraph', pos: tg.pos };
      }
    }
    for (const e of this.enemies) {
      if (e.hp <= 0 || e.freezeTimer > 0 || e.spawnT < e.spawnDur * 0.75) continue;
      const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
      if (d <= e.radius + 2.25 + extraMargin) return { kind: 'enemy', pos: e.mesh.position };
    }
    return null;
  }

  clearProjectilesInRadius(centerPos, radius, onCleared) {
    let cleared = 0;
    for (let i = this.enemyProjectiles.length - 1; i >= 0; i--) {
      const p = this.enemyProjectiles[i];
      const d = Math.hypot(p.mesh.position.x - centerPos.x, p.mesh.position.z - centerPos.z);
      if (d <= radius) {
        const pPos = p.mesh.position.clone();
        this.scene.remove(p.mesh);
        this.enemyProjectiles.splice(i, 1);
        cleared += 1;
        if (onCleared) onCleared(pPos);
      }
    }
    return cleared;
  }

  _disposeEnemy(enemy) {
    this.scene.remove(enemy.mesh);
    enemy.mats.forEach((b) => b.m.dispose());
    if (enemy.hpBar) this.scene.remove(enemy.hpBar.group);
  }

  _killEnemy(enemy) {
    const pos = enemy.mesh.position.clone();
    this._disposeEnemy(enemy);
    const idx = this.enemies.indexOf(enemy);
    if (idx !== -1) this.enemies.splice(idx, 1);

    const vis = TYPE_VIS[enemy.type];
    const isBoss = isBossType(enemy.type);
    this._spawnShatter(pos, vis.palette, vis.shards, isBoss ? 2.2 : enemy.type === 'sentinel' ? 1.25 : 1.0, isBoss ? 2.0 : 0.9);
    this._spawnFxRing(pos, isBoss ? 9 : enemy.type === 'sentinel' ? 2.6 : 1.9, vis.palette[0], isBoss ? 0.9 : 0.32);
    if (isBoss) {
      this._spawnFxPillar(pos, 0xfbbf24, 12, 1.4, 1.2);
      this._spawnFxRing(pos, 6, 0xa855f7, 0.7);
      this.telegraphs.forEach((t) => this._disposeTelegraph(t));
      this.telegraphs = [];
    }
    this._playShatterSfx(isBoss);

    if (enemy === this.boss) {
      this.boss = null;
      this.onBossUpdate(null);
    }

    // Drop Sculta Glitch Gear XP pickup (and occasional Velvet Sugar-Free Tomato Juice heal!)
    this._spawnPickup(pos, 'xp', enemy.xp);
    if (Math.random() < (enemy.type === 'sentinel' ? 0.35 : 0.12)) {
      const offset = pos.clone().add(new THREE.Vector3((Math.random() - 0.5) * 1.1, 0, (Math.random() - 0.5) * 1.1));
      this._spawnPickup(offset, 'heal', 26);
    }
  }

  _playShatterSfx(big) {
    if (!this.audio || !this.audio.playShatter) return;
    const now = performance.now();
    if (!big && now - this._lastShatterSfx < 55) return;
    this._lastShatterSfx = now;
    this.audio.playShatter(big);
  }

  // ---------- VFX helpers ----------
  _shardMat(color) {
    if (!this._shardMats.has(color)) {
      this._shardMats.set(color, new THREE.MeshBasicMaterial({ color }));
    }
    return this._shardMats.get(color);
  }

  _spawnShatter(pos, palette, count, power = 1, yBase = 0.9) {
    for (let i = 0; i < count; i++) {
      if (this.shards.length > 340) break;
      const mesh = new THREE.Mesh(
        this._shardGeos[i % 2],
        this._shardMat(palette[i % palette.length])
      );
      const sc = (0.7 + Math.random() * 0.9) * (power > 1.5 ? 1.8 : 1);
      mesh.scale.setScalar(sc);
      mesh.position.set(
        pos.x + (Math.random() - 0.5) * 0.5 * power,
        yBase + Math.random() * 0.8 * power,
        pos.z + (Math.random() - 0.5) * 0.5 * power
      );
      const a = Math.random() * Math.PI * 2;
      const sp = (2.2 + Math.random() * 3.6) * power;
      this.scene.add(mesh);
      const life = 0.65 + Math.random() * 0.45;
      this.shards.push({
        mesh,
        vel: new THREE.Vector3(Math.cos(a) * sp, (3 + Math.random() * 4.5) * Math.min(1.6, power), Math.sin(a) * sp),
        spin: new THREE.Vector3(Math.random() * 14 - 7, Math.random() * 14 - 7, Math.random() * 14 - 7),
        life,
        maxLife: life,
        baseScale: sc,
      });
    }
  }

  _spawnFxRing(pos, radius, color, dur = 0.4) {
    const mat = new THREE.MeshBasicMaterial({
      color, side: THREE.DoubleSide, transparent: true, opacity: 0.9, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    const mesh = new THREE.Mesh(this._fxRingGeo, mat);
    mesh.rotation.x = -Math.PI / 2;
    mesh.position.set(pos.x, 0.09, pos.z);
    mesh.scale.setScalar(0.25);
    this.scene.add(mesh);
    this.fx.push({ mesh, life: dur, maxLife: dur, from: 0.25, to: radius / 0.8, baseOpacity: 0.9, kind: 'ring' });
  }

  _spawnFxPillar(pos, color, height = 7, dur = 0.5, radius = 1.0) {
    const mat = new THREE.MeshBasicMaterial({
      color, side: THREE.DoubleSide, transparent: true, opacity: 0.8, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    const mesh = new THREE.Mesh(this._fxPillarGeo, mat);
    mesh.position.set(pos.x, height / 2, pos.z);
    mesh.scale.set(radius, height, radius);
    this.scene.add(mesh);
    this.fx.push({ mesh, life: dur, maxLife: dur, radius, height, baseOpacity: 0.8, kind: 'pillar' });
  }

  _spawnPickup(pos, kind, value) {
    let mesh;
    if (kind === 'heal' && this.arena.templates.tomatoFlask) {
      mesh = this.arena.templates.tomatoFlask.clone();
      mesh.scale.setScalar(1.1);
    } else if (kind === 'xp' && this.arena.templates.glitchGear) {
      mesh = this.arena.templates.glitchGear.clone();
      mesh.scale.setScalar(0.62);
      mesh.rotation.x = 0.55;
    } else {
      mesh = new THREE.Mesh(
        new THREE.OctahedronGeometry(kind === 'heal' ? 0.34 : 0.25),
        new THREE.MeshBasicMaterial({ color: kind === 'heal' ? 0xf43f5e : 0x00e6a8 })
      );
    }
    mesh.position.set(pos.x, 0.45, pos.z);
    this.scene.add(mesh);
    this.pickups.push({ kind, value, mesh, age: 0 });
  }

  _fireEnemyOrb(origin, dir, speed = 8.2, dmg = 13, isBoss = false) {
    const mesh = new THREE.Mesh(this._orbCoreGeo, this._orbCoreMat);
    const glow = new THREE.Mesh(this._orbGlowGeo, isBoss ? this._orbGlowBossMat : this._orbGlowMat);
    mesh.add(glow);
    mesh.position.set(origin.x, 0.95, origin.z);
    this.scene.add(mesh);
    this.enemyProjectiles.push({
      mesh,
      glow,
      vel: dir.clone().normalize().multiplyScalar(speed),
      dmg,
      life: 4.0,
    });
  }

  // ---------- Boss telegraphed AoE ----------
  _spawnTelegraph(center, radius, delay, dmg) {
    const r = Math.hypot(center.x, center.z);
    const maxR = ARENA_RADIUS - 1.0;
    if (r > maxR) center.multiplyScalar(maxR / r);
    const g = new THREE.Group();
    g.position.set(center.x, 0.07, center.z);
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xff2d55, side: THREE.DoubleSide, transparent: true, opacity: 0.9, depthWrite: false });
    const ring = new THREE.Mesh(new THREE.RingGeometry(radius - 0.15, radius, 56), ringMat);
    ring.rotation.x = -Math.PI / 2;
    const fillMat = new THREE.MeshBasicMaterial({ color: 0xe11d48, side: THREE.DoubleSide, transparent: true, opacity: 0.3, depthWrite: false });
    const fill = new THREE.Mesh(new THREE.CircleGeometry(radius, 56), fillMat);
    fill.rotation.x = -Math.PI / 2;
    fill.position.y = 0.005;
    fill.scale.setScalar(0.05);
    g.add(ring, fill);
    this.scene.add(g);
    this.telegraphs.push({ group: g, ring, fill, t: 0, delay, radius, dmg, pos: center.clone() });
  }

  _disposeTelegraph(tg) {
    this.scene.remove(tg.group);
    tg.group.traverse((o) => {
      if (o.isMesh) {
        o.geometry.dispose();
        o.material.dispose();
      }
    });
  }

  _bossFire(e, dirToPlayer, elapsed) {
    const pos = e.mesh.position;
    const rage = e.rage;
    const pattern = e.patternIdx % (rage ? 3 : 2);
    e.patternIdx += 1;
    if (pattern === 0) {
      // Radial Blood-Moon ring
      const n = rage ? 18 : 12;
      for (let k = 0; k < n; k++) {
        const a = (k / n) * Math.PI * 2 + elapsed * 0.7;
        this._fireEnemyOrb(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 7.4, 16, true);
      }
    } else if (pattern === 1) {
      // Aimed fan volley
      const n = rage ? 7 : 5;
      const baseYaw = Math.atan2(dirToPlayer.x, dirToPlayer.z);
      for (let k = 0; k < n; k++) {
        const yaw = baseYaw + (k - (n - 1) / 2) * 0.2;
        this._fireEnemyOrb(pos, new THREE.Vector3(Math.sin(yaw), 0, Math.cos(yaw)), 9.8, 16, true);
      }
    } else {
      // Rage-only double offset spiral rings
      for (let layer = 0; layer < 2; layer++) {
        const n = 10;
        for (let k = 0; k < n; k++) {
          const a = (k / n) * Math.PI * 2 + layer * (Math.PI / n) + elapsed;
          this._fireEnemyOrb(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), layer === 0 ? 6.2 : 8.8, 16, true);
        }
      }
    }
    if (this.audio && this.audio.playBossVolley) this.audio.playBossVolley();
  }

  _updateBoss(e, dt, elapsed, playerPos, dirToPlayer, callbacks) {
    if (e.pendingPhase2) {
      e.pendingPhase2 = false;
      e.slamCd = 1.0;
      e.shootCd = 0.9;
      e.chargeT = 0;
      const pos = e.mesh.position;
      this._spawnFxRing(pos, 10, 0xf43f5e, 0.8);
      this._spawnFxRing(pos, 7, 0xa855f7, 0.65);
      for (let k = 0; k < 6; k++) {
        const a = (k / 6) * Math.PI * 2;
        this._spawnFxPillar(new THREE.Vector3(pos.x + Math.cos(a) * 3.6, 0, pos.z + Math.sin(a) * 3.6), e.type === 'arbiter' ? 0x3b82f6 : 0xe11d48, 8, 0.8, 0.7);
      }
      if (e.type === 'arbiter') {
        for (let k = 0; k < 2; k++) {
          const a = k * Math.PI;
          this.spawnEnemy('sentinel', 5, new THREE.Vector3(pos.x + Math.cos(a) * 4.0, 0, pos.z + Math.sin(a) * 4.0), 2);
          this.spawnEnemy('caster', 5, new THREE.Vector3(pos.x + Math.sin(a) * 4.0, 0, pos.z - Math.cos(a) * 4.0), 2);
        }
      } else {
        for (let k = 0; k < 4; k++) {
          const a = (k / 4) * Math.PI * 2 + 0.4;
          this.spawnEnemy('stalker', 5, new THREE.Vector3(pos.x + Math.cos(a) * 3.2, 0, pos.z + Math.sin(a) * 3.2), 1);
        }
      }
      this.enemyProjectiles.forEach((p) => this.scene.remove(p.mesh));
      this.enemyProjectiles = [];
      if (callbacks.onShake) callbacks.onShake(0.6);
      if (callbacks.onBossPhase2) callbacks.onBossPhase2(e.type);
      if (this.audio && this.audio.playBossRoar) this.audio.playBossRoar();
    }

    if (e.spawnT < e.spawnDur) return;

    // 1. Falling Clock-Bell / Judgement slams: red ground circles that detonate after a wind-up
    e.slamCd -= dt;
    if (e.slamCd <= 0) {
      const rage = e.rage;
      const isArbiter = e.type === 'arbiter';
      e.slamCd = rage ? (isArbiter ? 2.9 : 3.4) : (isArbiter ? 4.2 : 5.0);
      const radius = rage ? 3.2 : 3.5;
      const delay = rage ? 0.92 : 1.15;
      this._spawnTelegraph(playerPos.clone(), radius, delay, rage ? 26 : 22);
      const extraCount = isArbiter ? (rage ? 3 : 1) : (rage ? 2 : 0);
      for (let k = 0; k < extraCount; k++) {
        const a = isArbiter ? (k / Math.max(1, extraCount)) * Math.PI * 2 + elapsed : Math.random() * Math.PI * 2;
        const off = new THREE.Vector3(Math.cos(a) * 4.4, 0, Math.sin(a) * 4.4);
        this._spawnTelegraph(playerPos.clone().add(off), radius, delay + 0.22 + k * 0.18, rage ? 26 : 22);
      }
      if (this.audio && this.audio.playBossCharge) this.audio.playBossCharge();
    }

    // 2. Charged barrage: 0.6s glowing wind-up tell, then fire a pattern
    if (e.chargeT > 0) {
      e.chargeT -= dt;
      e.charge = 1 - Math.max(0, e.chargeT) / 0.6;
      if (e.chargeT <= 0) {
        e.charge = 0;
        this._bossFire(e, dirToPlayer, elapsed);
        e.shootCd = e.rage ? 1.7 : 2.5;
      }
    } else {
      e.shootCd -= dt;
      if (e.shootCd <= 0) {
        e.chargeT = 0.6;
        this._spawnFxRing(e.mesh.position, 3.2, e.rage ? 0xf43f5e : 0xa855f7, 0.6);
      }
    }
  }

  _applyVisState(e) {
    let state = 'normal';
    if (e.hitFlash > 0) state = 'flash';
    else if (e.freezeTimer > 0) state = 'freeze';
    if (state === e.visState) return;
    e.visState = state;
    for (const b of e.mats) {
      if (state === 'flash') {
        b.m.emissive.setHex(0xffffff);
        b.m.emissiveIntensity = 1.1;
      } else if (state === 'freeze') {
        b.m.emissive.setHex(0x38bdf8);
        b.m.emissiveIntensity = 0.9;
      } else {
        b.m.emissive.copy(b.emissive);
        b.m.emissiveIntensity = b.intensity * (e.rage ? 1.8 : 1);
      }
    }
  }

  _animateEnemy(e, dt, elapsed, moving) {
    const p = e.parts;
    const t = elapsed + e.seed;
    // Spawn rise (ease-out-back) + hit squash + boss rage growth
    if (e.spawnT < e.spawnDur) e.spawnT += dt;
    const k = Math.min(1, e.spawnT / e.spawnDur);
    const back = 1 + 2.2 * Math.pow(k - 1, 3) + 1.2 * Math.pow(k - 1, 2);
    if (e.rage) e.rageScale += (1.14 - e.rageScale) * Math.min(1, dt * 3);
    const squash = 1 + Math.max(0, e.hitFlash) * 0.9;
    e.visual.scale.setScalar(e.baseVisScale * Math.max(0.15, back) * squash * e.rageScale);

    if (e.freezeTimer > 0) return;

    if (e.type === 'stalker') {
      e.visual.position.y = Math.sin(t * 4) * 0.12;
      e.visual.rotation.x = moving ? 0.16 : 0;
      if (p.gear_ring) p.gear_ring.rotation.y += dt * 3.4;
      if (p.wings) p.wings.scale.x = 1 + Math.sin(t * 14) * 0.2;
    } else if (e.type === 'caster') {
      if (p.clock_halo) p.clock_halo.rotation.z += dt * 1.5;
      if (p.blood_orb) {
        const charge = e.shootCd < 0.6 ? (0.6 - e.shootCd) / 0.6 : 0;
        p.blood_orb.position.y = e.orbBaseY + Math.sin(t * 3) * 0.06;
        p.blood_orb.rotation.y += dt * 3;
        p.blood_orb.scale.setScalar(1 + charge * 1.1);
      }
    } else if (e.type === 'sentinel') {
      e.visual.rotation.z = Math.sin(t * 5) * 0.05;
      e.visual.position.y = Math.abs(Math.sin(t * 5)) * 0.06;
      if (p.chest_gear) p.chest_gear.rotation.z += dt * 2.6;
    } else if (e.type === 'boss') {
      const spinBoost = (1 + e.charge * 5) * (e.rage ? 1.8 : 1);
      e.visual.position.y = Math.sin(t * 1.6) * 0.18;
      if (p.halo_a) p.halo_a.rotation.y += dt * 1.2 * spinBoost;
      if (p.halo_b) p.halo_b.rotation.z -= dt * 0.8 * spinBoost;
      if (p.clock_hands) p.clock_hands.rotation.z -= dt * (e.rage ? 5 : 1.5);
      if (p.wings) p.wings.scale.x = 1 + Math.sin(t * 3) * 0.08;
      if (p.eye) p.eye.scale.setScalar(1 + e.charge * 0.8);
    } else if (e.type === 'arbiter') {
      const spinBoost = (1 + e.charge * 5) * (e.rage ? 1.9 : 1);
      e.visual.position.y = Math.sin(t * 1.8) * 0.22;
      if (p.astro_gear) p.astro_gear.rotation.z += dt * 1.1 * spinBoost;
      if (p.astro_ring_blue) p.astro_ring_blue.rotation.z -= dt * 1.65 * spinBoost;
      if (p.astro_ring_crimson) p.astro_ring_crimson.rotation.y += dt * 2.1 * spinBoost;
      if (p.heart_core) {
        const beat = 1 + Math.abs(Math.sin(t * 4.8)) * 0.24 + e.charge * 0.45;
        p.heart_core.scale.setScalar(beat);
        p.heart_core.rotation.y += dt * 2.5;
      }
      if (p.wing_blades) p.wing_blades.scale.x = 1 + Math.sin(t * 3.4) * 0.08;
      if (p.pendulums) p.pendulums.position.y = e.pendBaseY + Math.sin(t * 2.6) * 0.16;
    }
  }

  // ---------- Main update ----------
  update(dt, elapsed, wave, playerPos, mods, callbacks, stage = 1) {
    // Continuous wave spawning (Stage 2 spawns denser casters & sentinels from Wave 1!)
    const maxActive = wave === 5 ? 14 : (stage === 2 ? 12 + wave * 5 : 10 + wave * 5);
    const spawnRate = wave === 5 ? 2.0 : Math.max(0.42, (stage === 2 ? 1.25 : 1.45) - wave * 0.2);
    this.spawnAccum += dt;
    if (this.spawnAccum >= spawnRate && this.enemies.length < maxActive) {
      this.spawnAccum = 0;
      const r = Math.random();
      const type = stage === 2
        ? (wave >= 2 && r < 0.26 ? 'sentinel' : r < 0.56 ? 'caster' : 'stalker')
        : (wave >= 3 && r < 0.22 ? 'sentinel' : wave >= 2 && r < 0.48 ? 'caster' : 'stalker');
      this.spawnEnemy(type, wave, null, stage);
    }

    // Update enemies
    const tmp = new THREE.Vector3();
    for (let i = this.enemies.length - 1; i >= 0; i--) {
      const e = this.enemies[i];
      if (!e) continue;
      if (e.hitFlash > 0) e.hitFlash -= dt;
      this._applyVisState(e);

      tmp.subVectors(playerPos, e.mesh.position);
      tmp.y = 0;
      const dist = tmp.length();
      if (dist > 0.01) tmp.divideScalar(dist);

      const spawning = e.spawnT < e.spawnDur;
      const moving = !spawning && e.freezeTimer <= 0;
      this._animateEnemy(e, dt, elapsed, moving);

      // HP bar billboard (only once damaged)
      if (e.hpBar) {
        const show = e.hp < e.maxHp && e.hp > 0;
        e.hpBar.group.visible = show;
        if (show) {
          e.hpBar.group.position.set(e.mesh.position.x, e.hpBar.h, e.mesh.position.z);
          if (this.camera) e.hpBar.group.quaternion.copy(this.camera.quaternion);
          e.hpBar.fill.scale.x = Math.max(0.001, e.hpBar.w * (e.hp / e.maxHp));
        }
      }

      if (isBossType(e.type)) {
        this._updateBoss(e, dt, elapsed, playerPos, tmp, callbacks);
      }

      if (e.freezeTimer > 0) {
        e.freezeTimer -= dt;
        continue;
      }
      if (spawning) continue;

      // Ranged caster keeps moderate distance and fires crimson orbs; boss slows while charging
      const moveScale = (e.type === 'caster' && dist < 8.5) ? 0.15
        : (isBossType(e.type) && e.chargeT > 0) ? 0.3 : 1.0;
      e.mesh.position.addScaledVector(tmp, e.speed * moveScale * dt);
      e.mesh.position.addScaledVector(e.knockVel, dt);
      e.knockVel.multiplyScalar(Math.max(0, 1 - dt * 10));
      e.mesh.rotation.y = Math.atan2(tmp.x, tmp.z);

      // Clamp to arena
      const rNow = Math.hypot(e.mesh.position.x, e.mesh.position.z);
      if (rNow > ARENA_RADIUS - 0.5) {
        e.mesh.position.x *= (ARENA_RADIUS - 0.5) / rNow;
        e.mesh.position.z *= (ARENA_RADIUS - 0.5) / rNow;
      }

      // Caster ranged attack (orb swells as a wind-up tell)
      if (e.type === 'caster') {
        e.shootCd -= dt;
        if (e.shootCd <= 0) {
          e.shootCd = 2.6;
          const origin = e.mesh.position.clone().addScaledVector(tmp, 0.6);
          this._fireEnemyOrb(origin, tmp, 8.6, e.dmg);
        }
      }

      // Contact damage to player
      if (dist < e.radius + 0.65) {
        callbacks.onPlayerHit(e.dmg);
      }
    }

    // Boss telegraph circles
    for (let i = this.telegraphs.length - 1; i >= 0; i--) {
      const tg = this.telegraphs[i];
      tg.t += dt;
      const k = Math.min(1, tg.t / tg.delay);
      tg.fill.scale.setScalar(Math.max(0.05, k));
      tg.fill.material.opacity = 0.22 + k * 0.28;
      tg.ring.material.opacity = 0.55 + 0.4 * Math.abs(Math.sin(tg.t * (10 + k * 16)));
      if (tg.t >= tg.delay) {
        const d = Math.hypot(playerPos.x - tg.pos.x, playerPos.z - tg.pos.z);
        if (d < tg.radius + 0.35) callbacks.onPlayerHit(tg.dmg);
        this._spawnFxPillar(tg.pos, 0xff2d55, 8, 0.45, tg.radius * 0.55);
        this._spawnFxRing(tg.pos, tg.radius * 1.25, 0xfbbf24, 0.4);
        this._spawnShatter(tg.pos, [0xf43f5e, 0xa855f7, 0xfbbf24], 8, 1.2, 0.2);
        if (callbacks.onShake) callbacks.onShake(0.3);
        if (this.audio && this.audio.playBossSlam) this.audio.playBossSlam();
        this._disposeTelegraph(tg);
        this.telegraphs.splice(i, 1);
      }
    }

    // Update enemy projectiles
    for (let i = this.enemyProjectiles.length - 1; i >= 0; i--) {
      const p = this.enemyProjectiles[i];
      p.life -= dt;
      p.mesh.position.addScaledVector(p.vel, dt);
      if (p.glow) p.glow.scale.setScalar(1 + Math.sin(elapsed * 18 + i) * 0.15);
      const d = Math.hypot(p.mesh.position.x - playerPos.x, p.mesh.position.z - playerPos.z);
      if (d < 0.75) {
        callbacks.onPlayerHit(p.dmg);
        p.life = 0;
      }
      if (p.life <= 0) {
        this.scene.remove(p.mesh);
        this.enemyProjectiles.splice(i, 1);
      }
    }

    // Death shards (gravity + bounce + shrink)
    for (let i = this.shards.length - 1; i >= 0; i--) {
      const s = this.shards[i];
      s.life -= dt;
      s.vel.y -= 16 * dt;
      s.mesh.position.addScaledVector(s.vel, dt);
      if (s.mesh.position.y < 0.06) {
        s.mesh.position.y = 0.06;
        s.vel.y *= -0.35;
        s.vel.x *= 0.6;
        s.vel.z *= 0.6;
      }
      s.mesh.rotation.x += s.spin.x * dt;
      s.mesh.rotation.y += s.spin.y * dt;
      s.mesh.rotation.z += s.spin.z * dt;
      s.mesh.scale.setScalar(Math.max(0.01, s.baseScale * (s.life / s.maxLife)));
      if (s.life <= 0) {
        this.scene.remove(s.mesh);
        this.shards.splice(i, 1);
      }
    }

    // Ground rings / pillars
    for (let i = this.fx.length - 1; i >= 0; i--) {
      const f = this.fx[i];
      f.life -= dt;
      const prog = 1 - Math.max(0, f.life) / f.maxLife;
      if (f.kind === 'ring') {
        f.mesh.scale.setScalar(f.from + (f.to - f.from) * (1 - Math.pow(1 - prog, 2)));
      } else {
        const r = f.radius * (1 - prog * 0.7);
        f.mesh.scale.set(r, f.height * (0.6 + prog * 0.4), r);
        f.mesh.position.y = f.mesh.scale.y / 2;
      }
      f.mesh.material.opacity = (1 - prog) * f.baseOpacity;
      if (f.life <= 0) {
        this.scene.remove(f.mesh);
        f.mesh.material.dispose();
        this.fx.splice(i, 1);
      }
    }

    // Update pickups (magnetic pull toward player!)
    for (let i = this.pickups.length - 1; i >= 0; i--) {
      const pk = this.pickups[i];
      pk.age += dt;
      pk.mesh.rotation.y += dt * 2.6;
      pk.mesh.position.y = 0.45 + Math.sin(elapsed * 4.5 + i) * 0.12;
      const dx = playerPos.x - pk.mesh.position.x;
      const dz = playerPos.z - pk.mesh.position.z;
      const d = Math.hypot(dx, dz);
      if (d < mods.pickupRadius) {
        const pull = 12.5 * dt;
        pk.mesh.position.x += (dx / Math.max(0.1, d)) * pull;
        pk.mesh.position.z += (dz / Math.max(0.1, d)) * pull;
      }
      if (d < 0.95) {
        callbacks.onPickup(pk.kind, pk.value);
        this.scene.remove(pk.mesh);
        this.pickups.splice(i, 1);
      } else if (pk.age > 28) {
        this.scene.remove(pk.mesh);
        this.pickups.splice(i, 1);
      }
    }
  }
}
