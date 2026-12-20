export const STYLE_TIERS = [
  { rank: 'C', min: 1, max: 28, title: 'CHAOTIC', color: '#60a5fa', critBonus: 0.03, ultBonus: 1.05, decay: 6.5 },
  { rank: 'B', min: 28, max: 65, title: 'BRUTAL BEATS', color: '#00e6a8', critBonus: 0.06, ultBonus: 1.12, decay: 9.0 },
  { rank: 'A', min: 65, max: 112, title: 'ANARCHY RIOT', color: '#a8ec45', critBonus: 0.10, ultBonus: 1.20, decay: 12.5 },
  { rank: 'S', min: 112, max: 165, title: 'SAVAGE STAGE', color: '#ed70a7', critBonus: 0.16, ultBonus: 1.32, decay: 16.5 },
  { rank: 'SSS', min: 165, max: 225, title: '秩序外狂潮', color: '#fde047', critBonus: 0.25, ultBonus: 1.48, decay: 21.0 },
];

export class StyleSystem {
  constructor() {
    this.reset();
  }

  reset() {
    this.score = 0;
    this.hits = 0;
    this.maxCombo = 0;
    this.holdTimer = 0;
    this.lastTierIdx = -1;
    this.recentSources = [];
    this.sourceCooldowns = new Map();
    this.lastRankUp = null;
  }

  _tierIndex(score = this.score) {
    if (score < 1) return -1;
    for (let i = STYLE_TIERS.length - 1; i >= 0; i--) {
      if (score >= STYLE_TIERS[i].min) return i;
    }
    return 0;
  }

  _addScore(basePts, sourceTag, now) {
    // Variety multiplier rewards weaving swaps, skills, dodges & different weapons
    const seenRecently = this.recentSources.includes(sourceTag);
    const mult = seenRecently ? 1.0 : 1.4;
    if (!seenRecently) {
      this.recentSources.push(sourceTag);
      if (this.recentSources.length > 3) this.recentSources.shift();
    }
    this.score = Math.min(225, this.score + basePts * mult);
    this.holdTimer = 2.8;

    const newIdx = this._tierIndex();
    if (newIdx > this.lastTierIdx) {
      this.lastRankUp = STYLE_TIERS[newIdx].rank;
    }
    this.lastTierIdx = newIdx;
    return now;
  }

  registerHit(sourceTag = 'hit') {
    this.hits += 1;
    if (this.hits > this.maxCombo) this.maxCombo = this.hits;
    const now = performance.now();
    const last = this.sourceCooldowns.get(sourceTag) || 0;
    // Cap same-frame AoE spam while still letting every enemy hit tick up the HIT counter!
    const pts = now - last < 90 ? 1.2 : 4.2;
    if (now - last >= 90) this.sourceCooldowns.set(sourceTag, now);
    this._addScore(pts, sourceTag, now);
    this.holdTimer = 2.8;
  }

  registerKill() {
    this._addScore(5.2, 'kill', performance.now());
  }

  registerAction(actionTag, points = 24) {
    this.hits += 1;
    if (this.hits > this.maxCombo) this.maxCombo = this.hits;
    this._addScore(points, actionTag, performance.now());
    this.holdTimer = Math.max(this.holdTimer, 3.2);
  }

  onPlayerDamaged() {
    this.score *= 0.45;
    if (this.score < 1) this.score = 0;
    this.hits = 0;
    this.holdTimer = 1.4;
    this.lastTierIdx = this._tierIndex();
  }

  consumeRankUp() {
    const r = this.lastRankUp;
    this.lastRankUp = null;
    return r;
  }

  update(dt) {
    if (this.score <= 0) {
      this.hits = 0;
      this.lastTierIdx = -1;
      return;
    }
    if (this.holdTimer > 0) {
      this.holdTimer -= dt;
      return;
    }
    const idx = this._tierIndex();
    const decay = idx >= 0 ? STYLE_TIERS[idx].decay : 8;
    this.score = Math.max(0, this.score - decay * dt);
    this.lastTierIdx = this._tierIndex();
    if (this.score <= 0) {
      this.hits = 0;
      this.recentSources = [];
    }
  }

  getSnapshot() {
    const idx = this._tierIndex();
    if (idx < 0) {
      return {
        active: false,
        rank: 'C',
        title: 'READY',
        color: '#60a5fa',
        critBonus: 0,
        ultBonus: 1.0,
        progressPct: 0,
        hits: 0,
        maxCombo: this.maxCombo,
      };
    }
    const t = STYLE_TIERS[idx];
    const span = Math.max(1, t.max - t.min);
    const pct = Math.max(4, Math.min(100, ((this.score - t.min) / span) * 100));
    return {
      active: true,
      rank: t.rank,
      title: t.title,
      color: t.color,
      critBonus: t.critBonus,
      ultBonus: t.ultBonus,
      progressPct: pct,
      hits: this.hits,
      maxCombo: this.maxCombo,
    };
  }
}
