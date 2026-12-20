import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';

export const ARENA_RADIUS = 19.5;

export class ArenaBuilder {
  constructor(scene) {
    this.scene = scene;
    this.loader = new GLTFLoader();
    this.stage = 1;
    this.stage1Group = new THREE.Group();
    this.stage2Group = new THREE.Group();
    this.sharedGroup = new THREE.Group();
    this.scene.add(this.stage1Group, this.stage2Group, this.sharedGroup);
    this.stage2Group.visible = false;

    this.gearCenterpiece = null;
    this.floatingRings = [];
    this.rainPoints = null;
    this.evernightMode = false;
    this.riftBlend = 0;

    // Stage 1 Concert Rooftop elements
    this.neonSigns = [];
    this.stageBeams = [];
    this.eqPylons = [];
    this.stage1Arches = [];
    this.invertedTowers = [];
    this.rainRipples = [];
    this.ambientDust = null;
    this.bloodMoon = null;
    this.borderRing = null;
    this.riftCoreMesh = null;

    // Stage 2 Blackrock Gothic Cathedral Sanctuary elements
    this.s2CoreSigil = null;
    this.s2RiverRing = null;
    this.s2HeartMonument = null;
    this.s2Flames = [];
    this.sanctuaryZone = { group: null, ringMat: null, colMat: null, active: false, timer: 2.5, x: 0, z: -4, radius: 3.4 };

    this.templates = {
      skyCamera: null,
      tomatoFlask: null,
      glitchGear: null,
      cyberGuitar: null,
      enemyStalker: null,
      enemyCaster: null,
      enemySentinel: null,
      enemyBoss: null,
      enemyArbiter: null,
    };

    // Lights stored for smooth Stage 1 / Stage 2 / Evernight color transitions
    this.hemiLight = null;
    this.dirLight = null;
    this.rimPink = null;
    this.rimGreen = null;
    this.rimBlue = null;

    this._baseColors = {
      bgS1: new THREE.Color(0x0c1122),
      bgS1Rift: new THREE.Color(0x21081a),
      bgS2: new THREE.Color(0x0e0620),
      bgS2Rift: new THREE.Color(0x240519),
      hemiS1: new THREE.Color(0xa8cbff),
      hemiS1Rift: new THREE.Color(0xf43f5e),
      hemiS2: new THREE.Color(0x818cf8),
      dirS1: new THREE.Color(0xdbeafe),
      dirS1Rift: new THREE.Color(0xfda4af),
      dirS2: new THREE.Color(0xc4b5fd),
      moonNormal: new THREE.Color(0xcbd5e1),
      moonRift: new THREE.Color(0xf43f5e),
      moonHaloNormal: new THREE.Color(0x3b82f6),
      moonHaloRift: new THREE.Color(0xe11d48),
      tmpColor: new THREE.Color(),
    };
  }

  async build() {
    this._setupLighting();
    this._buildStage1Rooftop();
    this._buildStage2Cathedral();
    this._buildSharedSky();
    await this._loadScultaAssets();
  }

  _setupLighting() {
    this.scene.background = new THREE.Color(0x0c1122);
    this.scene.fog = new THREE.FogExp2(0x0c1122, 0.012);

    this.hemiLight = new THREE.HemisphereLight(0xa8cbff, 0x2d3654, 2.25);
    this.scene.add(this.hemiLight);

    this.dirLight = new THREE.DirectionalLight(0xdbeafe, 2.45);
    this.dirLight.position.set(16, 28, 16);
    this.dirLight.castShadow = true;
    this.dirLight.shadow.mapSize.set(2048, 2048);
    this.dirLight.shadow.camera.near = 2;
    this.dirLight.shadow.camera.far = 70;
    const d = 24;
    this.dirLight.shadow.camera.left = -d;
    this.dirLight.shadow.camera.right = d;
    this.dirLight.shadow.camera.top = d;
    this.dirLight.shadow.camera.bottom = -d;
    this.dirLight.shadow.bias = -0.0005;
    this.scene.add(this.dirLight);

    // Overhead studio stage key light so characters & Sculta gear teeth gleam clearly
    const stageKey = new THREE.PointLight(0xbfd8ff, 34, 48, 1.3);
    stageKey.position.set(0, 12, 4);
    this.scene.add(stageKey);

    this.rimGreen = new THREE.PointLight(0x00e6a8, 32, 34, 1.4);
    this.rimGreen.position.set(-13, 5.5, -8);
    this.scene.add(this.rimGreen);

    this.rimPink = new THREE.PointLight(0xed70a7, 32, 34, 1.4);
    this.rimPink.position.set(13, 5.5, 8);
    this.scene.add(this.rimPink);

    this.rimBlue = new THREE.PointLight(0x3b82f6, 36, 36, 1.4);
    this.rimBlue.position.set(0, 7.5, -14);
    this.scene.add(this.rimBlue);
  }

