import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { FBXLoader } from 'three/examples/jsm/loaders/FBXLoader.js';
import { CHARACTERS, CHARACTER_ORDER } from '../config/characters.js';
import { ARENA_RADIUS } from '../scene/ArenaBuilder.js';

export class PlayerSystem {
  constructor(scene, arena, onModelStatusChange) {
    this.scene = scene;
    this.arena = arena;
    this.onModelStatusChange = onModelStatusChange || (() => {});
    this.gltfLoader = new GLTFLoader();
    this.fbxLoader = new FBXLoader();
    this.texLoader = new THREE.TextureLoader();
    this.albedoCache = {};

    this.root = new THREE.Group();
    this.scene.add(this.root);

    this.activeId = 'luna';
    this.avatars = {}; // { group, isCustom, mixer, actions, activeAction, isOneShot }
    this.facingAngle = 0;
    this.vel = new THREE.Vector3();
    this.isMoving = false;

    this.dashTimer = 0;
    this.dashCooldown = 0;
    this.dashDir = new THREE.Vector3(0, 0, 1);
    this.extremeDodgeUsed = false;
    this.invulnTimer = 0;
    this.attackSwingTimer = 0;
    this.skillPulseTimer = 0;
    this.combatAimTimer = 0;
    this.combatAimAngle = 0;

    // ZZZ-style Tag-In Assist (Swap Strike) & Q Trio Encore Concert Stage state
    this.swapStrikeMaxCd = 4.2;
    this.swapStrikeCds = { luna: 0, skyler: 0, velvet: 0 };
    this.swapAdrenalineTimer = 0;
    this.tagOutState = null; // { id, timer, maxTimer, offsetX, offsetZ, yaw }
    this.trioEncoreTimer = 0;
    this.trioSpotlights = {};

    // Smooth procedural motion state (for static unrigged models before Mixamo/skeletons)
    this.moveBlend = 0;
    this.walkPhase = 0;
    this.smoothTiltX = 0;
    this.smoothTiltZ = 0;
    this.smoothY = 0;

    // Ground selection ring colored to active member
    this.ring = new THREE.Mesh(
      new THREE.RingGeometry(0.78, 0.98, 36),
      new THREE.MeshBasicMaterial({
        color: CHARACTERS.luna.colorInt,
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.85,
      })
    );
    this.ring.rotation.x = -Math.PI / 2;
    this.ring.position.y = 0.05;
    this.root.add(this.ring);

    // Floating Sculta SKY Camera companion for Skyler
    this.skyCameraMount = new THREE.Group();
    this.root.add(this.skyCameraMount);

    // Trio Encore Stage Spotlights (3 vertical translucent concert beams + floor rings!)
    this._buildTrioSpotlights();

    // Dash afterimages pool
    this.afterimages = [];

    this._buildAllFallbacks();
    this.selectCharacter('luna', false);
  }

  attachScultaCompanion() {
    if (this.arena.templates.skyCamera && this.skyCameraMount.children.length === 0) {
      const cam = this.arena.templates.skyCamera.clone();
      cam.scale.setScalar(0.95);
      this.skyCameraMount.add(cam);
    }
  }

  _buildAllFallbacks() {
    for (const id of CHARACTER_ORDER) {
      const cfg = CHARACTERS[id];
      const group = this._createStylizedAvatar(cfg);
      group.rotation.order = 'YXZ';
      group.visible = false;
      this.root.add(group);
      this.avatars[id] = {
        group,
        isCustom: false,
        mixer: null,
        actions: {},
        activeAction: null,
        oneShotTimer: 0,
      };
    }
  }

