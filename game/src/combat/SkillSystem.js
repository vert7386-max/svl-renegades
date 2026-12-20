import * as THREE from 'three';

export class SkillSystem {
  constructor(scene, arena, audio) {
    this.scene = scene;
    this.arena = arena;
    this.audio = audio;

    this.projectiles = [];
    this.vfx = [];
    this.siphonMotes = [];
    this.orbitMeshes = [];
    this.attackTimer = 0;
    this.activeCooldown = 0;
    this.lunaComboStep = 0;
    this.styleCritBonus = 0;
    this.onHit = null;
    this.encoreState = null;
    this.orbitHitCooldowns = new WeakMap();
    this._butterflyGeo = this._buildButterflyWingGeos();
  }

  _buildButterflyWingGeos() {
    // Sculpted Gothic Swallowtail Bat-Butterfly wing pair (not flat squares!)
    const makeHalf = (s) => {
      const sh = new THREE.Shape();
      sh.moveTo(0, 0.04);
      sh.bezierCurveTo(s * 0.14, 0.24, s * 0.36, 0.34, s * 0.44, 0.22);
      sh.quadraticCurveTo(s * 0.36, 0.08, s * 0.40, -0.02);
      sh.quadraticCurveTo(s * 0.26, -0.04, s * 0.30, -0.24);
      sh.quadraticCurveTo(s * 0.14, -0.18, s * 0.08, -0.32);
      sh.quadraticCurveTo(s * 0.03, -0.14, 0, -0.10);
      return new THREE.ShapeGeometry(sh, 10);
    };
    return { left: makeHalf(-1), right: makeHalf(1) };
  }

  reset() {
    this.projectiles.forEach((p) => this.scene.remove(p.mesh));
    this.vfx.forEach((v) => this.scene.remove(v.mesh));
    this.siphonMotes.forEach((m) => this.scene.remove(m.mesh));
    this.orbitMeshes.forEach((m) => this.scene.remove(m));
    this.projectiles = [];
    this.vfx = [];
    this.siphonMotes = [];
    this.orbitMeshes = [];
    this.attackTimer = 0;
    this.activeCooldown = 0;
    this.lunaComboStep = 0;
    this.styleCritBonus = 0;
    this.encoreState = null;
  }

  _rollDamage(base, mods, bonusCrit = 0) {
    const crit = Math.random() < Math.min(0.95, mods.critChance + bonusCrit + this.styleCritBonus);
    return { dmg: base * mods.damageMult * (crit ? 1.8 : 1.0), crit };
  }