  // ==================== STAGE 1: RAINY ROOFTOP & CONCERT STAGE ====================
  _buildStage1Rooftop() {
    // 1. Procedural wet rooftop concrete + reflective puddle + SVL runway stripes texture
    const canvas = document.createElement('canvas');
    canvas.width = 512;
    canvas.height = 512;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#1b2234';
    ctx.fillRect(0, 0, 512, 512);

    ctx.strokeStyle = 'rgba(148, 184, 240, 0.22)';
    ctx.lineWidth = 2;
    for (let i = 0; i <= 512; i += 64) {
      ctx.beginPath(); ctx.moveTo(i, 0); ctx.lineTo(i, 512); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(0, i); ctx.lineTo(512, i); ctx.stroke();
    }
    for (let i = 0; i < 60; i++) {
      ctx.fillStyle = `rgba(96, 165, 250, ${0.05 + Math.random() * 0.09})`;
      ctx.fillRect(Math.random() * 512, Math.random() * 512, 24 + Math.random() * 72, 6 + Math.random() * 18);
    }

    const tex = new THREE.CanvasTexture(canvas);
    tex.wrapS = THREE.RepeatWrapping;
    tex.wrapT = THREE.RepeatWrapping;
    tex.repeat.set(7, 7);

    const floor = new THREE.Mesh(
      new THREE.CylinderGeometry(ARENA_RADIUS + 1.2, ARENA_RADIUS + 2.0, 1.4, 48),
      new THREE.MeshStandardMaterial({ map: tex, color: 0x2b344d, roughness: 0.22, metalness: 0.28 })
    );
    floor.position.y = -0.7;
    floor.receiveShadow = true;
    this.stage1Group.add(floor);

    // Outer glowing SVL boundary ring & glowing runway cardinal cross lines on the rooftop
    const borderRing = new THREE.Mesh(
      new THREE.RingGeometry(ARENA_RADIUS - 0.18, ARENA_RADIUS + 0.16, 72),
      new THREE.MeshBasicMaterial({ color: 0x00e6a8, side: THREE.DoubleSide, transparent: true, opacity: 0.72 })
    );
    borderRing.rotation.x = -Math.PI / 2;
    borderRing.position.y = 0.03;
    this.stage1Group.add(borderRing);
    this.borderRing = borderRing;

    // Luminous rooftop concert runway stripes leading inward toward the center clockwork stage
    const runwayCols = [0x00e6a8, 0xed70a7, 0x3b82f6, 0xa8ec45];
    for (let i = 0; i < 4; i++) {
      const a = (i / 4) * Math.PI * 2;
      const strip = new THREE.Mesh(
        new THREE.PlaneGeometry(0.18, ARENA_RADIUS - 6.8),
        new THREE.MeshBasicMaterial({ color: runwayCols[i], side: THREE.DoubleSide, transparent: true, opacity: 0.42 })
      );
      strip.rotation.x = -Math.PI / 2;
      strip.rotation.z = -a + Math.PI / 2;
      const mid = 5.9 + (ARENA_RADIUS - 6.8) * 0.5;
      strip.position.set(Math.cos(a) * mid, 0.025, Math.sin(a) * mid);
      this.stage1Group.add(strip);
    }

    // Inner translucent stage glass + Star-Track core glyph ring
    const centerGlass = new THREE.Mesh(
      new THREE.CircleGeometry(5.6, 48),
      new THREE.MeshStandardMaterial({ color: 0x0b1526, roughness: 0.12, metalness: 0.6, transparent: true, opacity: 0.42 })
    );
    centerGlass.rotation.x = -Math.PI / 2;
    centerGlass.position.y = 0.02;
    centerGlass.receiveShadow = true;
    this.stage1Group.add(centerGlass);

    const coreRing = new THREE.Mesh(
      new THREE.RingGeometry(5.5, 5.72, 64),
      new THREE.MeshBasicMaterial({ color: 0x3b82f6, side: THREE.DoubleSide, transparent: true, opacity: 0.78 })
    );
    coreRing.rotation.x = -Math.PI / 2;
    coreRing.position.y = 0.035;
    this.stage1Group.add(coreRing);
    this.riftCoreMesh = coreRing;

    // 2. Rooftop perimeter iron posts + illuminated neon guard rails
    const postGeo = new THREE.BoxGeometry(0.24, 1.35, 0.24);
    const postMat = new THREE.MeshStandardMaterial({ color: 0x1e2230, metalness: 0.75, roughness: 0.4 });
    const rPost = ARENA_RADIUS + 0.55;
    for (let i = 0; i < 24; i++) {
      const a = (i / 24) * Math.PI * 2;
      const post = new THREE.Mesh(postGeo, postMat);
      post.position.set(Math.cos(a) * rPost, 0.65, Math.sin(a) * rPost);
      post.rotation.y = -a;
      post.castShadow = true;
      this.stage1Group.add(post);
    }

    const railUpper = new THREE.Mesh(
      new THREE.TorusGeometry(rPost, 0.035, 8, 72),
      new THREE.MeshStandardMaterial({ color: 0x0b1220, emissive: 0x00e6a8, emissiveIntensity: 1.45, roughness: 0.25 })
    );
    railUpper.rotation.x = Math.PI / 2;
    railUpper.position.y = 1.18;
    this.stage1Group.add(railUpper);

    const railLower = new THREE.Mesh(
      new THREE.TorusGeometry(rPost, 0.028, 8, 72),
      new THREE.MeshStandardMaterial({ color: 0x0b1220, emissive: 0x3b82f6, emissiveIntensity: 1.25, roughness: 0.25 })
    );
    railLower.rotation.x = Math.PI / 2;
    railLower.position.y = 0.62;
    this.stage1Group.add(railLower);

    // 3. Stage Edge Concert Props: 8 Live Equalizer Pylons + Stage Monitor Wedges!
    const eqColors = [0x00e6a8, 0xed70a7, 0x3b82f6, 0xa8ec45];
    const wedgeMat = new THREE.MeshStandardMaterial({ color: 0x161923, metalness: 0.65, roughness: 0.4 });
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2 + 0.2;
      const rEq = ARENA_RADIUS - 0.65;
      const col = eqColors[i % eqColors.length];
      const pylonGroup = new THREE.Group();
      pylonGroup.position.set(Math.cos(a) * rEq, 0, Math.sin(a) * rEq);
      pylonGroup.lookAt(0, 0, 0);

      const base = new THREE.Mesh(new THREE.BoxGeometry(0.75, 0.26, 0.55), wedgeMat);
      base.position.y = 0.13;
      pylonGroup.add(base);

      const barGeo = new THREE.BoxGeometry(0.14, 1.0, 0.14);
      barGeo.translate(0, 0.5, 0);
      const bars = [];
      for (let b = 0; b < 3; b++) {
        const bar = new THREE.Mesh(
          barGeo,
          new THREE.MeshStandardMaterial({
            color: col,
            emissive: col,
            emissiveIntensity: 1.8,
            roughness: 0.2,
          })
        );
        bar.position.set((b - 1) * 0.22, 0.26, 0);
        pylonGroup.add(bar);
        bars.push(bar);
      }
      this.stage1Group.add(pylonGroup);
      this.eqPylons.push({ bars, phase: i * 0.9 });
    }