  _createStylizedAvatar(cfg) {
    const g = new THREE.Group();
    const skinMat = new THREE.MeshStandardMaterial({ color: cfg.skinInt, roughness: 0.55 });
    const outfitMat = new THREE.MeshStandardMaterial({ color: cfg.outfitInt, roughness: 0.42, metalness: 0.2 });
    const hairMat = new THREE.MeshStandardMaterial({ color: cfg.hairInt, roughness: 0.45 });
    const accentMat = new THREE.MeshStandardMaterial({
      color: cfg.colorInt,
      emissive: cfg.colorInt,
      emissiveIntensity: 0.85,
      roughness: 0.25,
    });

    const legGeo = new THREE.CylinderGeometry(0.11, 0.085, 0.78, 12);
    [-0.14, 0.14].forEach((x) => {
      const leg = new THREE.Mesh(legGeo, skinMat);
      leg.position.set(x, 0.39, 0);
      leg.castShadow = true;
      g.add(leg);
    });
    const torso = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.72, 14), outfitMat);
    torso.position.y = 1.12;
    torso.castShadow = true;
    g.add(torso);
    const head = new THREE.Mesh(new THREE.SphereGeometry(0.23, 18, 16), skinMat);
    head.position.y = 1.68;
    g.add(head);
    const hairCap = new THREE.Mesh(new THREE.SphereGeometry(0.255, 18, 14), hairMat);
    hairCap.position.set(0, 1.72, -0.04);
    g.add(hairCap);
    const halo = new THREE.Mesh(
      new THREE.TorusGeometry(0.16, 0.022, 8, 24),
      new THREE.MeshBasicMaterial({ color: cfg.colorInt })
    );
    halo.position.set(0, 1.98, 0);
    halo.rotation.x = Math.PI / 2;
    g.add(halo);
    return g;
  }

  _getFallbackAlbedo(charId) {
    if (!charId) return null;
    if (this.albedoCache[charId]) return this.albedoCache[charId];
    const folderMap = { skyler: '01_skyler', luna: '02_luna', velvet: '03_velvet' };
    const folder = folderMap[charId];
    if (!folder) return null;
    const tex = this.texLoader.load(`/svl-characters/${folder}/mixamo/${charId}_albedo.jpg`);
    tex.colorSpace = THREE.SRGBColorSpace;
    tex.flipY = true;
    this.albedoCache[charId] = tex;
    return tex;
  }

  _tuneCharacterMaterials(model, charId = null, isFbx = false) {
    const fallbackMap = isFbx ? this._getFallbackAlbedo(charId) : null;
    model.traverse((obj) => {
      if (obj.isMesh) {
        obj.castShadow = true;
        obj.receiveShadow = true;
        obj.frustumCulled = false; // prevents disappearing skinned meshes during animations
        if (obj.material) {
          const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
          const tuned = mats.map((m) => {
            if (isFbx && (m.isMeshPhongMaterial || m.isMeshLambertMaterial)) {
              const map = m.map || fallbackMap;
              if (map) map.colorSpace = THREE.SRGBColorSpace;
              const std = new THREE.MeshStandardMaterial({
                name: m.name,
                map: map || null,
                color: map ? 0xffffff : (m.color ? m.color.clone() : new THREE.Color(0xffffff)),
                roughness: 0.64,
                metalness: 0.08,
                envMapIntensity: 0.85,
                transparent: m.transparent,
                opacity: m.opacity ?? 1,
                side: m.side,
              });
              m.dispose();
              return std;
            }
            if (m.isMeshStandardMaterial || m.isMeshPhongMaterial) {
              if (isFbx && !m.map && fallbackMap) {
                m.map = fallbackMap;
                m.color?.setHex(0xffffff);
                m.needsUpdate = true;
              }
              if ('envMapIntensity' in m) m.envMapIntensity = 0.9;
              if ('roughness' in m) m.roughness = Math.max(m.roughness ?? 0.6, 0.54);
              if ('metalness' in m) m.metalness = Math.min(m.metalness ?? 0.2, 0.32);
            }
            return m;
          });
          obj.material = Array.isArray(obj.material) ? tuned : tuned[0];
        }
      }
    });
  }

  _normalizeModel(model, targetH = 2.15) {
    model.updateMatrixWorld(true);
    model.traverse((obj) => {
      if (obj.isSkinnedMesh && obj.skeleton) obj.skeleton.update();
    });
    const box = new THREE.Box3().setFromObject(model);
    const size = new THREE.Vector3();
    box.getSize(size);
    const scale = size.y > 0.001 ? targetH / size.y : 1.0;
    model.scale.multiplyScalar(scale);
    model.updateMatrixWorld(true);

    const scaledBox = new THREE.Box3().setFromObject(model);
    const scaledCenter = new THREE.Vector3();
    scaledBox.getCenter(scaledCenter);
    model.position.x -= scaledCenter.x;
    model.position.z -= scaledCenter.z;
    model.position.y -= scaledBox.min.y;
  }

  _classifyClipName(rawName, fallbackHint = '') {
    const s = `${rawName} ${fallbackHint}`.toLowerCase();
    if (s.includes('run') || s.includes('sprint') || s.includes('walk') || s.includes('jog')) return 'run';
    if (s.includes('attack') || s.includes('punch') || s.includes('slash') || s.includes('hook') || s.includes('cast') || s.includes('combo') || s.includes('kick')) return 'attack';
    if (s.includes('dash') || s.includes('roll') || s.includes('dodge')) return 'dash';
    if (s.includes('idle') || s.includes('stand') || s.includes('breath') || s.includes('ready')) return 'idle';
    return null;
  }

  _createVelvetGothicWings(chestBone) {
    // Sculpted Gothic Vampire × Star-Track Butterfly double-layered translucent wings!
    const wingRoot = new THREE.Group();
    wingRoot.position.set(0, 0.035, -0.095); // behind shoulder blades, clears wavy back hair

    const makeWingHalf = (sideSign) => {
      const pivot = new THREE.Group();
      pivot.position.set(sideSign * 0.028, 0, 0);

      // Upper gothic bat-butterfly wing shape (pointed gothic tips + scalloped vampire curves!)
      const upper = new THREE.Shape();
      upper.moveTo(0, 0);
      upper.bezierCurveTo(sideSign * 0.12, 0.14, sideSign * 0.34, 0.28, sideSign * 0.44, 0.24);
      upper.quadraticCurveTo(sideSign * 0.38, 0.12, sideSign * 0.41, 0.02);
      upper.quadraticCurveTo(sideSign * 0.30, 0.01, sideSign * 0.24, -0.05);
      upper.quadraticCurveTo(sideSign * 0.14, -0.02, 0, -0.04);

      // Lower swallowtail wing shape
      const lower = new THREE.Shape();
      lower.moveTo(0, -0.03);
      lower.bezierCurveTo(sideSign * 0.16, -0.04, sideSign * 0.30, -0.10, sideSign * 0.28, -0.26);
      lower.quadraticCurveTo(sideSign * 0.20, -0.21, sideSign * 0.14, -0.30);
      lower.quadraticCurveTo(sideSign * 0.08, -0.18, 0, -0.14);

      const outerMat = new THREE.MeshBasicMaterial({
        color: 0x3b82f6,
        transparent: true,
        opacity: 0.46,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const innerMat = new THREE.MeshBasicMaterial({
        color: 0xa855f7,
        transparent: true,
        opacity: 0.58,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const veinMat = new THREE.MeshBasicMaterial({
        color: 0xf43f5e,
        transparent: true,
        opacity: 0.72,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });

      const uMesh = new THREE.Mesh(new THREE.ShapeGeometry(upper, 12), outerMat);
      const lMesh = new THREE.Mesh(new THREE.ShapeGeometry(lower, 10), outerMat);
      const uInner = new THREE.Mesh(new THREE.ShapeGeometry(upper, 10), innerMat);
      uInner.scale.set(0.74, 0.74, 1);
      uInner.position.set(sideSign * 0.015, 0.01, -0.005);
      const lInner = new THREE.Mesh(new THREE.ShapeGeometry(lower, 8), veinMat);
      lInner.scale.set(0.62, 0.62, 1);
      lInner.position.set(sideSign * 0.01, -0.01, -0.005);

      pivot.add(uMesh, lMesh, uInner, lInner);
      // Slight backward sweep angle
      pivot.rotation.y = sideSign * -0.42;
      return { pivot, sideSign, mats: [outerMat, innerMat, veinMat] };
    };

    const leftWing = makeWingHalf(1);
    const rightWing = makeWingHalf(-1);
    wingRoot.add(leftWing.pivot, rightWing.pivot);
    chestBone.add(wingRoot);
    return { root: wingRoot, left: leftWing, right: rightWing };
  }

  _attachCombatHandProps(model, charId) {
    const props = [];
    // Velvet gets animated glowing Gothic Vampire-Butterfly Wings on her Chest bone!
    if (charId === 'velvet') {
      const chest = model.getObjectByName('Chest');
      if (chest) {
        const wings = this._createVelvetGothicWings(chest);
        props.push({ kind: 'wings', wings });
      }
      return props;
    }

    // Luna uses her freshly sculpted clenched bandaged boxing fists unobstructed!
    // Skyler wears her custom Sculta-sculpted Cyber Electric Guitar slung diagonally across her Chest bone
    // (guitar body at right hip for strumming, neon-fretted neck angled up-left for fretting!)
    if (charId !== 'skyler') return props;

    const chest = model.getObjectByName('Chest');
    if (!chest) return props;

    const mount = new THREE.Group();
    mount.position.set(0.045, -0.072, 0.145);
    mount.rotation.order = 'YXZ';
    mount.rotation.set(0, -0.14, THREE.MathUtils.degToRad(122));
    mount.scale.setScalar(0.70);
    chest.add(mount);

    // Sleek dark-neon guitar shoulder strap curving over Skyler's left shoulder onto the guitar body!
    const strapCurve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(0.04, -0.09, 0.13),   // front neck-body anchor
      new THREE.Vector3(0.08,  0.07, 0.08),   // across left chest
      new THREE.Vector3(0.075, 0.105, -0.02), // over left shoulder
      new THREE.Vector3(-0.02, 0.01, -0.09),  // diagonally across back
      new THREE.Vector3(-0.14, -0.17, 0.08),  // back to guitar lower tail
    ]);
    const strapMesh = new THREE.Mesh(
      new THREE.TubeGeometry(strapCurve, 22, 0.012, 8, false),
      new THREE.MeshStandardMaterial({
        color: 0x11151d,
        emissive: 0x00e6a8,
        emissiveIntensity: 0.35,
        roughness: 0.55,
      })
    );
    chest.add(strapMesh);

    const attachGuitarMesh = (sceneObj) => {
      const guitar = sceneObj.clone();
      guitar.traverse((o) => {
        if (o.isMesh) {
          o.castShadow = true;
          o.frustumCulled = false;
        }
      });
      mount.add(guitar);
    };

    if (this.arena?.templates?.cyberGuitar) {
      attachGuitarMesh(this.arena.templates.cyberGuitar);
    } else {
      this.gltfLoader.load('/models/prop_cyber_guitar.glb', (gltf) => {
        if (this.arena?.templates) this.arena.templates.cyberGuitar = gltf.scene;
        attachGuitarMesh(gltf.scene);
      });
    }

    props.push({ kind: 'guitar', group: mount, baseScale: 0.70, baseRotZ: THREE.MathUtils.degToRad(122) });
    return props;
  }

  _bindClips(mixer, clips, hint = '', existingActions = {}) {
    const LOWER_RE = /^(Hips|.*Leg|.*Foot|.*Thigh|.*Calf|.*Toe)\./i;
    for (const clip of clips) {
      if (!clip || clip.tracks.length === 0) continue;
      // Lock root horizontal X/Z translation to frame 0 so non-"In Place" Mixamo clips stay in place
      // while preserving natural vertical running bob (Y)!
      const cleaned = clip.clone();
      cleaned.tracks = cleaned.tracks.map((tr) => {
        if (/hips\.position$/i.test(tr.name) && tr.values && tr.values.length >= 3) {
          const copy = tr.clone();
          const vals = copy.values;
          const baseX = vals[0];
          const baseZ = vals[2];
          for (let i = 0; i < vals.length; i += 3) {
            vals[i] = baseX;
            vals[i + 2] = baseZ;
          }
          return copy;
        }
        return tr;
      });
      const act = mixer.clipAction(cleaned);
      const slot = this._classifyClipName(clip.name, hint);
      if (slot === 'attack' || slot === 'dash') {
        act.setLoop(THREE.LoopOnce, 1);
        act.clampWhenFinished = false;
      }
      if (slot && !existingActions[slot]) existingActions[slot] = act;
      if (!existingActions.default) existingActions.default = act;

      // Build split Lower-Body & Upper-Body clips so punches/slashes/casts play at 100% power
      // ON TOP OF full-stride running legs with zero leg stutter!
      if (slot === 'idle' || slot === 'run' || slot === 'attack') {
        const lowerTracks = cleaned.tracks.filter((tr) => LOWER_RE.test(tr.name));
        const upperTracks = cleaned.tracks.filter((tr) => !LOWER_RE.test(tr.name));
        if (lowerTracks.length > 0 && upperTracks.length > 0) {
          if (slot !== 'attack' && !existingActions[`${slot}Lower`]) {
            const lc = new THREE.AnimationClip(`${cleaned.name}_lower`, cleaned.duration, lowerTracks);
            existingActions[`${slot}Lower`] = mixer.clipAction(lc);
          }
          if (!existingActions[`${slot}Upper`]) {
            const uc = new THREE.AnimationClip(`${cleaned.name}_upper`, cleaned.duration, upperTracks);
            const uAct = mixer.clipAction(uc);
            if (slot === 'attack') {
              uAct.setLoop(THREE.LoopOnce, 1);
              uAct.clampWhenFinished = false;
            }
            existingActions[`${slot}Upper`] = uAct;
          }
        }
      }
    }
    return existingActions;
  }

  _commitAvatar(charId, model, mixer, actions, statusLabel, animCount) {
    const wrapper = new THREE.Group();
    wrapper.rotation.order = 'YXZ';
    wrapper.add(model);
    wrapper.visible = (charId === this.activeId);

    const handProps = this._attachCombatHandProps(model, charId);
    const layered = Boolean(actions.idleLower && actions.idleUpper && actions.runLower && actions.runUpper && actions.attackUpper);

    let activeAction = null;
    let activeLower = null;
    let activeUpper = null;
    if (mixer) {
      if (layered) {
        activeLower = actions.idleLower;
        activeUpper = actions.idleUpper;
        activeLower.play();
        activeUpper.play();
      } else {
        activeAction = actions.idle || actions.default || actions.run || null;
        if (activeAction) activeAction.play();
      }
    }

    const old = this.avatars[charId];
    if (old && old.group) this.root.remove(old.group);
    this.root.add(wrapper);
    this.avatars[charId] = {
      group: wrapper,
      isCustom: true,
      mixer,
      actions,
      layered,
      activeAction,
      activeLower,
      activeUpper,
      oneShotTimer: 0,
      upperAttackTimer: 0,
      dashAnimTimer: 0,
      handProps,
    };

    const baseSlots = ['idle', 'run', 'attack', 'dash'].filter((k) => actions[k]);
    const animNote = animCount > 0
      ? `（已绑定 ${animCount} 段骨骼动画：${baseSlots.join('/') || 'auto'}）`
      : '（轻量化静态高模 · 自动启用动态步态）';
    this.onModelStatusChange(charId, true, `${statusLabel} ${animNote}`);
  }

  async tryAutoLoadAllGlbs() {
    const results = {};
    let manifest = null;
    try {
      const res = await fetch('/svl-characters/manifest.json');
      if (res.ok) manifest = await res.json();
    } catch {
      manifest = null;
    }

    await Promise.all(CHARACTER_ORDER.map(async (id) => {
      const entry = manifest?.[id];
      const files = entry?.files || [];
      const baseUrl = entry?.baseUrl || `/svl-characters/${id}/glb/`;

      // Prefer Mixamo FBX set if user placed .fbx files (idle.fbx / run.fbx / attack.fbx)
      const fbxFiles = files.filter((f) => /\.fbx$/i.test(f));
      if (fbxFiles.length > 0) {
        const urls = fbxFiles.map((f) => ({ name: f, url: `${baseUrl}${encodeURIComponent(f)}` }));
        results[id] = await this._loadFbxBundleIntoSlot(id, urls, `已自动加载 Mixamo 骨骼 (${fbxFiles.length} 文件)`);
        return;
      }

      // Otherwise load <id>.glb (or any .glb in that folder)
      const glbFile = files.find((f) => f.toLowerCase() === `${id}.glb`) || files.find((f) => /\.glb$/i.test(f));
      if (glbFile) {
        const url = `${baseUrl}${encodeURIComponent(glbFile)}`;
        results[id] = await this._loadGlbIntoSlot(id, url, `已自动加载 ${glbFile}`);
      } else {
        results[id] = false;
      }
    }));
    return results;
  }

  async loadUserModelFiles(charId, fileList) {
    const files = Array.from(fileList || []);
    if (files.length === 0) return false;

    const fbxFiles = files.filter((f) => /\.fbx$/i.test(f.name));
    if (fbxFiles.length > 0) {
      const items = fbxFiles.map((f) => ({ name: f.name, url: URL.createObjectURL(f) }));
      try {
        return await this._loadFbxBundleIntoSlot(charId, items, `已导入 ${fbxFiles.length} 个 FBX 动画`);
      } finally {
        setTimeout(() => items.forEach((it) => URL.revokeObjectURL(it.url)), 8000);
      }
    }

    const glbFile = files.find((f) => /\.(glb|gltf)$/i.test(f.name));
    if (!glbFile) return false;
    const url = URL.createObjectURL(glbFile);
    try {
      return await this._loadGlbIntoSlot(charId, url, `已导入 ${glbFile.name}`);
    } finally {
      setTimeout(() => URL.revokeObjectURL(url), 8000);
    }
  }

  _loadFbx(url) {
    return new Promise((resolve) => {
      this.fbxLoader.load(url, (obj) => resolve(obj), undefined, () => resolve(null));
    });
  }

  async _loadFbxBundleIntoSlot(charId, items, statusLabel) {
    // Pick base mesh file: prefer 'idle' / 't-pose' / first file that contains meshes
    const sorted = [...items].sort((a, b) => {
      const score = (n) => (/idle|stand|base|skin/i.test(n) ? 0 : /run/i.test(n) ? 1 : 2);
      return score(a.name) - score(b.name);
    });

    const loaded = await Promise.all(sorted.map(async (it) => ({
      name: it.name,
      obj: await this._loadFbx(it.url),
    })));

    const baseEntry = loaded.find((x) => {
      if (!x.obj) return false;
      let hasMesh = false;
      x.obj.traverse((c) => { if (c.isMesh) hasMesh = true; });
      return hasMesh;
    });
    if (!baseEntry) return false;

    const model = baseEntry.obj;
    this._tuneCharacterMaterials(model, charId, true);
    this._normalizeModel(model, 2.15);

    const mixer = new THREE.AnimationMixer(model);
    const actions = {};
    let totalClips = 0;

    for (const entry of loaded) {
      if (!entry.obj || !entry.obj.animations?.length) continue;
      this._bindClips(mixer, entry.obj.animations, entry.name, actions);
      totalClips += entry.obj.animations.length;
    }

    this._commitAvatar(charId, model, totalClips > 0 ? mixer : null, actions, statusLabel, totalClips);
    return true;
  }

  _loadGlbIntoSlot(charId, url, statusLabel) {
    return new Promise((resolve) => {
      this.gltfLoader.load(
        url,
        (gltf) => {
          const model = gltf.scene;
          this._tuneCharacterMaterials(model, charId, false);
          this._normalizeModel(model, 2.15);

          let mixer = null;
          const actions = {};
          const clips = gltf.animations || [];
          if (clips.length > 0) {
            mixer = new THREE.AnimationMixer(model);
            this._bindClips(mixer, clips, '', actions);
          }

          this._commitAvatar(charId, model, mixer, actions, statusLabel, clips.length);
          resolve(true);
        },
        undefined,
        () => resolve(false)
      );
    });
  }

  _buildTrioSpotlights() {
    for (const id of CHARACTER_ORDER) {
      const cfg = CHARACTERS[id];
      const g = new THREE.Group();
      const beam = new THREE.Mesh(
        new THREE.CylinderGeometry(0.45, 1.35, 11.5, 20, 1, true),
        new THREE.MeshBasicMaterial({
          color: cfg.colorInt,
          transparent: true,
          opacity: 0.24,
          side: THREE.DoubleSide,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      beam.position.y = 5.75;
      const floorRing = new THREE.Mesh(
        new THREE.RingGeometry(0.82, 1.15, 32),
        new THREE.MeshBasicMaterial({
          color: cfg.colorInt,
          transparent: true,
          opacity: 0.85,
          side: THREE.DoubleSide,
          blending: THREE.AdditiveBlending,
          depthWrite: false,
        })
      );
      floorRing.rotation.x = -Math.PI / 2;
      floorRing.position.y = 0.08;
      g.add(beam, floorRing);
      g.visible = false;
      this.root.add(g);
      this.trioSpotlights[id] = g;
    }
  }

  resetRunState() {
    this.swapStrikeCds = { luna: 0, skyler: 0, velvet: 0 };
    this.swapAdrenalineTimer = 0;
    this.tagOutState = null;
    this.trioEncoreTimer = 0;
    this.dashTimer = 0;
    this.dashCooldown = 0;
    this.extremeDodgeUsed = false;
    this.invulnTimer = 0;
    this.combatAimTimer = 0;
    for (const id of CHARACTER_ORDER) {
      if (this.avatars[id]) {
        this.avatars[id].group.position.set(0, 0, 0);
        this.avatars[id].group.scale.set(1, 1, 1);
        this.avatars[id].group.visible = (id === this.activeId);
      }
      if (this.trioSpotlights[id]) this.trioSpotlights[id].visible = false;
    }
  }

  startTrioEncore(duration = 2.85) {
    this.trioEncoreTimer = duration;
    this.invulnTimer = Math.max(this.invulnTimer, 1.45);
    this.tagOutState = null;
    // Trigger signature attack animations on ALL THREE band members simultaneously!
    for (const id of CHARACTER_ORDER) {
      const av = this.avatars[id];
      if (av) {
        av.group.visible = true;
        av.group.scale.set(1, 1, 1);
        if (av.mixer && av.actions.attackUpper && av.layered) {
          av.activeUpper?.fadeOut(0.05);
          const uAtk = av.actions.attackUpper;
          uAtk.reset().setEffectiveWeight(1).setEffectiveTimeScale(1.15).fadeIn(0.05).play();
          av.activeUpper = uAtk;
          av.upperAttackTimer = 0.45;
        }
      }
      if (this.trioSpotlights[id]) {
        this.trioSpotlights[id].visible = true;
      }
    }
    this.skyCameraMount.visible = true;
  }

  canTriggerSwapStrike(charId) {
    return (this.swapStrikeCds[charId] ?? 0) <= 0;
  }

  refreshSwapStrikes() {
    for (const id of CHARACTER_ORDER) {
      this.swapStrikeCds[id] = 0;
    }
  }

  consumeSwapStrike(charId) {
    this.swapStrikeCds[charId] = this.swapStrikeMaxCd;
    this.invulnTimer = Math.max(this.invulnTimer, charId === 'luna' ? 0.78 : 0.42);
    if (charId === 'luna') {
      this.swapAdrenalineTimer = 3.5;
    }
  }

  selectCharacter(charId, spawnBurst = true) {
    if (!CHARACTERS[charId]) return false;
    const prevId = this.activeId;
    const changed = prevId !== charId;
    this.activeId = charId;
    const cfg = CHARACTERS[charId];

    // If swapping during gameplay outside Trio Encore, let outgoing member linger briefly (ZZZ tag-out!)
    if (spawnBurst && changed && this.trioEncoreTimer <= 0 && this.avatars[prevId]) {
      const sideAngle = this.facingAngle + Math.PI * 0.72;
      this.tagOutState = {
        id: prevId,
        timer: 0.44,
        maxTimer: 0.44,
        offsetX: Math.sin(sideAngle) * 1.15,
        offsetZ: Math.cos(sideAngle) * 1.15,
        yaw: this.avatars[prevId].group.rotation.y,
      };
    }

    for (const id of CHARACTER_ORDER) {
      if (this.avatars[id]) {
        const keepForEncore = this.trioEncoreTimer > 0;
        const keepForTagOut = this.tagOutState && this.tagOutState.id === id;
        this.avatars[id].group.visible = (id === charId) || keepForEncore || Boolean(keepForTagOut);
        if (id === charId) {
          this.avatars[id].group.position.set(0, 0, 0);
          this.avatars[id].group.scale.set(1, 1, 1);
          this.avatars[id].group.rotation.y = this.facingAngle;
        }
      }
    }
    this.ring.material.color.setHex(cfg.colorInt);
    this.skyCameraMount.visible = (charId === 'skyler' || this.trioEncoreTimer > 0);

    if (spawnBurst && changed) {
      this._spawnAfterimage(cfg.colorInt);
    }
    return changed;
  }

  getActiveConfig() {
    return CHARACTERS[this.activeId];
  }

  getPosition() {
    return this.root.position;
  }

  triggerAttackAnim(isActiveSkill = false, targetYaw = null) {
    this.attackSwingTimer = 0.34;
    if (isActiveSkill) this.skillPulseTimer = 0.32;
    if (Number.isFinite(targetYaw)) {
      this.combatAimAngle = targetYaw;
      this.combatAimTimer = isActiveSkill ? 0.44 : 0.36;
    }
    const avatar = this.avatars[this.activeId];
    if (!avatar?.mixer) return;

    if (avatar.layered && avatar.actions.attackUpper) {
      // Upper-body layer plays full-power boxing 1-2 / scissor slash / butterfly cast EVEN WHILE RUNNING!
      if (avatar.dashAnimTimer > 0 && !isActiveSkill) return;
      const uAtk = avatar.actions.attackUpper;
      const spd = isActiveSkill ? 1.1 : 1.25;
      if (avatar.activeUpper && avatar.activeUpper !== uAtk) {
        avatar.activeUpper.fadeOut(0.06);
      }
      uAtk.reset().setEffectiveWeight(1).setEffectiveTimeScale(spd).fadeIn(0.05).play();
      avatar.activeUpper = uAtk;
      avatar.upperAttackTimer = Math.min(0.46, uAtk.getClip().duration / spd);
      return;
    }

    if (avatar.actions.attack) {
      if (this.isMoving && !isActiveSkill) return;
      if (avatar.oneShotTimer > 0.08 && !isActiveSkill) return;
      const atk = avatar.actions.attack;
      if (avatar.activeAction && avatar.activeAction !== atk) {
        avatar.activeAction.fadeOut(0.08);
      }
      atk.reset().setEffectiveTimeScale(isActiveSkill ? 1.18 : 1.32).fadeIn(0.06).play();
      avatar.activeAction = atk;
      avatar.oneShotTimer = Math.min(0.42, atk.getClip().duration / (isActiveSkill ? 1.18 : 1.32));
    }
  }

  updateIdlePreview(dt) {
    const avatar = this.avatars[this.activeId];
    if (avatar?.mixer) {
      avatar.mixer.update(dt);
    }
  }

  tryDash(moveX, moveZ, mods, audio) {
    if (this.dashCooldown > 0) return false;
    const dx = Math.abs(moveX) + Math.abs(moveZ) > 0.01 ? moveX : Math.sin(this.facingAngle);
    const dz = Math.abs(moveX) + Math.abs(moveZ) > 0.01 ? moveZ : Math.cos(this.facingAngle);
    this.dashDir.set(dx, 0, dz).normalize();
    this.dashTimer = 0.2;
    this.dashCooldown = 1.25 * mods.cdMult;
    this.extremeDodgeUsed = false;
    this.invulnTimer = Math.max(this.invulnTimer, 0.34);
    audio.playDash();
    this._spawnAfterimage(this.getActiveConfig().colorInt);

    const avatar = this.avatars[this.activeId];
    if (avatar?.mixer && avatar.actions.dash) {
      const dAct = avatar.actions.dash;
      if (avatar.layered) {
        if (avatar.activeLower) avatar.activeLower.fadeOut(0.05);
        if (avatar.activeUpper) avatar.activeUpper.fadeOut(0.05);
        dAct.reset().setEffectiveWeight(1).fadeIn(0.05).play();
        avatar.dashAnimTimer = 0.32;
        avatar.upperAttackTimer = 0;
      } else {
        if (avatar.activeAction && avatar.activeAction !== dAct) avatar.activeAction.fadeOut(0.06);
        dAct.reset().fadeIn(0.05).play();
        avatar.activeAction = dAct;
        avatar.oneShotTimer = 0.3;
      }
    }
    return true;
  }

  _spawnAfterimage(colorHex) {
    const ghost = new THREE.Mesh(
      new THREE.CylinderGeometry(0.32, 0.44, 1.85, 12),
      new THREE.MeshBasicMaterial({ color: colorHex, transparent: true, opacity: 0.65 })
    );
    ghost.position.copy(this.root.position);
    ghost.position.y = 0.92;
    this.scene.add(ghost);
    this.afterimages.push({ mesh: ghost, life: 0.32, maxLife: 0.32 });
  }

  update(dt, elapsed, inputDir, mods) {
    if (this.dashCooldown > 0) this.dashCooldown = Math.max(0, this.dashCooldown - dt);
    if (this.invulnTimer > 0) this.invulnTimer = Math.max(0, this.invulnTimer - dt);
    if (this.attackSwingTimer > 0) this.attackSwingTimer = Math.max(0, this.attackSwingTimer - dt);
    if (this.skillPulseTimer > 0) this.skillPulseTimer = Math.max(0, this.skillPulseTimer - dt);
    if (this.combatAimTimer > 0) this.combatAimTimer = Math.max(0, this.combatAimTimer - dt);
    if (this.swapAdrenalineTimer > 0) this.swapAdrenalineTimer = Math.max(0, this.swapAdrenalineTimer - dt);
    for (const id of CHARACTER_ORDER) {
      if (this.swapStrikeCds[id] > 0) {
        this.swapStrikeCds[id] = Math.max(0, this.swapStrikeCds[id] - dt);
      }
    }

    const cfg = this.getActiveConfig();
    const moveSpeed = cfg.speed * mods.speedMult;

    if (this.dashTimer > 0) {
      this.dashTimer -= dt;
      this.vel.copy(this.dashDir).multiplyScalar(moveSpeed * 2.75);
      if (Math.random() < 0.45) this._spawnAfterimage(cfg.colorInt);
    } else if (inputDir.lengthSq() > 0.001) {
      const desiredVel = inputDir.clone().normalize().multiplyScalar(moveSpeed);
      this.vel.lerp(desiredVel, 1 - Math.exp(-dt * 16));
      this.facingAngle = Math.atan2(desiredVel.x, desiredVel.z);
    } else {
      this.vel.multiplyScalar(Math.exp(-dt * 14));
      if (this.vel.lengthSq() < 0.002) this.vel.set(0, 0, 0);
    }

    this.root.position.addScaledVector(this.vel, dt);

    const dist = Math.hypot(this.root.position.x, this.root.position.z);
    const maxR = ARENA_RADIUS - 0.85;
    if (dist > maxR) {
      const k = maxR / dist;
      this.root.position.x *= k;
      this.root.position.z *= k;
    }

    const speedRatio = Math.min(1.25, this.vel.length() / Math.max(0.1, moveSpeed));
    this.isMoving = speedRatio > 0.08;
    const avatar = this.avatars[this.activeId];
    if (avatar) {
      // Turn toward target enemy during strike window so punches/slashes visually hit where the VFX goes!
      const desiredFacing = this.dashTimer > 0
        ? Math.atan2(this.dashDir.x, this.dashDir.z)
        : (this.combatAimTimer > 0 ? this.combatAimAngle : this.facingAngle);
      const curY = avatar.group.rotation.y;
      let diff = desiredFacing - curY;
      while (diff > Math.PI) diff -= Math.PI * 2;
      while (diff < -Math.PI) diff += Math.PI * 2;
      const turnRate = this.combatAimTimer > 0 ? 22 : 12;
      avatar.group.rotation.y += diff * (1 - Math.exp(-dt * turnRate));

      if (avatar.mixer) {
        avatar.mixer.update(dt);
        if (avatar.layered) {
          if (avatar.dashAnimTimer > 0) {
            avatar.dashAnimTimer = Math.max(0, avatar.dashAnimTimer - dt);
            if (avatar.dashAnimTimer <= 0) {
              avatar.actions.dash?.fadeOut(0.1);
              const wantL = this.isMoving ? avatar.actions.runLower : avatar.actions.idleLower;
              const wantU = this.isMoving ? avatar.actions.runUpper : avatar.actions.idleUpper;
              wantL.reset().setEffectiveWeight(1).fadeIn(0.1).play();
              wantU.reset().setEffectiveWeight(1).fadeIn(0.1).play();
              avatar.activeLower = wantL;
              avatar.activeUpper = wantU;
            }
          } else {
            // Lower body: continuous smooth Idle <-> Run (never interrupted by punches/attacks!)
            const wantLower = this.isMoving ? avatar.actions.runLower : avatar.actions.idleLower;
            if (wantLower === avatar.actions.runLower) {
              wantLower.setEffectiveTimeScale(Math.max(0.85, Math.min(1.45, speedRatio * 1.12)));
            }
            if (wantLower !== avatar.activeLower) {
              avatar.activeLower?.fadeOut(0.12);
              wantLower.reset().setEffectiveWeight(1).fadeIn(0.12).play();
              avatar.activeLower = wantLower;
            }

            // Upper body: full-power Attack overlay OR phase-synced Idle/Run arms!
            if (avatar.upperAttackTimer > 0) {
              avatar.upperAttackTimer = Math.max(0, avatar.upperAttackTimer - dt);
            } else {
              const wantUpper = this.isMoving ? avatar.actions.runUpper : avatar.actions.idleUpper;
              if (wantUpper === avatar.actions.runUpper) {
                wantUpper.setEffectiveTimeScale(Math.max(0.85, Math.min(1.45, speedRatio * 1.12)));
              }
              if (wantUpper !== avatar.activeUpper) {
                avatar.activeUpper?.fadeOut(0.10);
                wantUpper.reset().setEffectiveWeight(1);
                // Sync arm phase cleanly with running legs!
                if (wantUpper === avatar.actions.runUpper && avatar.activeLower === avatar.actions.runLower) {
                  wantUpper.time = avatar.activeLower.time;
                }
                wantUpper.fadeIn(0.10).play();
                avatar.activeUpper = wantUpper;
              }
            }
          }
        } else if (avatar.oneShotTimer > 0) {
          avatar.oneShotTimer = Math.max(0, avatar.oneShotTimer - dt);
        } else {
          const desired = this.isMoving
            ? (avatar.actions.run || avatar.actions.default)
            : (avatar.actions.idle || avatar.actions.default);
          if (desired === avatar.actions.run) {
            desired.setEffectiveTimeScale(Math.max(0.85, Math.min(1.45, speedRatio * 1.12)));
          }
          if (desired && desired !== avatar.activeAction) {
            if (avatar.activeAction) avatar.activeAction.fadeOut(0.14);
            desired.reset().fadeIn(0.14).play();
            avatar.activeAction = desired;
          }
        }

        // Animate Skyler's Sculta scissor blade & Velvet's Gothic Vampire-Butterfly Wings!
        if (avatar.handProps && avatar.handProps.length > 0) {
          const flaring = avatar.upperAttackTimer > 0 || this.attackSwingTimer > 0;
          for (const hp of avatar.handProps) {
            if (hp.kind === 'wings' && hp.wings) {
              const { root, left, right } = hp.wings;
              const flapFreq = flaring ? 15.0 : (this.isMoving ? 7.5 : 3.2);
              const flapAmp = flaring ? 0.36 : (this.isMoving ? 0.22 : 0.14);
              const baseSweep = flaring ? 0.18 : 0.48;
              const flap = Math.sin(elapsed * flapFreq) * flapAmp;
              left.pivot.rotation.y = -(baseSweep + flap);
              right.pivot.rotation.y = (baseSweep + flap);
              const targetSc = flaring ? 1.28 : 0.96;
              const cur = root.scale.x;
              root.scale.setScalar(cur + (targetSc - cur) * (1 - Math.exp(-dt * 12)));
              const targetOp = flaring ? 0.88 : 0.52;
              for (const m of [...left.mats, ...right.mats]) {
                m.opacity += (targetOp - m.opacity) * (1 - Math.exp(-dt * 12));
              }
            } else if (hp.kind === 'guitar' && hp.group) {
              // Subtle rockstar guitar resonance bounce & neck tilt when strumming a power chord!
              const base = hp.baseScale || 0.70;
              const vib = flaring ? Math.sin(elapsed * 42) * 0.025 : 0;
              const targetSc = flaring ? base * 1.06 + vib : base;
              const cur = hp.group.scale.x;
              hp.group.scale.setScalar(cur + (targetSc - cur) * (1 - Math.exp(-dt * 18)));
              const targetZ = (hp.baseRotZ || 2.13) + (flaring ? Math.sin(elapsed * 22) * 0.08 : 0);
              hp.group.rotation.z += (targetZ - hp.group.rotation.z) * (1 - Math.exp(-dt * 16));
            } else if (hp.group) {
              const base = hp.baseScale || 1.0;
              const targetSc = flaring ? base * 1.16 : base;
              const cur = hp.group.scale.x;
              const next = cur + (targetSc - cur) * (1 - Math.exp(-dt * 16));
              hp.group.scale.setScalar(next);
            }
          }
        }

        avatar.group.position.y = 0;
        avatar.group.rotation.x = 0;
        avatar.group.rotation.z = 0;
        avatar.group.scale.set(1, 1, 1);
      } else {
        // Silky, grounded hover/glide motion for static unrigged models (zero twitching!)
        const blendEase = 1 - Math.exp(-dt * 9);
        const clampedSpeed = Math.min(1, speedRatio);
        this.moveBlend += (clampedSpeed - this.moveBlend) * blendEase;
        this.walkPhase += clampedSpeed * dt * 6.8;

        // C-infinity smooth stride lift (zero velocity at soles contact, never sinks below y=0)
        const strideLift = (1 - Math.cos(this.walkPhase)) * 0.5 * 0.042 * this.moveBlend;
        const dashLift = this.dashTimer > 0 ? 0.08 : 0;
        const targetY = strideLift + dashLift;
        this.smoothY += (targetY - this.smoothY) * (1 - Math.exp(-dt * 14));

        // Local forward momentum lean (YXZ order so X is always local forward!)
        const skillWave = this.skillPulseTimer > 0 ? Math.sin((this.skillPulseTimer / 0.26) * Math.PI) : 0;
        const targetTiltX = this.moveBlend * 0.095 + (this.dashTimer > 0 ? 0.14 : 0) + skillWave * 0.045;
        // Gentle smooth banking into turns instead of rigid side-to-side wobble
        const targetTiltZ = THREE.MathUtils.clamp(-diff * 0.14 * this.moveBlend, -0.065, 0.065);

        const tiltEase = 1 - Math.exp(-dt * 11);
        this.smoothTiltX += (targetTiltX - this.smoothTiltX) * tiltEase;
        this.smoothTiltZ += (targetTiltZ - this.smoothTiltZ) * tiltEase;

        // Calm breathing scale when idle + gentle skill-cast pop (pivoted from ground soles)
        const breathe = Math.sin(elapsed * 2.2) * 0.007 * (1 - this.moveBlend * 0.5);
        const sy = 1 + breathe + skillWave * 0.032;
        const sxz = 1 - breathe * 0.45 - skillWave * 0.015;

        avatar.group.position.y = this.smoothY;
        avatar.group.rotation.x = this.smoothTiltX;
        avatar.group.rotation.z = this.smoothTiltZ;
        avatar.group.scale.set(sxz, sy, sxz);
      }

      if (this.invulnTimer > 0.25 && this.dashTimer <= 0 && this.trioEncoreTimer <= 0) {
        avatar.group.visible = Math.floor(elapsed * 10) % 2 === 0;
      } else {
        avatar.group.visible = true;
      }
    }

    // Update ZZZ-style lingering outgoing teammate (tag-out follow-through -> smooth dissolve)
    if (this.tagOutState && this.trioEncoreTimer <= 0) {
      const ts = this.tagOutState;
      ts.timer -= dt;
      const outAv = this.avatars[ts.id];
      if (ts.timer <= 0 || ts.id === this.activeId) {
        if (outAv && ts.id !== this.activeId) {
          outAv.group.visible = false;
          outAv.group.position.set(0, 0, 0);
          outAv.group.scale.set(1, 1, 1);
        }
        this.tagOutState = null;
      } else if (outAv) {
        const prog = 1 - ts.timer / ts.maxTimer;
        outAv.group.visible = true;
        outAv.group.position.set(ts.offsetX * (0.45 + prog * 0.85), prog * 0.12, ts.offsetZ * (0.45 + prog * 0.85));
        outAv.group.rotation.y = ts.yaw;
        const shrink = prog > 0.55 ? Math.max(0.05, 1 - (prog - 0.55) / 0.45) : 1.0;
        outAv.group.scale.setScalar(shrink);
        if (outAv.mixer) outAv.mixer.update(dt);
      }
    }

    // Update Q Ultimate: TRIO ENCORE ON-STAGE FORMATION (All 3 S.V.L members performing together!)
    if (this.trioEncoreTimer > 0) {
      this.trioEncoreTimer = Math.max(0, this.trioEncoreTimer - dt);
      const others = CHARACTER_ORDER.filter((id) => id !== this.activeId);
      const activeYaw = this.avatars[this.activeId]?.group.rotation.y ?? this.facingAngle;
      const cosY = Math.cos(activeYaw);
      const sinY = Math.sin(activeYaw);
      const fadeOutScale = this.trioEncoreTimer < 0.35 ? Math.max(0.05, this.trioEncoreTimer / 0.35) : 1.0;

      // Active member spotlight at (0, 0, 0)
      if (this.trioSpotlights[this.activeId]) {
        this.trioSpotlights[this.activeId].visible = true;
        this.trioSpotlights[this.activeId].position.set(0, 0, 0);
        this.trioSpotlights[this.activeId].scale.setScalar(fadeOutScale);
      }

      // Flanking V-formation concert positions (-2.05 left, +2.05 right, -0.55 back)
      const flanks = [
        { lx: -2.05, lz: -0.55 },
        { lx: 2.05, lz: -0.55 },
      ];
      others.forEach((oid, idx) => {
        const av = this.avatars[oid];
        const fl = flanks[idx];
        const wx = fl.lx * cosY + fl.lz * sinY;
        const wz = -fl.lx * sinY + fl.lz * cosY;
        if (av) {
          av.group.visible = true;
          av.group.position.lerp(new THREE.Vector3(wx, 0, wz), 1 - Math.exp(-dt * 12));
          av.group.rotation.y = activeYaw;
          av.group.scale.setScalar(fadeOutScale);
          if (av.mixer) {
            av.mixer.update(dt);
            // Keep both bandmates continuously firing their signature animations on stage!
            if (av.layered && av.actions.attackUpper) {
              av.upperAttackTimer -= dt;
              if (av.upperAttackTimer <= 0) {
                av.activeUpper?.fadeOut(0.06);
                const uAtk = av.actions.attackUpper;
                uAtk.reset().setEffectiveWeight(1).setEffectiveTimeScale(1.18).fadeIn(0.05).play();
                av.activeUpper = uAtk;
                av.upperAttackTimer = Math.max(0.36, uAtk.getClip().duration / 1.18);
              }
              const wantL = this.isMoving ? av.actions.runLower : av.actions.idleLower;
              if (wantL && wantL !== av.activeLower) {
                av.activeLower?.fadeOut(0.12);
                wantL.reset().setEffectiveWeight(1).fadeIn(0.12).play();
                av.activeLower = wantL;
              }
            }
          }
          // Flare Velvet's wings & Skyler's guitar during concert encore!
          if (av.handProps) {
            for (const hp of av.handProps) {
              if (hp.kind === 'wings' && hp.wings) {
                const flap = Math.sin(elapsed * 16) * 0.38;
                hp.wings.left.pivot.rotation.y = -(0.16 + flap);
                hp.wings.right.pivot.rotation.y = (0.16 + flap);
                hp.wings.root.scale.setScalar(1.32);
                for (const m of [...hp.wings.left.mats, ...hp.wings.right.mats]) m.opacity = 0.9;
              } else if (hp.kind === 'guitar' && hp.group) {
                hp.group.scale.setScalar((hp.baseScale || 0.70) * (1.06 + Math.sin(elapsed * 42) * 0.025));
                hp.group.rotation.z = (hp.baseRotZ || 2.13) + Math.sin(elapsed * 22) * 0.09;
              }
            }
          }
        }
        if (this.trioSpotlights[oid]) {
          this.trioSpotlights[oid].visible = true;
          this.trioSpotlights[oid].position.set(av ? av.group.position.x : wx, 0, av ? av.group.position.z : wz);
          this.trioSpotlights[oid].scale.setScalar(fadeOutScale);
        }
      });

      if (this.trioEncoreTimer <= 0) {
        // Concert finale ended -> cleanly restore solo active member
        for (const id of CHARACTER_ORDER) {
          if (this.trioSpotlights[id]) this.trioSpotlights[id].visible = false;
          if (id !== this.activeId && this.avatars[id]) {
            this.avatars[id].group.visible = false;
            this.avatars[id].group.position.set(0, 0, 0);
            this.avatars[id].group.scale.set(1, 1, 1);
          }
        }
        this.skyCameraMount.visible = (this.activeId === 'skyler');
      }
    }

    if (this.skyCameraMount.visible) {
      const a = elapsed * 2.2;
      this.skyCameraMount.position.set(
        Math.cos(a) * 0.95,
        1.45 + Math.sin(elapsed * 3.5) * 0.12,
        Math.sin(a) * 0.95
      );
      this.skyCameraMount.rotation.y = this.facingAngle + Math.sin(elapsed * 2) * 0.3;
    }

    for (let i = this.afterimages.length - 1; i >= 0; i--) {
      const a = this.afterimages[i];
      a.life -= dt;
      if (a.life <= 0) {
        this.scene.remove(a.mesh);
        a.mesh.geometry.dispose();
        a.mesh.material.dispose();
        this.afterimages.splice(i, 1);
      } else {
        a.mesh.material.opacity = (a.life / a.maxLife) * 0.6;
        a.mesh.scale.setScalar(1 + (1 - a.life / a.maxLife) * 0.25);
      }
    }
  }
}
