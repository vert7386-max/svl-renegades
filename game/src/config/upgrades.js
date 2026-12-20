export const UPGRADE_POOL = [
  {
    id: 'lm07_wrap',
    tag: 'LUNA · 荆棘粉',
    tagColor: '#ED70A7',
    title: 'LM-07 三圈半绷带',
    desc: '全队基础伤害 +25%，露娜拳击冲击波范围与击退显著提升。',
    apply(mods) { mods.damageMult += 0.25; mods.lunaRadius += 0.9; },
  },
  {
    id: 'g15_overclock',
    tag: 'SKYLER · 故障绿',
    tagColor: '#00E6A8',
    title: 'G15 齿轮护腕超频',
    desc: '全队攻击频率 +22%，斯凯勒赛博电吉他音浪额外多挥出 1 道和弦斩。',
    apply(mods) { mods.fireRateMult += 0.22; mods.skylerExtraArc += 1; },
  },
  {
    id: 'butterflies_137',
    tag: 'VELVET · 星轨蓝',
    tagColor: '#3B82F6',
    title: '137 蝴蝶分裂残影',
    desc: '薇洛蒂每次齐射额外追加 2 只星轨蓝追踪蝴蝶，弹速提升。',
    apply(mods) { mods.velvetButterflies += 2; },
  },
  {
    id: 'tomato_thermos',
    tag: '番茄教补给',
    tagColor: '#FB7185',
    title: '特调无糖番茄汁保温杯',
    desc: '立即回复 45 点生命值，且最大生命值上限 +30。',
    apply(mods, state) {
      state.maxHp += 30;
      state.hp = Math.min(state.maxHp, state.hp + 45);
    },
  },
  {
    id: 'sky_flash_lens',
    tag: 'SKYLER · 道具共振',
    tagColor: '#A8EC45',
    title: 'SKY 复古镜头闪光扩增',
    desc: '主动技冷却缩减 -18%，斯凯勒相机闪光定格时间延长 +1.2 秒。',
    apply(mods) { mods.cdMult *= 0.82; mods.freezeBonus += 1.2; },
  },
  {
    id: 'star_sticker',
    tag: 'VELVET · 传送符文',
    tagColor: '#60A5FA',
    title: '两块钱闪粉星星贴纸',
    desc: '移动速度 +14%，冲刺后原地留下星轨蓝爆炸符文伤害追击敌人。',
    apply(mods) { mods.speedMult += 0.14; mods.dashNova = true; },
  },
  {
    id: 'orbit_gears',
    tag: '永夜齿轮共鸣',
    tagColor: '#00E6A8',
    title: '倒悬齿轮伴飞炮台',
    desc: '召唤 +1 枚绕身高速旋转的 Sculta 故障绿齿轮，自动切割近身怪物。',
    apply(mods) { mods.orbitGears += 1; },
  },
  {
    id: 'cyrus_violin',
    tag: '配角羁绊 · 赛勒斯',
    tagColor: '#C084FC',
    title: '黑石庄园小提琴和弦',
    desc: '暴击率 +18%（暴击造成 1.8 倍伤害），并加快「三重共振」充能速度 +25%。',
    apply(mods) { mods.critChance += 0.18; mods.ultChargeMult += 0.25; },
  },
  {
    id: 'osborn_brace',
    tag: '配角羁绊 · 奥斯本',
    tagColor: '#F472B6',
    title: '防震机械护腕改造',
    desc: '受击后无敌时间延长，且每次冲刺回复 4 点生命值。',
    apply(mods) { mods.dashHeal += 4; mods.maxHpBonus += 15; },
  },
  {
    id: 'eddie_wifi_137',
    tag: '配角羁绊 · 埃迪·陈',
    tagColor: '#A8EC45',
    title: '星轨便利店暗号 137SVL',
    desc: '经验齿轮与番茄汁拾取磁吸范围 +65%，经验获取 +25%。',
    apply(mods) { mods.pickupRadius += 2.6; mods.xpMult += 0.25; },
  },
];

export function pickThreeUpgrades() {
  const pool = [...UPGRADE_POOL];
  const out = [];
  while (out.length < 3 && pool.length > 0) {
    const idx = Math.floor(Math.random() * pool.length);
    out.push(pool.splice(idx, 1)[0]);
  }
  return out;
}