  spawnExtremeDodgePulse(pos) {
    this.spawnRingWave(pos, 5.2, 0x00e6a8, 0.42);
    this.spawnRingWave(pos, 3.4, 0xfde047, 0.32);
    const pillar = new THREE.Mesh(
      new THREE.CylinderGeometry(0.9, 1.35, 3.8, 20, 1, true),
      new THREE.MeshBasicMaterial({
        color: 0x00e6a8,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.72,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    pillar.position.set(pos.x, 1.9, pos.z);
    this.scene.add(pillar);
    this.vfx.push({ mesh: pillar, life: 0.36, maxLife: 0.36, targetScale: 1.55, spin: 4.0 });
  }

  spawnRingWave(pos, maxRadius, colorHex, dur = 0.35) {
    const mesh = new THREE.Mesh(
      new THREE.RingGeometry(0.45, 0.72, 42),
      new THREE.MeshBasicMaterial({ color: colorHex, side: THREE.DoubleSide, transparent: true, opacity: 0.9 })
    );
    mesh.rotation.x = -Math.PI / 2;
    mesh.position.set(pos.x, 0.14, pos.z);
    this.scene.add(mesh);
    this.vfx.push({ mesh, life: dur, maxLife: dur, targetScale: maxRadius / 0.7, spin: 2.5 });
  }

  spawnSlashArc(pos, yaw, colorHex, radius = 3.8) {
    const mesh = new THREE.Mesh(
      new THREE.RingGeometry(radius * 0.52, radius, 24, 1, -Math.PI * 0.42, Math.PI * 0.84),
      new THREE.MeshBasicMaterial({ color: colorHex, side: THREE.DoubleSide, transparent: true, opacity: 0.88 })
    );
    mesh.rotation.x = -Math.PI / 2;
    mesh.rotation.z = yaw - Math.PI / 2;
    mesh.position.set(pos.x, 0.95, pos.z);
    this.scene.add(mesh);
    this.vfx.push({ mesh, life: 0.22, maxLife: 0.22, targetScale: 1.25, spin: 0 });
  }

  _findNearestEnemy(origin, enemies, maxRange) {
    let best = null;
    let bestD = maxRange;
    for (const e of enemies) {
      const d = Math.hypot(e.mesh.position.x - origin.x, e.mesh.position.z - origin.z);
      if (d < bestD) {
        bestD = d;
        best = e;
      }
    }
    return best;
  }

  spawnPunchBurst(pos, dir, colorHex = 0xed70a7, comboStep = 0) {
    // Escalating 1-2-3 Boxing Combo Shock-Cone + Multi-Ring Impact!
    const isFinisher = comboStep >= 2;
    const scaleBoost = isFinisher ? 1.55 : comboStep === 1 ? 1.2 : 1.0;
    const perp = new THREE.Vector3(-dir.z, 0, dir.x);
    const rings = isFinisher
      ? [
          { offFwd: 1.35, offSide: 0.34, col: 0xfde047, sc: 2.6, dur: 0.24 },
          { offFwd: 2.15, offSide: 0, col: 0xf43f5e, sc: 3.6, dur: 0.30 },
          { offFwd: 2.85, offSide: -0.22, col: 0xff85c0, sc: 4.1, dur: 0.32 },
        ]
      : [
          { offFwd: 1.25, offSide: comboStep === 1 ? -0.28 : 0.28, col: 0xff85c0, sc: 2.0 * scaleBoost, dur: 0.20 },
          { offFwd: 1.85, offSide: comboStep === 1 ? 0.22 : -0.22, col: colorHex, sc: 2.75 * scaleBoost, dur: 0.26 },
        ];
    rings.forEach((b) => {
      const ring = new THREE.Mesh(
        new THREE.RingGeometry(0.20, 0.54, 24),
        new THREE.MeshBasicMaterial({
          color: b.col,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.94,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      ring.position.set(
        pos.x + dir.x * b.offFwd + perp.x * b.offSide,
        1.22,
        pos.z + dir.z * b.offFwd + perp.z * b.offSide
      );
      ring.lookAt(ring.position.x + dir.x * 4, 1.22, ring.position.z + dir.z * 4);
      this.scene.add(ring);
      this.vfx.push({ mesh: ring, life: b.dur, maxLife: b.dur, targetScale: b.sc, spin: 0 });
    });

    // Forward conical shock-streak representing fist air-blast
    const cone = new THREE.Mesh(
      new THREE.ConeGeometry(0.52 * scaleBoost, 2.65 * scaleBoost, 14, 1, true),
      new THREE.MeshBasicMaterial({
        color: isFinisher ? 0xfde047 : 0xf43f5e,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: isFinisher ? 0.72 : 0.58,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    cone.position.set(pos.x + dir.x * (2.0 * scaleBoost), 1.22, pos.z + dir.z * (2.0 * scaleBoost));
    cone.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.clone().normalize());
    this.scene.add(cone);
    this.vfx.push({ mesh: cone, life: isFinisher ? 0.26 : 0.20, maxLife: isFinisher ? 0.26 : 0.20, targetScale: 1.48, spin: 0 });

    if (isFinisher) {
      // Heavyweight KO ground crater shockwave!
      const impactPos = new THREE.Vector3(pos.x + dir.x * 2.4, 0, pos.z + dir.z * 2.4);
      this.spawnRingWave(impactPos, 4.4, 0xfde047, 0.34);
      this.spawnRingWave(impactPos, 3.2, 0xf43f5e, 0.28);
    }
  }

  _spawnFistPressureWave(origin, dir, baseDmg, mods, isFinisher = false, hitSet = new WeakSet()) {
    // Blazing crimson-pink / golden boxing air-pressure crescent that rockets forward so Luna NEVER whiffs mid-range!
    const g = new THREE.Group();
    const yaw = Math.atan2(dir.x, dir.z);

    const makeWave = (rIn, rOut, col, op, yOff) => {
      const m = new THREE.Mesh(
        new THREE.RingGeometry(rIn, rOut, 22, 1, -Math.PI * 0.36, Math.PI * 0.72),
        new THREE.MeshBasicMaterial({
          color: col,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: op,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      m.rotation.x = -Math.PI / 2;
      m.rotation.z = yaw - Math.PI / 2;
      m.position.y = yOff;
      return m;
    };

    const s = isFinisher ? 1.38 : 1.0;
    const outerArc = makeWave(0.62 * s, 1.25 * s, isFinisher ? 0xfde047 : 0xed70a7, 0.92, 0.0);
    const coreArc = makeWave(0.38 * s, 0.72 * s, 0xf43f5e, 0.88, 0.12);
    g.add(outerArc, coreArc);
    g.position.set(origin.x + dir.x * 1.1, 1.15, origin.z + dir.z * 1.1);
    this.scene.add(g);

    this.projectiles.push({
      kind: 'fist_wave',
      isFinisher,
      mesh: g,
      vel: dir.clone().normalize().multiplyScalar(isFinisher ? 26.0 : 23.5),
      dmg: baseDmg,
      mods,
      life: isFinisher ? 0.42 : 0.36,
      pierce: isFinisher ? 8 : 5,
      hitSet,
    });
  }

  spawnGothicSigil(pos, radius = 2.6, dur = 0.55, isBloodMoon = false) {
    // Rotating Gothic Vampire × Star-Track Blue Magic Circle (outer ring + hexagram twin triangles)
    const g = new THREE.Group();
    g.position.set(pos.x, 0.14, pos.z);
    const outerCol = isBloodMoon ? 0xe11d48 : 0x3b82f6;
    const innerCol = isBloodMoon ? 0x60a5fa : 0xa855f7;

    const ringOuter = new THREE.Mesh(
      new THREE.RingGeometry(radius * 0.88, radius, 48),
      new THREE.MeshBasicMaterial({
        color: outerCol,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.88,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    ringOuter.rotation.x = -Math.PI / 2;

    const ringInner = new THREE.Mesh(
      new THREE.RingGeometry(radius * 0.52, radius * 0.58, 36),
      new THREE.MeshBasicMaterial({
        color: innerCol,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.85,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    ringInner.rotation.x = -Math.PI / 2;

    // 6-pointed Gothic star (two inverted equilateral triangle rings)
    const makeTri = (rotY, col) => {
      const m = new THREE.Mesh(
        new THREE.RingGeometry(radius * 0.72, radius * 0.84, 3),
        new THREE.MeshBasicMaterial({
          color: col,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.72,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      m.rotation.x = -Math.PI / 2;
      m.rotation.z = rotY;
      return m;
    };

    g.add(ringOuter, ringInner, makeTri(0, outerCol), makeTri(Math.PI, innerCol));
    this.scene.add(g);
    this.vfx.push({ mesh: g, life: dur, maxLife: dur, targetScale: 1.18, spin: 3.4, isGroup: true });
  }

  spawnVampireBeam(fromPos, toPos, colorHex = 0xa855f7) {
    // Crimson-Violet Gothic Essence Tether flashing from Velvet to target!
    const a = new THREE.Vector3(fromPos.x, 1.25, fromPos.z);
    const b = new THREE.Vector3(toPos.x, 1.05, toPos.z);
    const diff = new THREE.Vector3().subVectors(b, a);
    const len = Math.max(0.2, diff.length());
    const beam = new THREE.Mesh(
      new THREE.CylinderGeometry(0.05, 0.14, len, 8, 1, true),
      new THREE.MeshBasicMaterial({
        color: colorHex,
        transparent: true,
        opacity: 0.85,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    beam.position.copy(a).addScaledVector(diff, 0.5);
    beam.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), diff.normalize());
    this.scene.add(beam);
    this.vfx.push({ mesh: beam, life: 0.22, maxLife: 0.22, targetScale: 1.0, spin: 0 });
  }

  spawnGothicPillar(pos, colorHex = 0xe11d48) {
    // Vertical Blood-Moon / Amethyst Shadow Pillar striking an enemy inside Velvet's sanctuary!
    const g = new THREE.Group();
    g.position.set(pos.x, 0.1, pos.z);
    const outer = new THREE.Mesh(
      new THREE.CylinderGeometry(0.55, 0.85, 6.2, 16, 1, true),
      new THREE.MeshBasicMaterial({
        color: colorHex,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.65,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    outer.position.y = 3.1;
    const core = new THREE.Mesh(
      new THREE.CylinderGeometry(0.18, 0.26, 6.5, 12, 1, true),
      new THREE.MeshBasicMaterial({
        color: 0x60a5fa,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.88,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    core.position.y = 3.25;
    g.add(outer, core);
    this.scene.add(g);
    this.vfx.push({ mesh: g, life: 0.42, maxLife: 0.42, targetScale: 1.25, spin: 5.5, isGroup: true });
  }

  spawnGothicBurst(pos) {
    // Dramatic crimson-violet + star-track blue impact burst when a vampire butterfly strikes!
    const g = new THREE.Group();
    g.position.set(pos.x, 1.05, pos.z);
    const ring = new THREE.Mesh(
      new THREE.RingGeometry(0.2, 0.68, 24),
      new THREE.MeshBasicMaterial({
        color: 0xa855f7,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.92,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    ring.rotation.x = -Math.PI / 2;
    const crossA = new THREE.Mesh(
      new THREE.PlaneGeometry(1.15, 0.14),
      new THREE.MeshBasicMaterial({ color: 0xf43f5e, side: THREE.DoubleSide, transparent: true, opacity: 0.9, blending: THREE.AdditiveBlending, depthWrite: false })
    );
    const crossB = crossA.clone();
    crossB.rotation.z = Math.PI / 2;
    crossA.rotation.x = -Math.PI / 2;
    crossB.rotation.x = -Math.PI / 2;
    g.add(ring, crossA, crossB);
    this.scene.add(g);
    this.vfx.push({ mesh: g, life: 0.28, maxLife: 0.28, targetScale: 1.85, spin: 6.0, isGroup: true });
  }

  _spawnSiphonMote(fromPos, healVal) {
    const mote = new THREE.Mesh(
      new THREE.OctahedronGeometry(0.18, 0),
      new THREE.MeshBasicMaterial({
        color: 0xf43f5e,
        transparent: true,
        opacity: 0.95,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    mote.position.set(fromPos.x, 1.15, fromPos.z);
    this.scene.add(mote);
    this.siphonMotes.push({ mesh: mote, healVal, life: 1.4, speed: 13.5 });
  }

  triggerActiveSkill(player, enemies, mods, onDamagePop, onKill, onShake, onHeal, onHitstop) {
    if (this.activeCooldown > 0) return false;
    const cfg = player.getActiveConfig();
    const pos = player.getPosition();
    this.activeCooldown = cfg.activeCooldown * mods.cdMult;
    const nearest = this._findNearestEnemy(pos, enemies.enemies, 14);
    const skillYaw = nearest
      ? Math.atan2(nearest.mesh.position.x - pos.x, nearest.mesh.position.z - pos.z)
      : null;
    player.triggerAttackAnim(true, skillYaw);

    if (cfg.id === 'luna') {
      // LM-07 Crushing Ground-Slam Shockwave: huge 7.2m AoE + stun + bullet-shatter + 1.1s Boxing Guard!
      const rad = 7.2 + mods.lunaRadius;
      player.invulnTimer = Math.max(player.invulnTimer, 1.1);
      const cleared = enemies.clearProjectilesInRadius(pos, 6.5, (bPos) => {
        this.spawnRingWave(bPos, 1.3, 0xed70a7, 0.24);
      });
      this.spawnRingWave(pos, rad, 0xfde047, 0.48);
      this.spawnRingWave(pos, rad * 0.82, 0xed70a7, 0.42);
      this.spawnRingWave(pos, rad * 0.55, 0xe11d48, 0.34);
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2;
        this.spawnPunchBurst(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 0xfde047, 1);
      }
      this.audio.playPunch(2);
      onShake(0.42);
      if (onHitstop) onHitstop(0.038);
      for (const e of [...enemies.enemies]) {
        const dx = e.mesh.position.x - pos.x;
        const dz = e.mesh.position.z - pos.z;
        const d = Math.hypot(dx, dz);
        if (d <= rad + e.radius) {
          enemies.freezeEnemy(e, 1.35);
          const { dmg, crit } = this._rollDamage(cfg.baseDamage * 3.4, mods, 0.2);
          const dir = new THREE.Vector3(dx, 0, dz).normalize();
          const killed = enemies.damageEnemy(e, dmg, dir, 18, onDamagePop, crit ? '#fde047' : '#fb7185');
          if (this.onHit) this.onHit('skill_luna');
          if (killed) onKill(e);
        }
      }
      if (cleared > 0) {
        onDamagePop(pos, `✦ 拳风碎弹 ×${cleared}`, '#fde047');
      }
      return true;
    }

    if (cfg.id === 'skyler') {
      // SKY Camera Flash: neon-green flash cone freezes enemies & deals glitch damage!
      const rad = 8.4;
      this.spawnRingWave(pos, rad, 0xa8ec45, 0.38);
      this.spawnRingWave(pos, rad * 0.6, 0x00e6a8, 0.3);
      this.audio.playShutter();
      onShake(0.24);
      for (const e of [...enemies.enemies]) {
        const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
        if (d <= rad + e.radius) {
          enemies.freezeEnemy(e, 2.4 + mods.freezeBonus);
          const { dmg, crit } = this._rollDamage(cfg.baseDamage * 1.9, mods);
          const killed = enemies.damageEnemy(e, dmg, null, 0, onDamagePop, crit ? '#fde047' : '#a8ec45');
          if (this.onHit) this.onHit('skill_skyler');
          if (killed) onKill(e);
        }
      }
      return true;
    }

    // Velvet: Blood-Moon × Star-Track Gothic Sanctuary!
    // Massive rotating magic sigil + vertical crimson-violet shadow pillars on enemies + life siphon + 10 flapping gothic butterflies!
    const rad = 7.4;
    this.spawnGothicSigil(pos, rad, 0.95, true);
    this.spawnRingWave(pos, rad, 0xa855f7, 0.52);
    this.audio.playButterfly();
    onShake(0.28);

    let siphoned = 0;
    for (const e of [...enemies.enemies]) {
      const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
      if (d <= rad + e.radius) {
        this.spawnGothicPillar(e.mesh.position, 0xe11d48);
        const { dmg, crit } = this._rollDamage(cfg.baseDamage * 2.1, mods);
        const killed = enemies.damageEnemy(e, dmg, null, 0, onDamagePop, crit ? '#fde047' : '#c084fc');
        if (this.onHit) this.onHit('skill_velvet');
        if (killed) onKill(e);
        if (siphoned < 6) {
          this._spawnSiphonMote(e.mesh.position, 3);
          siphoned += 1;
        }
      }
    }

    const total = 10 + mods.velvetButterflies;
    for (let i = 0; i < total; i++) {
      const a = (i / total) * Math.PI * 2;
      this._spawnButterfly(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), cfg.baseDamage * 1.4, mods, i % 2 === 0);
    }
    return true;
  }

  triggerSwapStrike(charId, player, enemies, mods, onDamagePop, onKill, onShake, onHeal) {
    // ZZZ-style Tag-In Assist Strike! Triggers bespoke signature burst on swap when ready.
    const pos = player.getPosition();
    const nearest = this._findNearestEnemy(pos, enemies.enemies, 15);
    const dir = nearest
      ? new THREE.Vector3(nearest.mesh.position.x - pos.x, 0, nearest.mesh.position.z - pos.z).normalize()
      : new THREE.Vector3(Math.sin(player.facingAngle), 0, Math.cos(player.facingAngle));
    const yaw = Math.atan2(dir.x, dir.z);

    player.consumeSwapStrike(charId);
    player.triggerAttackAnim(true, yaw);

    if (charId === 'luna') {
      // [1] LUNA Tag-In: LM-07 Seismic Boxing Counter + Stun + Bullet Crush + Squad Adrenaline!
      const rad = 7.5 + mods.lunaRadius;
      enemies.clearProjectilesInRadius(pos, 6.5, (bPos) => {
        this.spawnRingWave(bPos, 1.25, 0xed70a7, 0.24);
      });
      this.spawnRingWave(pos, rad, 0xfde047, 0.48);
      this.spawnRingWave(pos, rad * 0.74, 0xed70a7, 0.40);
      [0, Math.PI * 0.5, Math.PI, Math.PI * 1.5].forEach((a) => {
        this.spawnPunchBurst(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 0xfde047, 2);
      });
      this.audio.playSwapStrike('luna');
      onShake(0.42);
      for (const e of [...enemies.enemies]) {
        const dx = e.mesh.position.x - pos.x;
        const dz = e.mesh.position.z - pos.z;
        const d = Math.hypot(dx, dz);
        if (d <= rad + e.radius) {
          enemies.freezeEnemy(e, 1.1);
          const { dmg, crit } = this._rollDamage(38 * 2.65, mods, 0.2);
          const kdir = new THREE.Vector3(dx, 0, dz).normalize();
          const killed = enemies.damageEnemy(e, dmg, kdir, 19, onDamagePop, crit ? '#fde047' : '#ed70a7');
          if (this.onHit) this.onHit('swap_luna');
          if (killed) onKill(e);
        }
      }
      return {
        title: '⚡ 连携登场 · LUNA 震地破防重拳',
        sub: '震荡眩晕周围夜影怪 · 全队攻速 +30% (3.5s)',
        color: '#ed70a7',
      };
    }

    if (charId === 'skyler') {
      // [2] SKYLER Tag-In: 360° Cyber Electric Guitar Chord Nova + Erases Enemy Bullets!
      const clearRad = 10.5;
      const cleared = enemies.clearProjectilesInRadius(pos, clearRad, (bPos) => {
        this.spawnRingWave(bPos, 1.35, 0x00e6a8, 0.25);
      });
      this.spawnRingWave(pos, 8.2, 0x00e6a8, 0.45);
      this.spawnRingWave(pos, 6.0, 0xa8ec45, 0.35);
      this.spawnGuitarStrumBurst(pos, dir);
      this.spawnGuitarStrumBurst(pos, dir.clone().negate());
      this.audio.playSwapStrike('skyler');
      onShake(0.32);

      const chordCount = 6;
      for (let i = 0; i < chordCount; i++) {
        const a = (i / chordCount) * Math.PI * 2 + yaw;
        this._spawnGlitchWave(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 21 * 1.45, mods);
      }
      for (const e of [...enemies.enemies]) {
        const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
        if (d <= 6.8 + e.radius) {
          const { dmg, crit } = this._rollDamage(21 * 1.8, mods);
          const killed = enemies.damageEnemy(e, dmg, null, 0, onDamagePop, crit ? '#fde047' : '#00e6a8');
          if (this.onHit) this.onHit('swap_skyler');
          if (killed) onKill(e);
        }
      }
      if (cleared > 0) {
        onDamagePop(pos, `✦ 音浪清弹 ×${cleared}`, '#a8ec45');
      }
      return {
        title: '⚡ 连携登场 · SKYLER 360° 音浪清弹',
        sub: cleared > 0 ? `瞬间粉碎 ${cleared} 枚敌方弹幕 · 六向霓虹和弦斩` : '六向霓虹电吉他和弦斩 · 清场反制',
        color: '#00e6a8',
      };
    }

    // [3] VELVET Tag-In: Blood-Moon Gothic Sigil + Shadow Pillars + Vampiric Heal Siphon + 6 Butterflies!
    const rad = 7.2;
    this.spawnGothicSigil(pos, rad, 0.85, true);
    this.audio.playSwapStrike('velvet');
    onShake(0.30);
    let siphoned = 0;
    for (const e of [...enemies.enemies]) {
      const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
      if (d <= rad + e.radius) {
        if (siphoned < 5) this.spawnGothicPillar(e.mesh.position, 0xe11d48);
        const { dmg, crit } = this._rollDamage(16 * 2.1, mods);
        const killed = enemies.damageEnemy(e, dmg, null, 0, onDamagePop, crit ? '#fde047' : '#c084fc');
        if (this.onHit) this.onHit('swap_velvet');
        if (killed) onKill(e);
        if (siphoned < 5) {
          this._spawnSiphonMote(e.mesh.position, 3);
          siphoned += 1;
        }
      }
    }
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2 + yaw;
      this._spawnButterfly(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 16 * 1.35, mods, i % 2 === 0);
    }
    return {
      title: '⚡ 连携登场 · VELVET 血月暗影虹吸',
      sub: '哥特法阵暗影光柱 · 虹吸回血 + 6 蝠蝶齐射',
      color: '#60a5fa',
    };
  }

  triggerUltimate(player, enemies, mods, onDamagePop, onKill, onShake, onHeal, onHitstop) {
    // 「故障蝴蝶 · 三重共振」 — 3-Beat Trio Encore Concert! All 3 members perform live on stage!
    const pos = player.getPosition();
    player.startTrioEncore(2.85);
    this.audio.playUltimate();
    onShake(0.55);

    // Beat 1 (t = 0.0s): Opening Concert Curtain — Giant Tri-Color Sigil + Bullet Wipe + Trio Opening Volley!
    enemies.clearProjectilesInRadius(pos, 24, (bPos) => {
      this.spawnRingWave(bPos, 1.4, 0x00e6a8, 0.25);
    });
    this.spawnGothicSigil(pos, 13.5, 2.5, true);
    this.spawnRingWave(pos, 14.5, 0x00e6a8, 0.65);
    this.spawnRingWave(pos, 12.0, 0xed70a7, 0.58);
    this.spawnRingWave(pos, 9.5, 0x3b82f6, 0.50);

    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2;
      const d = new THREE.Vector3(Math.cos(a), 0, Math.sin(a));
      this._spawnGlitchWave(pos, d, 26, mods);
    }
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2 + 0.2;
      this._spawnButterfly(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 24, mods, i % 2 === 0);
    }
    for (const e of [...enemies.enemies]) {
      const dx = e.mesh.position.x - pos.x;
      const dz = e.mesh.position.z - pos.z;
      const dir = new THREE.Vector3(dx, 0, dz).normalize();
      const { dmg } = this._rollDamage(55, mods);
      const killed = enemies.damageEnemy(e, dmg, dir, 10, onDamagePop, '#00e6a8');
      if (this.onHit) this.onHit('ult');
      if (killed) onKill(e);
    }

    this.encoreState = {
      elapsed: 0,
      beat2Done: false,
      beat3Done: false,
      mods,
      onDamagePop,
      onKill,
      onShake,
      onHeal,
      onHitstop,
    };
  }

  spawnDashNova(pos, enemies, mods, onDamagePop, onKill) {
    this.spawnRingWave(pos, 3.8, 0x60a5fa, 0.3);
    for (const e of [...enemies.enemies]) {
      const d = Math.hypot(e.mesh.position.x - pos.x, e.mesh.position.z - pos.z);
      if (d < 3.8 + e.radius) {
        const { dmg } = this._rollDamage(26, mods);
        const killed = enemies.damageEnemy(e, dmg, null, 0, onDamagePop, '#60a5fa');
        if (this.onHit) this.onHit('dash');
        if (killed) onKill(e);
      }
    }
  }

  _spawnButterfly(origin, dir, baseDmg, mods, crimsonAccent = false) {
    // Sculpted glowing Gothic Bat-Butterfly (true swallowtail wings + core + additive radiance!)
    const g = new THREE.Group();
    const wingCol = crimsonAccent ? 0xa855f7 : 0x3b82f6;
    const innerCol = crimsonAccent ? 0xf43f5e : 0x93c5fd;

    const wingMat = new THREE.MeshBasicMaterial({
      color: wingCol,
      side: THREE.DoubleSide,
      transparent: true,
      opacity: 0.92,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const innerMat = new THREE.MeshBasicMaterial({
      color: innerCol,
      side: THREE.DoubleSide,
      transparent: true,
      opacity: 0.85,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });

    const lPivot = new THREE.Group();
    const lMain = new THREE.Mesh(this._butterflyGeo.left, wingMat);
    const lGlow = new THREE.Mesh(this._butterflyGeo.left, innerMat);
    lGlow.scale.setScalar(0.58);
    lPivot.add(lMain, lGlow);
    lPivot.rotation.x = Math.PI / 2;

    const rPivot = new THREE.Group();
    const rMain = new THREE.Mesh(this._butterflyGeo.right, wingMat);
    const rGlow = new THREE.Mesh(this._butterflyGeo.right, innerMat);
    rGlow.scale.setScalar(0.58);
    rPivot.add(rMain, rGlow);
    rPivot.rotation.x = Math.PI / 2;

    const body = new THREE.Mesh(
      new THREE.OctahedronGeometry(0.08, 0),
      new THREE.MeshBasicMaterial({ color: 0xf8fafc })
    );
    body.scale.set(0.6, 0.6, 2.2);

    g.add(lPivot, rPivot, body);
    g.scale.setScalar(1.25);
    g.position.set(origin.x, 1.32, origin.z);
    g.rotation.y = Math.atan2(dir.x, dir.z);
    this.scene.add(g);

    this.projectiles.push({
      kind: 'butterfly',
      mesh: g,
      lPivot,
      rPivot,
      trailTimer: 0,
      crimson: crimsonAccent,
      vel: dir.clone().normalize().multiplyScalar(15.2),
      dmg: baseDmg,
      mods,
      life: 2.35,
      pierce: 2,
      hitSet: new WeakSet(),
    });
  }

  spawnGuitarStrumBurst(pos, dir) {
    // Acoustic speaker-ring + neon equalizer chord burst radiating straight off Skyler's strummed guitar strings!
    const g = new THREE.Group();
    const ox = pos.x + dir.x * 0.75;
    const oz = pos.z + dir.z * 0.75;
    g.position.set(ox, 1.24, oz);
    g.lookAt(ox + dir.x * 5, 1.24, oz + dir.z * 5);

    const makeWaveRing = (rIn, rOut, col, zOff) => {
      const m = new THREE.Mesh(
        new THREE.RingGeometry(rIn, rOut, 28),
        new THREE.MeshBasicMaterial({
          color: col,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.9,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      m.position.z = zOff;
      return m;
    };

    g.add(
      makeWaveRing(0.24, 0.36, 0x00e6a8, 0.05),
      makeWaveRing(0.46, 0.56, 0xa8ec45, 0.22),
      makeWaveRing(0.64, 0.72, 0xed70a7, 0.38)
    );
    // 5 Neon Equalizer Soundwave Bars flashing horizontally across the guitar strum!
    const barCols = [0x00e6a8, 0xa8ec45, 0xed70a7, 0xa8ec45, 0x00e6a8];
    const barH = [0.35, 0.65, 0.90, 0.60, 0.38];
    for (let i = 0; i < 5; i++) {
      const bar = new THREE.Mesh(
        new THREE.PlaneGeometry(0.11, barH[i]),
        new THREE.MeshBasicMaterial({
          color: barCols[i],
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.92,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      bar.position.set((i - 2) * 0.22, 0, 0.12);
      g.add(bar);
    }

    this.scene.add(g);
    this.vfx.push({ mesh: g, life: 0.28, maxLife: 0.28, targetScale: 1.95, spin: 0, isGroup: true });
  }

  _spawnGlitchWave(origin, dir, baseDmg, mods) {
    // Triple-Layer Cyber Electric Guitar Soundwave Chord Arc + Oscillating Equalizer Bars!
    const g = new THREE.Group();
    const yaw = Math.atan2(dir.x, dir.z);

    const makeArc = (rIn, rOut, col, op, yOff) => {
      const m = new THREE.Mesh(
        new THREE.RingGeometry(rIn, rOut, 24, 1, -Math.PI * 0.42, Math.PI * 0.84),
        new THREE.MeshBasicMaterial({
          color: col,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: op,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      m.rotation.x = -Math.PI / 2;
      m.rotation.z = yaw - Math.PI / 2;
      m.position.y = yOff;
      return m;
    };

    const mainArc = makeArc(0.72, 1.38, 0x00e6a8, 0.92, 0.0);
    const limeArc = makeArc(0.45, 0.78, 0xa8ec45, 0.86, 0.14);
    const pinkChord = makeArc(1.25, 1.48, 0xed70a7, 0.80, -0.10);
    g.add(mainArc, limeArc, pinkChord);
    g.position.set(origin.x + dir.x * 0.85, 1.12, origin.z + dir.z * 0.85);
    this.scene.add(g);

    this.projectiles.push({
      kind: 'glitch_arc',
      mesh: g,
      vel: dir.clone().normalize().multiplyScalar(18.0),
      dmg: baseDmg,
      mods,
      life: 0.60,
      pierce: 6,
      hitSet: new WeakSet(),
    });
  }

  _syncOrbitGears(count) {
    while (this.orbitMeshes.length < count) {
      let mesh;
      if (this.arena.templates.glitchGear) {
        mesh = this.arena.templates.glitchGear.clone();
        mesh.scale.setScalar(1.35);
      } else {
        mesh = new THREE.Mesh(
          new THREE.TorusGeometry(0.35, 0.1, 8, 16),
          new THREE.MeshBasicMaterial({ color: 0x00e6a8 })
        );
      }
      this.scene.add(mesh);
      this.orbitMeshes.push(mesh);
    }
  }

  update(dt, elapsed, player, enemies, mods, onDamagePop, onKill, onShake, onHeal, onHitstop, onUltCharge) {
    if (this.activeCooldown > 0) this.activeCooldown = Math.max(0, this.activeCooldown - dt);

    const cfg = player.getActiveConfig();
    const pos = player.getPosition();

    // 0. Update 3-Beat Trio Encore Concert Sequencer (Beats 2 & 3!)
    if (this.encoreState) {
      const es = this.encoreState;
      es.elapsed += dt;
      if (!es.beat2Done && es.elapsed >= 0.92) {
        es.beat2Done = true;
        // Beat 2: Mid-Concert Crescendo — Synced Trio Volley (Luna Cones + Skyler Guitar Chords + Velvet Swarm)!
        this.audio.playScissor();
        this.audio.playPunch();
        es.onShake(0.42);
        this.spawnRingWave(pos, 12.5, 0xa8ec45, 0.55);
        this.spawnRingWave(pos, 10.0, 0xed70a7, 0.48);
        [0, Math.PI * 0.5, Math.PI, Math.PI * 1.5].forEach((a) => {
          this.spawnPunchBurst(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 0xed70a7);
        });
        for (let i = 0; i < 6; i++) {
          const a = (i / 6) * Math.PI * 2 + 0.52;
          this._spawnGlitchWave(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 30, es.mods);
        }
        for (let i = 0; i < 10; i++) {
          const a = (i / 10) * Math.PI * 2;
          this._spawnButterfly(pos, new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), 26, es.mods, i % 2 === 1);
        }
      }
      if (!es.beat3Done && es.elapsed >= 1.88) {
        es.beat3Done = true;
        // Beat 3: GRAND ENCORE FINALE — Screen-Wide Tri-Color Detonation + Gothic Pillars + Encore Heal!
        this.audio.playUltimate();
        es.onShake(0.75);
        if (es.onHitstop) es.onHitstop(0.065);
        this.spawnRingWave(pos, 20.0, 0x00e6a8, 0.78);
        this.spawnRingWave(pos, 17.0, 0xed70a7, 0.68);
        this.spawnRingWave(pos, 14.0, 0x3b82f6, 0.58);
        this.spawnGothicSigil(pos, 15.0, 1.15, true);
        enemies.clearProjectilesInRadius(pos, 24);
        let pillars = 0;
        for (const e of [...enemies.enemies]) {
          if (pillars < 8) {
            this.spawnGothicPillar(e.mesh.position, pillars % 2 === 0 ? 0xe11d48 : 0x3b82f6);
            pillars += 1;
          }
          const dx = e.mesh.position.x - pos.x;
          const dz = e.mesh.position.z - pos.z;
          const dir = new THREE.Vector3(dx, 0, dz).normalize();
          const { dmg } = this._rollDamage(165, es.mods);
          const killed = enemies.damageEnemy(e, dmg, dir, 20, es.onDamagePop, '#fde047');
          if (this.onHit) this.onHit('ult');
          if (killed) es.onKill(e);
        }
        if (es.onHeal) es.onHeal(20, '三重共振回复');
      }
      if (es.elapsed >= 2.85) {
        this.encoreState = null;
      }
    }

    // 1. Auto-attack targeting nearest Nightshade enemy
    this.attackTimer -= dt;
    if (this.attackTimer <= 0 && enemies.enemies.length > 0) {
      const target = this._findNearestEnemy(pos, enemies.enemies, cfg.attackRange + 3.0);
      if (target) {
        const adrenMult = player.swapAdrenalineTimer > 0 ? 1.30 : 1.0;
        this.attackTimer = cfg.attackInterval / (mods.fireRateMult * adrenMult);
        const dir = new THREE.Vector3(target.mesh.position.x - pos.x, 0, target.mesh.position.z - pos.z).normalize();
        const yaw = Math.atan2(dir.x, dir.z);
        player.triggerAttackAnim(false, yaw);

        if (cfg.id === 'luna') {
          // 1-2-3 Escalating Boxing Combo (Jab -> Cross -> Crushing KO Finisher!) + Piercing Fist-Pressure Wave!
          const step = this.lunaComboStep;
          this.lunaComboStep = (this.lunaComboStep + 1) % 3;
          const isFinisher = step === 2;
          this.audio.playPunch(step);
          this.spawnPunchBurst(pos, dir, isFinisher ? 0xfde047 : 0xff5ca8, step);

          const reach = (isFinisher ? 6.6 : 5.5) + mods.lunaRadius * 0.8;
          const dmgMult = step === 0 ? 1.0 : step === 1 ? 1.25 : 2.15;
          const knockForce = step === 0 ? 3.5 : step === 1 ? 5.2 : 13.5;
          const meleeHits = new WeakSet();
          let hitCount = 0;

          for (const e of [...enemies.enemies]) {
            const toE = new THREE.Vector3(e.mesh.position.x - pos.x, 0, e.mesh.position.z - pos.z);
            const d = toE.length();
            if (d <= reach + e.radius) {
              toE.normalize();
              if (toE.dot(dir) > (isFinisher ? -0.35 : -0.1) || d < 2.6) {
                meleeHits.add(e);
                hitCount += 1;
                if (isFinisher) enemies.freezeEnemy(e, 0.55);
                const { dmg, crit } = this._rollDamage(cfg.baseDamage * dmgMult, mods, isFinisher ? 0.25 : 0);
                const popCol = crit ? '#fde047' : isFinisher ? '#fb7185' : '#ed70a7';
                const killed = enemies.damageEnemy(e, dmg, toE, knockForce, onDamagePop, popCol);
                if (this.onHit) this.onHit(isFinisher ? 'punch_finisher' : 'punch');
                if (killed) onKill(e);
              }
            }
          }
          if (isFinisher && hitCount > 0) {
            onShake(0.22);
            if (onHitstop) onHitstop(0.028);
            if (onHeal) onHeal(3, '战意回血');
            if (onUltCharge) onUltCharge(1.8);
          }
          // Launch forward piercing boxing air-pressure crescent so mid-range & casters NEVER escape Luna's fists!
          this._spawnFistPressureWave(pos, dir, cfg.baseDamage * (isFinisher ? 1.55 : 0.85), mods, isFinisher, meleeHits);
        } else if (cfg.id === 'skyler') {
          // Cyber Electric Guitar Power-Chord Strum -> Acoustic Equalizer Burst + Neon Soundwave Arcs!
          this.audio.playScissor();
          this.spawnGuitarStrumBurst(pos, dir);
          const arcs = 1 + mods.skylerExtraArc;
          for (let k = 0; k < arcs; k++) {
            const spread = (k - (arcs - 1) / 2) * 0.24;
            const d2 = dir.clone().applyAxisAngle(new THREE.Vector3(0, 1, 0), spread);
            this._spawnGlitchWave(pos, d2, cfg.baseDamage, mods);
          }
        } else {
          // Velvet: Gothic Magic Sigil + Crimson-Violet Shadow Tether + Flapping Bat-Butterfly Swarm!
          this.audio.playButterfly();
          this.spawnGothicSigil(pos, 1.95, 0.38, false);
          this.spawnVampireBeam(pos, target.mesh.position, 0xa855f7);
          const bolts = 3 + mods.velvetButterflies;
          for (let k = 0; k < bolts; k++) {
            const spread = (k - (bolts - 1) / 2) * 0.36;
            const d2 = dir.clone().applyAxisAngle(new THREE.Vector3(0, 1, 0), spread);
            this._spawnButterfly(pos, d2, cfg.baseDamage, mods, k === Math.floor(bolts / 2));
          }
        }
      }
    }

    // 2. Orbiting Sculta Glitch Gears
    this._syncOrbitGears(mods.orbitGears);
    this.orbitMeshes.forEach((gear, idx) => {
      const a = elapsed * 3.8 + (idx / Math.max(1, this.orbitMeshes.length)) * Math.PI * 2;
      gear.position.set(pos.x + Math.cos(a) * 2.55, 0.9, pos.z + Math.sin(a) * 2.55);
      gear.rotation.y += dt * 7;
      for (const e of [...enemies.enemies]) {
        const last = this.orbitHitCooldowns.get(e) || 0;
        if (elapsed - last < 0.38) continue;
        const d = Math.hypot(e.mesh.position.x - gear.position.x, e.mesh.position.z - gear.position.z);
        if (d < e.radius + 0.65) {
          this.orbitHitCooldowns.set(e, elapsed);
          const { dmg } = this._rollDamage(18, mods);
          const dir = new THREE.Vector3(e.mesh.position.x - pos.x, 0, e.mesh.position.z - pos.z).normalize();
          const killed = enemies.damageEnemy(e, dmg, dir, 5.5, onDamagePop, '#00e6a8');
          if (this.onHit) this.onHit('orbit_gear');
          if (killed) onKill(e);
        }
      }
    });

    // 3. Update player projectiles (butterflies home cleanly toward nearest target!)
    for (let i = this.projectiles.length - 1; i >= 0; i--) {
      const p = this.projectiles[i];
      p.life -= dt;
      if (p.kind === 'butterfly') {
        const flap = Math.sin(elapsed * 30 + i * 1.7) * 0.72;
        if (p.lPivot && p.rPivot) {
          p.lPivot.rotation.z = 0.22 + flap;
          p.rPivot.rotation.z = -0.22 - flap;
        }
        const target = this._findNearestEnemy(p.mesh.position, enemies.enemies, 14);
        if (target) {
          const want = new THREE.Vector3(
            target.mesh.position.x - p.mesh.position.x,
            0,
            target.mesh.position.z - p.mesh.position.z
          ).normalize().multiplyScalar(16.2);
          p.vel.lerp(want, Math.min(1, dt * 6.8));
        }
        p.mesh.rotation.y = Math.atan2(p.vel.x, p.vel.z);
        p.mesh.position.y = 1.28 + Math.sin(elapsed * 14 + i) * 0.14;

        // Shimmering amethyst-blue stardust trail behind each butterfly
        p.trailTimer -= dt;
        if (p.trailTimer <= 0) {
          p.trailTimer = 0.055;
          const spark = new THREE.Mesh(
            new THREE.OctahedronGeometry(0.085, 0),
            new THREE.MeshBasicMaterial({
              color: p.crimson ? 0xf43f5e : 0x60a5fa,
              transparent: true,
              opacity: 0.75,
              blending: THREE.AdditiveBlending,
              depthWrite: false,
            })
          );
          spark.position.copy(p.mesh.position);
          this.scene.add(spark);
          this.vfx.push({ mesh: spark, life: 0.24, maxLife: 0.24, targetScale: 0.15, spin: 8 });
        }
      }

      p.mesh.position.addScaledVector(p.vel, dt);

      for (const e of [...enemies.enemies]) {
        if (p.hitSet.has(e)) continue;
        const hitR = p.kind === 'fist_wave' ? (p.isFinisher ? 1.6 : 1.2) : p.kind === 'glitch_arc' ? 1.35 : 0.85;
        const d = Math.hypot(e.mesh.position.x - p.mesh.position.x, e.mesh.position.z - p.mesh.position.z);
        if (d < e.radius + hitR) {
          p.hitSet.add(e);
          const { dmg, crit } = this._rollDamage(p.dmg, p.mods, p.kind === 'fist_wave' && p.isFinisher ? 0.2 : 0);
          const dir = p.vel.clone().normalize();
          const col = crit
            ? '#fde047'
            : p.kind === 'fist_wave'
              ? (p.isFinisher ? '#fb7185' : '#ff5ca8')
              : p.kind === 'glitch_arc'
                ? '#00e6a8'
                : '#c084fc';
          const kForce = p.kind === 'fist_wave' ? (p.isFinisher ? 9.5 : 4.2) : p.kind === 'glitch_arc' ? 7 : 3.5;
          if (p.kind === 'fist_wave' && p.isFinisher) enemies.freezeEnemy(e, 0.45);
          const killed = enemies.damageEnemy(e, dmg, dir, kForce, onDamagePop, col);
          if (this.onHit) this.onHit(p.kind);
          if (p.kind === 'butterfly') this.spawnGothicBurst(e.mesh.position);
          if (p.kind === 'fist_wave') {
            this.spawnRingWave(e.mesh.position, p.isFinisher ? 2.1 : 1.35, p.isFinisher ? 0xfde047 : 0xed70a7, 0.22);
          }
          if (killed) onKill(e);
          p.pierce -= 1;
          if (p.pierce <= 0) {
            p.life = 0;
            break;
          }
        }
      }

      if (p.life <= 0) {
        this.scene.remove(p.mesh);
        p.mesh.traverse((o) => {
          if (o.isMesh) {
            if (o.geometry && o.geometry !== this._butterflyGeo.left && o.geometry !== this._butterflyGeo.right) {
              o.geometry.dispose();
            }
            if (o.material) o.material.dispose();
          }
        });
        this.projectiles.splice(i, 1);
      }
    }

    // 4. Update Velvet's Vampiric Life-Siphon Motes homing back to player
    for (let i = this.siphonMotes.length - 1; i >= 0; i--) {
      const m = this.siphonMotes[i];
      m.life -= dt;
      const toP = new THREE.Vector3(pos.x - m.mesh.position.x, 1.25 - m.mesh.position.y, pos.z - m.mesh.position.z);
      const dist = toP.length();
      if (dist < 0.85 || m.life <= 0) {
        if (dist < 1.2 && onHeal) onHeal(m.healVal);
        this.scene.remove(m.mesh);
        m.mesh.geometry.dispose();
        m.mesh.material.dispose();
        this.siphonMotes.splice(i, 1);
      } else {
        m.mesh.position.addScaledVector(toP.normalize(), m.speed * dt);
        m.mesh.rotation.y += dt * 10;
        m.mesh.rotation.x += dt * 7;
      }
    }

    // 5. Update VFX rings/slashes/gothic sigils & pillars (supports both Mesh and Group!)
    for (let i = this.vfx.length - 1; i >= 0; i--) {
      const v = this.vfx[i];
      v.life -= dt;
      if (v.life <= 0) {
        this.scene.remove(v.mesh);
        v.mesh.traverse((o) => {
          if (o.isMesh) {
            if (o.geometry) o.geometry.dispose();
            if (o.material) o.material.dispose();
          }
        });
        this.vfx.splice(i, 1);
      } else {
        const prog = 1 - v.life / v.maxLife;
        v.mesh.scale.setScalar(1 + prog * (v.targetScale - 1));
        const op = (1 - prog) * 0.9;
        if (v.isGroup) {
          v.mesh.traverse((o) => {
            if (o.isMesh && o.material) o.material.opacity = op;
          });
          if (v.spin) v.mesh.rotation.y += dt * v.spin;
        } else {
          if (v.mesh.material) v.mesh.material.opacity = op;
          if (v.spin) v.mesh.rotation.z += dt * v.spin;
        }
      }
    }
  }
}