    // 4. Distant rainy neon city skyline
    const bMat = new THREE.MeshStandardMaterial({ color: 0x0b0e18, roughness: 0.85, metalness: 0.2 });
    for (let i = 0; i < 28; i++) {
      const a = (i / 28) * Math.PI * 2 + 0.11;
      const dist = 34 + (i % 4) * 7;
      const h = 14 + (i % 5) * 6;
      const w = 3.5 + (i % 3) * 2.1;
      const tower = new THREE.Mesh(new THREE.BoxGeometry(w, h, w), bMat);
      tower.position.set(Math.cos(a) * dist, h * 0.35 - 12, Math.sin(a) * dist);
      this.stage1Group.add(tower);

      const col = eqColors[i % eqColors.length];
      const strip = new THREE.Mesh(
        new THREE.BoxGeometry(0.18, h * 0.55, 0.18),
        new THREE.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 1.6 })
      );
      strip.position.set(
        Math.cos(a) * (dist - w * 0.52),
        h * 0.38 - 10,
        Math.sin(a) * (dist - w * 0.52)
      );
      this.stage1Group.add(strip);
    }

    // 5. Cyber Neon Rooftop Billboards & Sweeping Stage Beams
    this._buildNeonBillboards();
    this._buildStageBeams();
  }

  _createNeonSignTexture(mainText, subText, accentHex, secondHex) {
    const canvas = document.createElement('canvas');
    canvas.width = 512;
    canvas.height = 192;
    const ctx = canvas.getContext('2d');

    ctx.fillStyle = '#070a14';
    ctx.fillRect(0, 0, 512, 192);

    ctx.fillStyle = 'rgba(255, 255, 255, 0.03)';
    for (let y = 0; y < 192; y += 6) ctx.fillRect(0, y, 512, 2);

    ctx.lineWidth = 6;
    ctx.strokeStyle = accentHex;
    ctx.shadowColor = accentHex;
    ctx.shadowBlur = 16;
    ctx.strokeRect(10, 10, 492, 172);

    ctx.fillStyle = secondHex;
    ctx.fillRect(10, 10, 26, 8);
    ctx.fillRect(476, 174, 26, 8);

    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.font = '900 72px "Segoe UI", system-ui, sans-serif';
    ctx.fillStyle = accentHex;
    ctx.shadowColor = accentHex;
    ctx.shadowBlur = 22;
    ctx.fillText(mainText, 256, 78);

    ctx.shadowBlur = 0;
    ctx.fillStyle = '#f8fafc';
    ctx.globalAlpha = 0.72;
    ctx.fillText(mainText, 256, 78);
    ctx.globalAlpha = 1.0;

    ctx.font = '800 26px "Segoe UI", system-ui, sans-serif';
    ctx.fillStyle = secondHex;
    ctx.shadowColor = secondHex;
    ctx.shadowBlur = 12;
    ctx.fillText(subText, 256, 144);

    const tex = new THREE.CanvasTexture(canvas);
    tex.colorSpace = THREE.SRGBColorSpace;
    return tex;
  }

  _buildNeonBillboards() {
    const specs = [
      { title: '137SVL', sub: 'OUT OF ORDER // 24H', colA: '#00e6a8', colB: '#a8ec45', angle: -Math.PI * 0.68, dist: 21.4, h: 2.95, glitch: true },
      { title: 'STYLE RIOT', sub: 'LM-07 · LIVE ON ROOFTOP', colA: '#ed70a7', colB: '#fde047', angle: -Math.PI * 0.32, dist: 21.4, h: 2.95, glitch: false },
      { title: 'NOCTURNE', sub: '137TH EVERNIGHT RIFT', colA: '#60a5fa', colB: '#f43f5e', angle: -Math.PI * 0.10, dist: 21.6, h: 2.75, glitch: true },
      { title: 'G15 // SKY', sub: 'CYBER GUITAR OVERDRIVE', colA: '#a8ec45', colB: '#00e6a8', angle: -Math.PI * 0.90, dist: 21.6, h: 2.75, glitch: false },
    ];

    const frameMat = new THREE.MeshStandardMaterial({ color: 0x131724, metalness: 0.82, roughness: 0.32 });
    const postGeo = new THREE.BoxGeometry(0.18, 3.1, 0.18);

    specs.forEach((sp, idx) => {
      const g = new THREE.Group();
      const px = Math.cos(sp.angle) * sp.dist;
      const pz = Math.sin(sp.angle) * sp.dist;
      g.position.set(px, 0, pz);
      g.lookAt(0, 0, 2);

      [-2.1, 2.1].forEach((lx) => {
        const leg = new THREE.Mesh(postGeo, frameMat);
        leg.position.set(lx, 1.55, 0);
        g.add(leg);
      });

      const cabinet = new THREE.Mesh(new THREE.BoxGeometry(4.9, 1.9, 0.22), frameMat);
      cabinet.position.set(0, sp.h, -0.04);
      g.add(cabinet);

      const tex = this._createNeonSignTexture(sp.title, sp.sub, sp.colA, sp.colB);
      const screenMat = new THREE.MeshStandardMaterial({
        map: tex,
        emissiveMap: tex,
        emissive: 0xffffff,
        emissiveIntensity: 1.55,
        roughness: 0.2,
        metalness: 0.1,
      });
      const screen = new THREE.Mesh(new THREE.PlaneGeometry(4.65, 1.72), screenMat);
      screen.position.set(0, sp.h, 0.085);
      g.add(screen);

      this.stage1Group.add(g);
      this.neonSigns.push({ group: g, mat: screenMat, glitch: sp.glitch, seed: idx * 2.7 });
    });
  }

  _buildStageBeams() {
    const beamConfigs = [
      { x: -13, z: -15.5, color: 0x00e6a8, phase: 0 },
      { x: 13, z: -15.5, color: 0xed70a7, phase: 1.6 },
      { x: -17.5, z: 3.5, color: 0x3b82f6, phase: 3.1 },
      { x: 17.5, z: 3.5, color: 0xa8ec45, phase: 4.5 },
    ];
    const coneGeo = new THREE.CylinderGeometry(0.18, 2.3, 24, 16, 1, true);
    coneGeo.translate(0, 12, 0);

    beamConfigs.forEach((cfg) => {
      const mat = new THREE.MeshBasicMaterial({
        color: cfg.color,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.10,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const beam = new THREE.Mesh(coneGeo, mat);
      beam.position.set(cfg.x, 0.15, cfg.z);
      this.stage1Group.add(beam);
      this.stageBeams.push({ mesh: beam, mat, baseColor: new THREE.Color(cfg.color), phase: cfg.phase });
    });
  }

  // ==================== STAGE 2: EVERNIGHT INVERTED CITADEL × BLACKROCK CATHEDRAL ====================
  _buildStage2Cathedral() {
    // 1. Procedural Blackrock Cathedral Stained-Glass Marble & Gold Starlight Compass Floor
    const canvas = document.createElement('canvas');
    canvas.width = 512;
    canvas.height = 512;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#130b24';
    ctx.fillRect(0, 0, 512, 512);

    // Ornate diamond obsidian tiles
    ctx.strokeStyle = 'rgba(139, 92, 246, 0.30)';
    ctx.lineWidth = 2;
    for (let i = -512; i < 1024; i += 64) {
      ctx.beginPath(); ctx.moveTo(i, 0); ctx.lineTo(i + 512, 512); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(i + 512, 0); ctx.lineTo(i, 512); ctx.stroke();
    }
    // Star-Track Blue & Crimson stained inlays inside alternating tiles
    for (let gx = 0; gx < 512; gx += 128) {
      for (let gy = 0; gy < 512; gy += 128) {
        ctx.fillStyle = ((gx + gy) / 128) % 2 === 0
          ? 'rgba(59, 130, 246, 0.14)'
          : 'rgba(225, 29, 72, 0.12)';
        ctx.beginPath();
        ctx.moveTo(gx + 64, gy + 14);
        ctx.lineTo(gx + 114, gy + 64);
        ctx.lineTo(gx + 64, gy + 114);
        ctx.lineTo(gx + 14, gy + 64);
        ctx.closePath();
        ctx.fill();
      }
    }

    const s2Tex = new THREE.CanvasTexture(canvas);
    s2Tex.wrapS = THREE.RepeatWrapping;
    s2Tex.wrapT = THREE.RepeatWrapping;
    s2Tex.repeat.set(5, 5);

    const floor = new THREE.Mesh(
      new THREE.CylinderGeometry(ARENA_RADIUS + 1.2, ARENA_RADIUS + 2.2, 1.5, 48),
      new THREE.MeshStandardMaterial({ map: s2Tex, color: 0x261742, roughness: 0.20, metalness: 0.36 })
    );
    floor.position.y = -0.75;
    floor.receiveShadow = true;
    this.stage2Group.add(floor);

    // Ornate Star-Track Blue & Royal Gold Cathedral Sanctuary Outer Perimeter
    const outerRim = new THREE.Mesh(
      new THREE.RingGeometry(ARENA_RADIUS - 0.24, ARENA_RADIUS + 0.18, 72),
      new THREE.MeshBasicMaterial({ color: 0x60a5fa, side: THREE.DoubleSide, transparent: true, opacity: 0.85 })
    );
    outerRim.rotation.x = -Math.PI / 2;
    outerRim.position.y = 0.035;
    this.stage2Group.add(outerRim);

    // Monumental Glowing Center Star Compass Sigil
    const sigilGroup = new THREE.Group();
    const ringA = new THREE.Mesh(
      new THREE.RingGeometry(5.6, 5.95, 64),
      new THREE.MeshBasicMaterial({ color: 0x60a5fa, side: THREE.DoubleSide, transparent: true, opacity: 0.85 })
    );
    ringA.rotation.x = -Math.PI / 2;
    const ringB = new THREE.Mesh(
      new THREE.RingGeometry(8.8, 9.0, 6),
      new THREE.MeshBasicMaterial({ color: 0xf43f5e, side: THREE.DoubleSide, transparent: true, opacity: 0.52 })
    );
    ringB.rotation.x = -Math.PI / 2;
    const ringC = new THREE.Mesh(
      new THREE.RingGeometry(8.8, 9.0, 6),
      new THREE.MeshBasicMaterial({ color: 0xfbbf24, side: THREE.DoubleSide, transparent: true, opacity: 0.48 })
    );
    ringC.rotation.x = -Math.PI / 2;
    ringC.rotation.z = Math.PI / 6;
    sigilGroup.add(ringA, ringB, ringC);
    sigilGroup.position.y = 0.04;
    this.stage2Group.add(sigilGroup);
    this.s2CoreSigil = sigilGroup;

    // Center crystal sanctuary glass covering the clockwork centerpiece
    const centerGlass = new THREE.Mesh(
      new THREE.CircleGeometry(5.7, 48),
      new THREE.MeshStandardMaterial({ color: 0x160a2c, roughness: 0.1, metalness: 0.7, transparent: true, opacity: 0.36 })
    );
    centerGlass.rotation.x = -Math.PI / 2;
    centerGlass.position.y = 0.025;
    centerGlass.receiveShadow = true;
    this.stage2Group.add(centerGlass);

    // 2. Encircling「星轨河 (Star-Track River)」Glowing Luminous Ring Outside the Cathedral Abyss
    const river = new THREE.Mesh(
      new THREE.RingGeometry(ARENA_RADIUS + 2.8, ARENA_RADIUS + 7.2, 64),
      new THREE.MeshBasicMaterial({
        color: 0x3b82f6,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.32,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      })
    );
    river.rotation.x = -Math.PI / 2;
    river.position.y = -0.35;
    this.stage2Group.add(river);
    this.s2RiverRing = river;

    // 3. Procedural Gothic Rose Stained-Glass Cathedral Windows standing along the north perimeter!
    const roseTex = this._createRoseWindowTexture();
    const stoneMat = new THREE.MeshStandardMaterial({ color: 0x150e24, metalness: 0.65, roughness: 0.4 });
    [
      { angle: -Math.PI * 0.76, r: ARENA_RADIUS + 1.1 },
      { angle: -Math.PI * 0.50, r: ARENA_RADIUS + 1.3 },
      { angle: -Math.PI * 0.24, r: ARENA_RADIUS + 1.1 },
      { angle: Math.PI * 0.04, r: ARENA_RADIUS + 1.1 },
      { angle: Math.PI * 0.96, r: ARENA_RADIUS + 1.1 },
    ].forEach((cfg) => {
      const wg = new THREE.Group();
      wg.position.set(Math.cos(cfg.angle) * cfg.r, 0, Math.sin(cfg.angle) * cfg.r);
      wg.lookAt(0, 0, 0);

      [-1.75, 1.75].forEach((px) => {
        const pillar = new THREE.Mesh(new THREE.BoxGeometry(0.45, 5.4, 0.45), stoneMat);
        pillar.position.set(px, 2.7, 0);
        wg.add(pillar);
        const cap = new THREE.Mesh(new THREE.ConeGeometry(0.36, 1.1, 4), stoneMat);
        cap.rotation.y = Math.PI / 4;
        cap.position.set(px, 5.95, 0);
        wg.add(cap);
      });
      const archTop = new THREE.Mesh(new THREE.BoxGeometry(3.9, 0.5, 0.45), stoneMat);
      archTop.position.set(0, 5.35, 0);
      wg.add(archTop);

      const pane = new THREE.Mesh(
        new THREE.PlaneGeometry(3.15, 4.4),
        new THREE.MeshStandardMaterial({
          map: roseTex,
          emissiveMap: roseTex,
          emissive: 0xffffff,
          emissiveIntensity: 1.35,
          side: THREE.DoubleSide,
          roughness: 0.2,
        })
      );
      pane.position.set(0, 2.95, 0.04);
      wg.add(pane);
      this.stage2Group.add(wg);
    });

    // 4. Six Gothic Levitating Candelabra Pillars with Flickering Crimson Flames
    const flameMatBase = new THREE.MeshBasicMaterial({ color: 0xf43f5e, transparent: true, opacity: 0.92 });
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2 + 0.42;
      const r = ARENA_RADIUS - 0.55;
      const pg = new THREE.Group();
      pg.position.set(Math.cos(a) * r, 0, Math.sin(a) * r);
      const colMesh = new THREE.Mesh(new THREE.CylinderGeometry(0.24, 0.34, 2.4, 8), stoneMat);
      colMesh.position.y = 1.2;
      const bowl = new THREE.Mesh(new THREE.ConeGeometry(0.45, 0.35, 8), new THREE.MeshStandardMaterial({ color: 0xd4a24c, metalness: 0.9, roughness: 0.22 }));
      bowl.rotation.x = Math.PI;
      bowl.position.y = 2.55;
      const flame = new THREE.Mesh(new THREE.OctahedronGeometry(0.26, 0), flameMatBase.clone());
      flame.scale.set(0.85, 1.5, 0.85);
      flame.position.y = 2.95;
      pg.add(colMesh, bowl, flame);
      this.stage2Group.add(pg);
      this.s2Flames.push({ mesh: flame, phase: i * 1.4 });
    }

    // 5. Floating Far-North "Heart of Evernight (永夜之心)" Monumental Clockwork Cage
    const mon = new THREE.Group();
    mon.position.set(0, 6.8, -28);
    const heartMesh = new THREE.Mesh(
      new THREE.OctahedronGeometry(2.1, 0),
      new THREE.MeshStandardMaterial({
        color: 0xf43f5e,
        emissive: 0xe11d48,
        emissiveIntensity: 2.6,
        roughness: 0.15,
        metalness: 0.3,
      })
    );
    heartMesh.scale.set(1, 1.4, 1);
    const cageA = new THREE.Mesh(
      new THREE.TorusGeometry(3.4, 0.14, 10, 48),
      new THREE.MeshStandardMaterial({ color: 0xd4a24c, metalness: 0.92, roughness: 0.2, emissive: 0x6b4f15, emissiveIntensity: 0.5 })
    );
    const cageB = new THREE.Mesh(
      new THREE.TorusGeometry(4.2, 0.10, 10, 48),
      new THREE.MeshBasicMaterial({ color: 0x3b82f6 })
    );
    cageB.rotation.x = Math.PI * 0.35;
    mon.add(heartMesh, cageA, cageB);
    this.stage2Group.add(mon);
    this.s2HeartMonument = { group: mon, heartMesh, cageA, cageB };

    // 6. Stage 2 Tactical Mechanic: "Star-Track Resonance Sanctuary Circle (星轨超载阵)"
    const szGroup = new THREE.Group();
    const szRingMat = new THREE.MeshBasicMaterial({
      color: 0x00e6a8,
      side: THREE.DoubleSide,
      transparent: true,
      opacity: 0.9,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const szOuter = new THREE.Mesh(new THREE.RingGeometry(3.15, 3.45, 48), szRingMat);
    szOuter.rotation.x = -Math.PI / 2;
    const szInner = new THREE.Mesh(new THREE.RingGeometry(1.85, 2.05, 6), szRingMat);
    szInner.rotation.x = -Math.PI / 2;
    const szColMat = new THREE.MeshBasicMaterial({
      color: 0x3b82f6,
      side: THREE.DoubleSide,
      transparent: true,
      opacity: 0.16,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const szCol = new THREE.Mesh(new THREE.CylinderGeometry(3.2, 3.4, 5.5, 24, 1, true), szColMat);
    szCol.position.y = 2.75;
    szGroup.add(szOuter, szInner, szCol);
    szGroup.position.set(0, 0.06, -4);
    szGroup.visible = false;
    this.stage2Group.add(szGroup);
    this.sanctuaryZone = {
      group: szGroup,
      inner: szInner,
      ringMat: szRingMat,
      colMat: szColMat,
      active: false,
      timer: 2.5,
      x: 0,
      z: -4,
      radius: 3.4,
    };
  }

  _createRoseWindowTexture() {
    const canvas = document.createElement('canvas');
    canvas.width = 256;
    canvas.height = 384;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#090514';
    ctx.fillRect(0, 0, 256, 384);

    // Gothic stained glass radial rose + lancets
    const cx = 128, cy = 120;
    const cols = ['#e11d48', '#3b82f6', '#a855f7', '#fbbf24'];
    for (let i = 0; i < 12; i++) {
      const a0 = (i / 12) * Math.PI * 2;
      const a1 = ((i + 1) / 12) * Math.PI * 2;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.arc(cx, cy, 88, a0, a1);
      ctx.closePath();
      ctx.fillStyle = cols[i % cols.length];
      ctx.globalAlpha = 0.72;
      ctx.fill();
      ctx.globalAlpha = 1;
      ctx.lineWidth = 3;
      ctx.strokeStyle = '#181028';
      ctx.stroke();
    }
    ctx.beginPath();
    ctx.arc(cx, cy, 26, 0, Math.PI * 2);
    ctx.fillStyle = '#fda4af';
    ctx.fill();

    // Tall lower lancets
    [48, 128, 208].forEach((lx, idx) => {
      ctx.fillStyle = cols[(idx + 1) % cols.length];
      ctx.globalAlpha = 0.65;
      ctx.fillRect(lx - 26, 224, 52, 146);
      ctx.globalAlpha = 1;
      ctx.strokeStyle = '#140c22';
      ctx.lineWidth = 4;
      ctx.strokeRect(lx - 26, 224, 52, 146);
    });

    const tex = new THREE.CanvasTexture(canvas);
    tex.colorSpace = THREE.SRGBColorSpace;
    return tex;
  }

  // ==================== SHARED HORIZON SKY (MOON / INVERTED TOWERS / RAIN) ====================
  _buildSharedSky() {
    // 1. Giant Horizon Moon -> Blazing Blood-Moon in Evernight / Stage 2
    const moonGroup = new THREE.Group();
    moonGroup.position.set(0, 7.2, -48);

    const discMat = new THREE.MeshBasicMaterial({ color: 0xcbd5e1, transparent: true, opacity: 0.85 });
    const disc = new THREE.Mesh(new THREE.CircleGeometry(7.8, 48), discMat);
    moonGroup.add(disc);

    const ringMat = new THREE.MeshBasicMaterial({
      color: 0x3b82f6, side: THREE.DoubleSide, transparent: true, opacity: 0.55, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    const innerRing = new THREE.Mesh(new THREE.RingGeometry(8.2, 8.75, 56), ringMat);
    moonGroup.add(innerRing);

    const outerRingMat = new THREE.MeshBasicMaterial({
      color: 0xa855f7, side: THREE.DoubleSide, transparent: true, opacity: 0.35, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    const outerRing = new THREE.Mesh(new THREE.RingGeometry(9.6, 10.05, 6), outerRingMat);
    moonGroup.add(outerRing);

    this.sharedGroup.add(moonGroup);
    this.bloodMoon = { group: moonGroup, discMat, ringMat, outerRingMat, innerRing, outerRing };

    // 2. 180° Inverted Gothic Clocktowers suspended around the horizon
    const towerMat = new THREE.MeshStandardMaterial({
      color: 0x100b1d,
      emissive: 0x3b0764,
      emissiveIntensity: 0.55,
      roughness: 0.65,
      metalness: 0.35,
    });
    const winCrimsonMat = new THREE.MeshStandardMaterial({ color: 0xf43f5e, emissive: 0xe11d48, emissiveIntensity: 1.5 });
    const winBlueMat = new THREE.MeshStandardMaterial({ color: 0x60a5fa, emissive: 0x3b82f6, emissiveIntensity: 1.35 });

    const towerCount = 14;
    for (let i = 0; i < towerCount; i++) {
      const a = (i / towerCount) * Math.PI * 2 + 0.18;
      const dist = 33 + (i % 3) * 5.5;
      const bH = 8.5 + (i % 4) * 3.2;
      const bW = 2.4 + (i % 2) * 0.8;

      const g = new THREE.Group();
      const body = new THREE.Mesh(new THREE.BoxGeometry(bW, bH, bW), towerMat);
      body.position.y = bH * 0.5;
      const spire = new THREE.Mesh(new THREE.ConeGeometry(bW * 0.68, bH * 0.72, 4), towerMat);
      spire.rotation.set(Math.PI, Math.PI / 4, 0);
      spire.position.y = -(bH * 0.36);

      const winMat = (i % 2 === 0 ? winCrimsonMat : winBlueMat).clone();
      const win = new THREE.Mesh(new THREE.BoxGeometry(bW * 0.34, bH * 0.38, 0.18), winMat);
      win.position.set(0, bH * 0.25, bW * 0.52);

      g.add(body, spire, win);
      const baseY = 17.5 + (i % 3) * 2.2;
      g.position.set(Math.cos(a) * dist, baseY, Math.sin(a) * dist);
      g.lookAt(0, baseY, 0);
      this.sharedGroup.add(g);
      this.invertedTowers.push({ group: g, winMat, baseY, seed: i * 1.3 });
    }

    // 3. Rain / Starlight Stardust Curtain + Floating Concert Motes
    const count = 900;
    const positions = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) {
      positions[i * 3] = (Math.random() - 0.5) * 48;
      positions[i * 3 + 1] = Math.random() * 24;
      positions[i * 3 + 2] = (Math.random() - 0.5) * 48;
    }
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
    const mat = new THREE.PointsMaterial({ color: 0x9ec5ff, size: 0.18, transparent: true, opacity: 0.52, depthWrite: false });
    this.rainPoints = new THREE.Points(geo, mat);
    this.sharedGroup.add(this.rainPoints);

    // Floating Stage Starlight Dust Motes drifting softly above floor
    const dustCount = 160;
    const dPos = new Float32Array(dustCount * 3);
    for (let i = 0; i < dustCount; i++) {
      const ang = Math.random() * Math.PI * 2;
      const rad = Math.sqrt(Math.random()) * ARENA_RADIUS;
      dPos[i * 3] = Math.cos(ang) * rad;
      dPos[i * 3 + 1] = 0.35 + Math.random() * 4.5;
      dPos[i * 3 + 2] = Math.sin(ang) * rad;
    }
    const dGeo = new THREE.BufferGeometry();
    dGeo.setAttribute('position', new THREE.BufferAttribute(dPos, 3));
    const dMat = new THREE.PointsMaterial({
      color: 0xa8ec45, size: 0.14, transparent: true, opacity: 0.55, blending: THREE.AdditiveBlending, depthWrite: false,
    });
    this.ambientDust = new THREE.Points(dGeo, dMat);
    this.sharedGroup.add(this.ambientDust);

    // Wet-floor Raindrop Ripples
    const rippleGeo = new THREE.RingGeometry(0.75, 0.96, 20);
    for (let i = 0; i < 24; i++) {
      const rMat = new THREE.MeshBasicMaterial({
        color: 0x93c5fd, side: THREE.DoubleSide, transparent: true, opacity: 0.35, blending: THREE.AdditiveBlending, depthWrite: false,
      });
      const mesh = new THREE.Mesh(rippleGeo, rMat);
      mesh.rotation.x = -Math.PI / 2;
      const a = Math.random() * Math.PI * 2;
      const rad = Math.sqrt(Math.random()) * (ARENA_RADIUS - 1.2);
      mesh.position.set(Math.cos(a) * rad, 0.045, Math.sin(a) * rad);
      this.sharedGroup.add(mesh);
      this.rainRipples.push({ mesh, mat: rMat, t: Math.random(), dur: 0.55 + Math.random() * 0.45 });
    }
  }

  _loadGlb(url) {
    return new Promise((resolve) => {
      this.loader.load(
        url,
        (gltf) => {
          gltf.scene.traverse((obj) => {
            if (obj.isMesh) {
              obj.castShadow = true;
              obj.receiveShadow = true;
            }
          });
          resolve(gltf.scene);
        },
        undefined,
        () => resolve(null)
      );
    });
  }

  async _loadScultaAssets() {
    const [gearRing, gothicArch, ampFlag, skyCam, tomatoFlask, glitchGear, eStalker, eCaster, eSentinel, eBoss, eArbiter] = await Promise.all([
      this._loadGlb('/models/arena_gear_ring.glb'),
      this._loadGlb('/models/prop_gothic_arch.glb'),
      this._loadGlb('/models/prop_svl_amp_flag.glb'),
      this._loadGlb('/models/prop_sky_camera.glb'),
      this._loadGlb('/models/prop_tomato_flask.glb'),
      this._loadGlb('/models/prop_glitch_gear.glb'),
      this._loadGlb('/models/enemy_stalker.glb'),
      this._loadGlb('/models/enemy_caster.glb'),
      this._loadGlb('/models/enemy_sentinel.glb'),
      this._loadGlb('/models/enemy_boss.glb'),
      this._loadGlb('/models/enemy_arbiter.glb'),
    ]);

    this.templates.enemyStalker = eStalker;
    this.templates.enemyCaster = eCaster;
    this.templates.enemySentinel = eSentinel;
    this.templates.enemyBoss = eBoss;
    this.templates.enemyArbiter = eArbiter;

    this.templates.skyCamera = skyCam;
    this.templates.tomatoFlask = tomatoFlask;
    this.templates.glitchGear = glitchGear;

    // 1. Centerpiece rotating Clockwork Gear gleaming flush beneath center glass (shared!)
    if (gearRing) {
      gearRing.scale.setScalar(1.65);
      gearRing.position.set(0, -0.14, 0);
      this.sharedGroup.add(gearRing);
      this.gearCenterpiece = gearRing;

      // Floating monumental sky gears (shared!)
      [
        { x: -25, y: 12, z: -26, s: 2.5, rz: 0.55 },
        { x: 25, y: 14, z: -26, s: 2.4, rz: -0.55 },
        { x: 0, y: 20, z: -36, s: 3.1, rz: 0.18 },
      ].forEach((cfg) => {
        const skyGear = gearRing.clone();
        skyGear.scale.setScalar(cfg.s);
        skyGear.position.set(cfg.x, cfg.y, cfg.z);
        skyGear.rotation.set(0.35, 0, cfg.rz);
        this.sharedGroup.add(skyGear);
        this.floatingRings.push(skyGear);
      });
    }

    // 2. Four Sculta Gothic Arches on diagonal corners (shared across Stage 1 & 2, scaled taller in Stage 2!)
    if (gothicArch) {
      const angles = [Math.PI * 0.25, Math.PI * 0.75, Math.PI * 1.25, Math.PI * 1.75];
      angles.forEach((a) => {
        const arch = gothicArch.clone();
        const r = ARENA_RADIUS + 0.1;
        arch.position.set(Math.cos(a) * r, 0, Math.sin(a) * r);
        arch.lookAt(0, 0, 0);
        arch.scale.setScalar(1.18);
        this.sharedGroup.add(arch);
        this.stage1Arches.push(arch);
      });
    }

    // 3. Stage 1 S.V.L Rooftop Amp Stacks + Glowing SVL Flagpoles at north stage edge
    if (ampFlag) {
      [
        { x: -6.8, z: -(ARENA_RADIUS - 1.2), ry: 0.22 },
        { x: 6.8, z: -(ARENA_RADIUS - 1.2), ry: -0.22 },
      ].forEach((cfg) => {
        const amp = ampFlag.clone();
        amp.position.set(cfg.x, 0, cfg.z);
        amp.rotation.y = cfg.ry;
        amp.scale.setScalar(1.25);
        this.stage1Group.add(amp);
      });
    }
  }

  setStage(stageNum) {
    this.stage = stageNum === 2 ? 2 : 1;
    const isS2 = this.stage === 2;
    this.stage1Group.visible = !isS2;
    this.stage2Group.visible = isS2;
    this.stage1Arches.forEach((a) => a.scale.setScalar(isS2 ? 1.48 : 1.18));
    if (this.sanctuaryZone.group) {
      this.sanctuaryZone.active = false;
      this.sanctuaryZone.timer = isS2 ? 1.8 : 99;
      this.sanctuaryZone.group.visible = false;
    }
  }

  setEvernightMode(active) {
    this.evernightMode = active;
  }

  isInSanctuaryZone(pos) {
    if (this.stage !== 2 || !this.sanctuaryZone.active) return false;
    const d = Math.hypot(pos.x - this.sanctuaryZone.x, pos.z - this.sanctuaryZone.z);
    return d <= this.sanctuaryZone.radius;
  }

  update(dt, elapsed) {
    const isS2 = this.stage === 2;
    // Stage 2 naturally sits inside Evernight Town (baseline blend 0.65, flares to 1.0 in Wave 4/5 or manual toggle!)
    const targetBlend = isS2 ? (this.evernightMode ? 1.0 : 0.65) : (this.evernightMode ? 1.0 : 0.0);
    this.riftBlend += (targetBlend - this.riftBlend) * Math.min(1, dt * 2.5);
    const rb = this.riftBlend;

    // 1. Center & Sky Sculta Clockwork Gears
    if (this.gearCenterpiece) {
      this.gearCenterpiece.rotation.y += dt * (this.evernightMode || isS2 ? -0.55 : 0.22);
    }
    this.floatingRings.forEach((g, idx) => {
      g.rotation.y += dt * (idx % 2 === 0 ? 0.18 : -0.24) * (1 + rb * 0.8);
      g.position.y += Math.sin(elapsed * 0.8 + idx) * dt * 0.35;
    });

    // 2. Rain curtain (Stage 1: falls in Reality -> reverses upward in 180° Evernight; Stage 2: luminous rising starlight mist)
    if (this.rainPoints) {
      const pos = this.rainPoints.geometry.attributes.position;
      const dir = isS2 ? 9.5 : THREE.MathUtils.lerp(-24.0, 12.5, rb);
      for (let i = 0; i < pos.count; i++) {
        let y = pos.getY(i) + dir * dt;
        if (y < 0) y = 24;
        if (y > 24) y = 0;
        pos.setY(i, y);
      }
      pos.needsUpdate = true;
      this.rainPoints.material.color.setHex(
        isS2 ? (this.evernightMode ? 0xfda4af : 0x93c5fd) : (this.evernightMode ? 0xfda4af : 0x9ec5ff)
      );
    }

    if (this.ambientDust) {
      this.ambientDust.rotation.y += dt * 0.06;
      this.ambientDust.material.color.setHex(isS2 ? 0x60a5fa : (this.evernightMode ? 0xf43f5e : 0xa8ec45));
    }

    // 3. Sky & Light Atmospheric Interpolation
    const baseBg = isS2 ? this._baseColors.bgS2 : this._baseColors.bgS1;
    const riftBg = isS2 ? this._baseColors.bgS2Rift : this._baseColors.bgS1Rift;
    const currentBg = this._baseColors.tmpColor.copy(baseBg).lerp(riftBg, this.evernightMode ? 1 : rb * 0.5);
    this.scene.background.copy(currentBg);
    this.scene.fog.color.copy(currentBg);

    if (this.hemiLight) {
      const hBase = isS2 ? this._baseColors.hemiS2 : this._baseColors.hemiS1;
      this.hemiLight.color.copy(hBase).lerp(this._baseColors.hemiS1Rift, (this.evernightMode ? 0.55 : 0.15) * rb);
    }
    if (this.dirLight) {
      const dBase = isS2 ? this._baseColors.dirS2 : this._baseColors.dirS1;
      this.dirLight.color.copy(dBase).lerp(this._baseColors.dirS1Rift, (this.evernightMode ? 0.65 : 0.15) * rb);
    }

    // 4. Stage 1 Specific Animations
    if (!isS2) {
      if (this.riftCoreMesh) {
        this.riftCoreMesh.material.color.setHex(this.evernightMode ? 0xf43f5e : 0x3b82f6);
        this.riftCoreMesh.rotation.z = elapsed * (0.35 + rb * 0.45);
      }
      if (this.borderRing) {
        this.borderRing.material.color.setHex(this.evernightMode ? 0xe11d48 : 0x00e6a8);
      }
      this.neonSigns.forEach((ns) => {
        let pulse = 1.45 + Math.sin(elapsed * 2.8 + ns.seed) * 0.14;
        if (ns.glitch && Math.sin(elapsed * 19 + ns.seed) > 0.96) pulse = 0.45;
        ns.mat.emissiveIntensity = pulse + rb * 0.35;
      });
      this.stageBeams.forEach((sb, idx) => {
        const swayX = Math.sin(elapsed * 1.4 + sb.phase) * 0.28;
        const swayZ = Math.cos(elapsed * 1.1 + sb.phase) * 0.22 + 0.18;
        sb.mesh.rotation.set(swayZ, 0, swayX);
        if (rb > 0.1) sb.mat.color.copy(sb.baseColor).lerp(this._baseColors.moonHaloRift, rb * 0.65);
        else sb.mat.color.copy(sb.baseColor);
        sb.mat.opacity = 0.08 + rb * 0.05 + Math.sin(elapsed * 6.2 + idx) * 0.015;
      });
      this.eqPylons.forEach((ep) => {
        ep.bars.forEach((b, bi) => {
          b.scale.y = 0.38 + Math.abs(Math.sin(elapsed * (5.2 + bi * 1.1) + ep.phase + bi)) * 1.35;
        });
      });
    } else {
      // 5. Stage 2 Cathedral Specific Animations
      if (this.s2CoreSigil) this.s2CoreSigil.rotation.y = elapsed * 0.24;
      if (this.s2RiverRing) this.s2RiverRing.material.opacity = 0.26 + Math.sin(elapsed * 2.2) * 0.08;
      this.s2Flames.forEach((fl) => {
        fl.mesh.rotation.y += dt * 3.5;
        fl.mesh.scale.set(0.85, 1.35 + Math.sin(elapsed * 11 + fl.phase) * 0.25, 0.85);
      });
      if (this.s2HeartMonument) {
        const hm = this.s2HeartMonument;
        const beat = 1 + Math.abs(Math.sin(elapsed * 3.2)) * 0.14;
        hm.heartMesh.scale.set(beat, 1.4 * beat, beat);
        hm.heartMesh.rotation.y += dt * 0.6;
        hm.cageA.rotation.y += dt * 0.45;
        hm.cageB.rotation.z -= dt * 0.38;
      }

      // Cycling Star-Track Sanctuary Resonance Zone (buffs Ult charge & cooldown haste!)
      const sz = this.sanctuaryZone;
      if (sz.group) {
        sz.timer -= dt;
        if (sz.timer <= 0) {
          sz.active = !sz.active;
          sz.group.visible = sz.active;
          if (sz.active) {
            sz.timer = 8.5;
            const ang = Math.random() * Math.PI * 2;
            const dist = 4.5 + Math.random() * 8.0;
            sz.x = Math.cos(ang) * dist;
            sz.z = Math.sin(ang) * dist;
            sz.group.position.set(sz.x, 0.06, sz.z);
          } else {
            sz.timer = 3.5;
          }
        }
        if (sz.active) {
          sz.inner.rotation.z = elapsed * 1.4;
          const pulse = 0.72 + Math.sin(elapsed * 6) * 0.22;
          sz.ringMat.opacity = pulse;
          sz.colMat.opacity = 0.12 + Math.sin(elapsed * 6) * 0.05;
        }
      }
    }

    // 6. Shared Moon, Inverted Gothic Clocktowers & Rain Ripples
    if (this.bloodMoon) {
      const bm = this.bloodMoon;
      bm.discMat.color.copy(this._baseColors.moonNormal).lerp(this._baseColors.moonRift, rb);
      bm.discMat.opacity = 0.62 + rb * 0.34;
      bm.ringMat.color.copy(this._baseColors.moonHaloNormal).lerp(this._baseColors.moonHaloRift, rb);
      bm.ringMat.opacity = 0.42 + rb * 0.48;
      bm.outerRingMat.opacity = 0.20 + rb * 0.55;
      bm.innerRing.rotation.z = elapsed * 0.22;
      bm.outerRing.rotation.z = -elapsed * (0.14 + rb * 0.28);
      bm.group.scale.setScalar(1 + rb * 0.22);
    }

    this.invertedTowers.forEach((tw) => {
      const bob = Math.sin(elapsed * 0.9 + tw.seed) * 0.45;
      tw.group.position.y = tw.baseY - rb * 4.5 + bob;
      tw.winMat.emissiveIntensity = 1.0 + rb * 1.45;
    });

    this.rainRipples.forEach((rp) => {
      rp.t += dt / rp.dur;
      if (rp.t >= 1) {
        rp.t = 0;
        const a = Math.random() * Math.PI * 2;
        const rad = Math.sqrt(Math.random()) * (ARENA_RADIUS - 1.2);
        rp.mesh.position.set(Math.cos(a) * rad, 0.045, Math.sin(a) * rad);
      }
      rp.mesh.scale.setScalar(0.15 + rp.t * 0.85);
      rp.mesh.position.y = 0.045 + rb * rp.t * 0.75;
      rp.mat.color.setHex(isS2 ? 0x60a5fa : (this.evernightMode ? 0xfda4af : 0x93c5fd));
      rp.mat.opacity = (1 - rp.t) * (0.28 + rb * 0.14);
    });
  }
}
