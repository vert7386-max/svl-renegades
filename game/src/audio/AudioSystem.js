export class AudioSystem {
  constructor() {
    this.ctx = null;
    this.bgmAudio = null;
    this.bgmEnabled = true;
    this.started = false;
  }

  getBgmElement() {
    if (!this.bgmAudio) {
      this.bgmAudio = new Audio('/audio/bgm_svl.mp3');
      this.bgmAudio.loop = true;
      this.bgmAudio.volume = 0.28;
    }
    return this.bgmAudio;
  }

  init() {
    if (!this.ctx) {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (AudioCtx) this.ctx = new AudioCtx();
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    const el = this.getBgmElement();
    if (this.bgmEnabled && el.paused) {
      el.play().then(() => { this.started = true; }).catch(() => {});
    } else if (!el.paused) {
      this.started = true;
    }
  }

  toggleBgm(forceState = null) {
    this.bgmEnabled = forceState !== null ? Boolean(forceState) : !this.bgmEnabled;
    const el = this.getBgmElement();
    if (this.bgmEnabled) {
      el.play().then(() => { this.started = true; }).catch(() => {});
    } else {
      el.pause();
    }
    return this.bgmEnabled;
  }

  tone(freq, dur = 0.1, type = 'triangle', gainVal = 0.08, endFreq = null) {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    if (endFreq !== null) {
      osc.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), now + dur);
    }
    g.gain.setValueAtTime(gainVal, now);
    g.gain.exponentialRampToValueAtTime(0.0008, now + dur);
    osc.connect(g);
    g.connect(this.ctx.destination);
    osc.start(now);
    osc.stop(now + dur + 0.01);
  }

  playPunch(comboStep = 0) {
    if (comboStep >= 2) {
      // Heavyweight KO Finisher: sub-bass slam + leather crack + golden impact ring!
      this.tone(220, 0.13, 'sawtooth', 0.12, 42);
      this.tone(88, 0.18, 'sine', 0.15, 28);
      this.tone(580, 0.08, 'triangle', 0.065, 160);
    } else if (comboStep === 1) {
      this.tone(185, 0.10, 'sawtooth', 0.10, 50);
      this.tone(106, 0.12, 'sine', 0.12, 34);
    } else {
      this.tone(165, 0.08, 'sawtooth', 0.09, 54);
      this.tone(96, 0.10, 'sine', 0.11, 38);
    }
  }

  playScissor() {
    // Punchy cyberpunk electric guitar power-chord riff (E5 + octave harmonic!)
    this.tone(165, 0.14, 'sawtooth', 0.065, 155);
    this.tone(247, 0.13, 'sawtooth', 0.055, 235);
    this.tone(330, 0.11, 'square', 0.032, 315);
  }

  playButterfly() {
    this.tone(587, 0.09, 'sine', 0.045, 880);
    this.tone(880, 0.11, 'triangle', 0.035, 1175);
  }

  playShutter() {
    this.tone(1400, 0.04, 'square', 0.07, 420);
    setTimeout(() => this.tone(920, 0.09, 'sine', 0.06, 260), 45);
  }

  playSwap(charId) {
    const base = charId === 'luna' ? 330 : charId === 'skyler' ? 440 : 523;
    this.tone(base, 0.08, 'triangle', 0.07, base * 1.5);
  }

  playSwapStrike(charId) {
    // High-energy ZZZ-style Tag-In Assist chime + signature instrument burst!
    this.tone(587, 0.07, 'triangle', 0.08, 880);
    if (charId === 'luna') {
      setTimeout(() => this.playPunch(), 35);
      setTimeout(() => this.tone(110, 0.18, 'sawtooth', 0.11, 38), 55);
    } else if (charId === 'skyler') {
      setTimeout(() => this.playScissor(), 30);
      setTimeout(() => this.tone(440, 0.16, 'sawtooth', 0.07, 660), 65);
    } else {
      setTimeout(() => this.playButterfly(), 30);
      setTimeout(() => this.tone(784, 0.22, 'sine', 0.075, 1175), 60);
    }
  }

  playDash() {
    this.tone(360, 0.1, 'sine', 0.055, 140);
  }

  playPickup(isHeal = false) {
    if (isHeal) {
      this.tone(523, 0.1, 'sine', 0.07, 659);
      setTimeout(() => this.tone(784, 0.14, 'sine', 0.07, 1046), 70);
    } else {
      this.tone(740, 0.06, 'triangle', 0.04, 1080);
    }
  }

  playLevelUp() {
    [440, 554, 659, 880].forEach((f, i) => {
      setTimeout(() => this.tone(f, 0.16, 'triangle', 0.075), i * 65);
    });
  }

  playUltimate() {
    this.tone(110, 0.55, 'sawtooth', 0.12, 42);
    [330, 440, 554, 659, 880].forEach((f, i) => {
      setTimeout(() => this.tone(f, 0.35, 'triangle', 0.07, f * 1.25), i * 55);
    });
  }

  playHitPlayer() {
    this.tone(140, 0.16, 'sawtooth', 0.11, 55);
  }

  playShatter(big = false) {
    if (big) {
      this.tone(120, 0.45, 'sawtooth', 0.14, 32);
      [620, 880, 1240, 1560].forEach((f, i) => {
        setTimeout(() => this.tone(f, 0.24, 'triangle', 0.065, f * 0.55), i * 35);
      });
    } else {
      this.tone(540 + Math.random() * 240, 0.075, 'triangle', 0.04, 210);
      this.tone(180, 0.07, 'sine', 0.05, 68);
    }
  }

  playBossCharge() {
    this.tone(196, 0.34, 'sawtooth', 0.065, 440);
    this.tone(294, 0.32, 'sine', 0.05, 587);
  }

  playBossSlam() {
    this.tone(130, 0.26, 'sawtooth', 0.12, 34);
    this.tone(72, 0.30, 'sine', 0.14, 26);
  }

  playBossVolley() {
    this.tone(310, 0.14, 'square', 0.045, 160);
    this.tone(466, 0.14, 'triangle', 0.045, 233);
  }

  playBossRoar() {
    this.tone(92, 0.72, 'sawtooth', 0.14, 36);
    this.tone(138, 0.65, 'sawtooth', 0.10, 48);
    setTimeout(() => this.tone(587, 0.38, 'triangle', 0.08, 220), 90);
  }

  playExtremeDodge() {
    // Vital View time-warp shimmer + deep bass drop
    this.tone(988, 0.24, 'sine', 0.075, 247);
    this.tone(1480, 0.14, 'triangle', 0.055, 1975);
    setTimeout(() => this.tone(110, 0.28, 'sine', 0.11, 46), 40);
  }

  playRankUp(rank) {
    const base = rank === 'SSS' ? 784 : rank === 'S' ? 659 : 523;
    this.tone(base, 0.10, 'triangle', 0.055, base * 1.25);
    if (rank === 'S' || rank === 'SSS') {
      setTimeout(() => this.tone(base * 1.5, 0.18, 'triangle', 0.06, base * 2.0), 55);
    }
  }
}
