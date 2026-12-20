// Canonical lore, member files, discography, twin worlds, BBS posts & encrypted archives
// Strictly aligned with SVL_MASTER_HANDOFF.md

export const BAND_META = {
  cnName: '秩序外叛逃',
  enName: 'OUT OF ORDER RENEGADES',
  shortCode: 'S·V·L',
  emblemName: '故障蝴蝶 // Glitch Butterfly',
  cipherCode: '137SVL',
  manifesto: '“我们的叛逃，不是打破世界，而是在世界的裂缝里，种出带刺的花。”',
  essence:
    '表面上是三名叛逆高中少女组成的跨次元视觉系摇滚乐队（融合拳击节奏、机械故障时尚与超自然舞台特效）；暗地里则是薇洛蒂建立的“超自然—人类”缓冲实验场——用 LIVE 应援灯收集人类信念力，以“番茄教”仪式加固永夜裂隙结界。',
};

export const MEMBERS = [
  {
    id: 'skyler',
    no: 'NO.01',
    nameCn: '斯凯勒·格林',
    nameEn: 'SKYLER GREEN',
    codename: 'S / SKY / G15 / GLITCH QUEEN',
    role: '门面 · 服装与机械装置总监 · 电吉他 / 主 Riff',
    mbti: 'ENTJ（结构化理性 × 跨界解构创新）',
    colorHex: '#009999',
    neonHex: '#00e6a8',
    subColorHex: '#ec4899',
    colorName: '故障绿 #009999',
    wingNote: '机械齿轮翼 · 故障绿光',
    appearance:
      '冷白肤色与深青绿色蓬松短发，右侧刘海别两枚斜排黑色一字发夹；极度清冷灰白瞳孔，穿黑漆皮拼接背带短裙（胸口荧光绿 SKY）与条纹机能袖套，领口挂镭射墨镜、腰挂复古银黑相机。',
    props: [
      '老格林的旧画布碎片与旧画笔',
      '打磨锋利的旧裁缝剪刀 & 赛博电吉他音刃',
      '内刻 G&G / SVL 的齿轮战术护腕（G15）',
      '缝纫机 × 电竞双操工作台',
    ],
    quotes: [
      '“你的人生碎了，就把它缝成战袍。”',
      '“别把破洞当成伤口，那是布料呼吸的地方，也是我下针的地方。”',
      '“这条裙摆的开衩，是为了让我在反杀时能更快甩鼠标——时尚，是穿在身上的战术。”',
    ],
    combatSummary: '中远程电吉他三叉荧光音浪压制，[E] SKY 相机快门闪烁强控定格全屏敌人。',
    uvSecret: 'UV 隐藏刻痕 [G&G // G15]：老格林画廊地下室那扇没锁的铁门后，裁缝剪刀最初不是用来剪布料的，而是用来剪断“记忆丝线”。',
    portrait: '/portraits/skyler.jpg',
    artworkMain: '/gallery/skyler_style_riot.jpg',
    artworkMainLabel: 'STYLE RIOT · 地下潮流大片',
    artwork3View: '/gallery/skyler_3view.webp',
    artworkExtra: null,
    artworkExtraLabel: null,
  },
  {
    id: 'luna',
    no: 'NO.02',
    nameCn: '露娜·莫恩 Shine',
    nameEn: 'LUNA MOONSHINE',
    codename: 'L / LM-07 / 绷带战神',
    role: '队长（沉默领袖）· 硬核 Rapper · 主战近身拳手',
    mbti: 'ISTJ（身体记忆 × 硬核实用主义反叛）',
    colorHex: '#ed70a7',
    neonHex: '#f472b6',
    subColorHex: '#e11d48',
    colorName: '荆棘粉 #ED70A7',
    wingNote: '拳击绷带翼 · 荆棘绯红',
    appearance:
      '高挑利落健康小麦色肌肤，鼻梁斜贴白色创可贴；低饱和浅樱花粉长双麻花辫与黑色 X 形交叉发夹，压低纯黑鸭舌棒球帽。身穿黑白 VINTAGE BOXER 运动服，双手紧缠防脱臼白色绷带，肩挎磨损暗红复古皮质拳套。',
    props: [
      'LM-07 三圈半防脱臼绷带（家族咖啡豆刺绣）',
      '内藏迷你拳套糖纸与 V/G/O 刺绣的齿轮护腕',
      '家族雕花咖啡杯改造的绷带收纳盒',
      '奥斯本通宵改制的防震关节拳套架',
    ],
    quotes: [
      '“我的拳头，比任何咖啡杯都更滚烫！”',
      '“绷带不是束缚，是让破碎发光的仪式。”',
      '“父亲说咖啡杯不该沾血——但我的绷带，偏要染着咖啡豆和鲜血。”',
    ],
    combatSummary: '贴身左刺拳 → 右摆拳 → 上勾重拳三段破甲连打，常驻 30% 绷带减伤，[E] 裂地连打震荡眩晕+回血。',
    uvSecret: 'UV 隐藏刺绣 [LM-07 // O+V]：每逢暴雨夜右手虎口旧伤发疼时，露娜都会在绷带最内层多缠半圈——那半圈只留给舞台背后要护住的人。',
    portrait: '/portraits/luna.jpg',
    artworkMain: '/gallery/luna_rain_boxer.webp',
    artworkMainLabel: 'RAIN BOXER · 霓虹雨夜电影剧照',
    artwork3View: '/gallery/luna_3view.webp',
    artworkExtra: '/gallery/luna_scrapbook.jpg',
    artworkExtraLabel: 'NO.02 手账档案设定卡',
  },
  {
    id: 'velvet',
    no: 'NO.03',
    nameCn: '薇洛蒂·夜影',
    nameEn: 'VELVET NIGHTSHADE',
    codename: 'V / V宝 / 137代昼行者 / 番茄教主',
    role: '主唱（血族魔力颤音）· 主舞 · 主 C · 忙内',
    mbti: 'INTP（用“甜心迷信”伪装高阶永夜魔法）',
    colorHex: '#1a73e8',
    neonHex: '#3b82f6',
    subColorHex: '#a855f7',
    colorName: '星轨蓝 #1A73E8',
    wingNote: '魔法鳞片蝴蝶翼 · 137 星轨蓝',
    appearance:
      '极度苍白冷瓷肌肤，浓郁午夜钴蓝色波浪长发配黑蕾丝发箍与五角星传送门发夹；幽深紫瞳在觉醒时隐现血红竖瞳。改良哥特 × Y2K 黑蕾丝分层蛋糕裙配丝绒露指手套、暗银蝙蝠逆十字颈链，身后常显 137 片星轨蓝半透明蝴蝶残影。',
    props: [
      '刻有 S 齿轮 / L 拳套 / V 蝴蝶咒符文的无糖番茄汁保温杯',
      '两块钱一板的闪粉星星贴纸（实为高阶传送阵）',
      '纯黑无字硬皮《人类情感研究手册》',
      '胸前逆十字架内藏的「永夜之心」残片与咖啡豆',
    ],
    quotes: [
      '“永夜的鳞片，也能反射人类的星光呢~”',
      '“人类怕血族，是因为他们觉得黑夜里只有冷血与杀戮。那本教主就甜到让他们忘记恐惧。”',
      '“黑石庄园很大，城堡也很大，但那里太冷了。有烟火冒出来的地方，才叫家啊。”',
    ],
    combatSummary: '追踪星轨蝴蝶群舞全图收割，[E] 星星贴纸瞬移落雷引爆血月虹吸，为全队提供续航恢复。',
    uvSecret: 'UV 隐藏血族印记 [137th // DAYWALKER]：她保温杯里“特调无糖番茄汁”的配比每日都会随圣托马斯降雨量微调——实则在为两人压制裂隙辐射。',
    portrait: '/portraits/velvet.jpg',
    artworkMain: '/gallery/velvet_dark_queen.jpg',
    artworkMainLabel: 'BLACKROCK QUEEN · 3A 教堂女王剧照',
    artwork3View: '/gallery/velvet_3view.webp',
    artworkExtra: '/gallery/velvet_nocturne.jpg',
    artworkExtraLabel: '《NOCTURNE》NO.03 单曲视觉封绘',
  },
];

export const TRACKS = [
  {
    id: 'bandage-butterfly',
    code: 'SINGLE 01 // DEBUT',
    title: '《绷带与蝴蝶》',
    subtitle: 'Bandage & Butterfly (SVL 出道主打 · 实战同源 BGM)',
    durationTag: 'STAGE LIVE MIX',
    cover: '/gallery/velvet_nocturne.jpg',
    vocals: '薇洛蒂主唱 × 露娜拳击节奏 Rap × 斯凯勒故障电音间奏',
    uvNote: 'UV 频谱秘密：副歌结尾降调 13.7Hz 的小提琴泛音，来自赛勒斯·布莱克从黑石庄园远程切入的实时伴奏。',
    lyrics: [
      {
        section: '主歌 VERSE',
        lines: [
          { singer: 'LUNA', color: 'pink', text: '绷带缠紧手腕的痛 / 是齿轮转动的声音' },
          { singer: 'VELVET', color: 'blue', text: '蝴蝶翅膀沾着番茄汁 / 画出逆十字的光影' },
        ],
      },
      {
        section: '副歌 CHORUS',
        lines: [
          { singer: 'ALL · SVL', color: 'green', text: '秩序外的擂台没有裁判 / 拳头与星光互相审判' },
          { singer: 'VELVET', color: 'blue', text: '当绷带接住蝴蝶的眼泪 / 永夜输给了破晓的汗滴' },
        ],
      },
      {
        section: '桥段 BRIDGE',
        lines: [
          { singer: 'VELVET', color: 'blue', text: '你说咖啡杯盛不下梦想 / 我用番茄汁画出裂缝' },
          { singer: 'LUNA / ALL', color: 'pink', text: '那就让绷带成为桥梁 / 齿轮咬合整个星空' },
        ],
      },
    ],
  },
  {
    id: 'nocturne',
    code: 'SOLO VISUAL // NO.03',
    title: '《NOCTURNE · 夜行手记》',
    subtitle: 'Velvet Nightshade 暗夜序章单曲视觉企划',
    durationTag: 'GOTHIC ORCHESTRA',
    cover: '/gallery/velvet_nocturne.jpg',
    vocals: '薇洛蒂独唱 · 黑石圣所管风琴与大提琴采样',
    uvNote: 'UV 密封章 [夜]：玫瑰花窗内侧共绘制了 137 道逆十字，只有站在星轨共鸣区中心才能听到完整尾奏。',
    lyrics: [
      {
        section: '序曲 PROLOGUE',
        lines: [
          { singer: 'VELVET', color: 'blue', text: '黑石高塔没有钟摆，只有等待第 137 次破晓的人。' },
          { singer: 'CYRUS (VIOLIN)', color: 'green', text: '当玫瑰窗染上霓虹雨水，夜色终于学会替你遮风。' },
        ],
      },
    ],
  },
  {
    id: 'out-of-order',
    code: 'ANTHEM // 137SVL',
    title: '《秩序外宣言》',
    subtitle: 'Out of Order Manifesto — 叛逃结盟现场曲',
    durationTag: 'CYBER PUNK RIOT',
    cover: '/gallery/skyler_style_riot.jpg',
    vocals: '斯凯勒吉他故障扫弦 × 露娜齐吼 × 薇洛蒂高音共鸣',
    uvNote: 'UV 广播加密：每当这首歌在圣托马斯天台响起，星轨便利店的自动门铃就会短暂失灵 3 秒。',
    lyrics: [
      {
        section: '结盟呐喊',
        lines: [
          { singer: 'SKYLER', color: 'green', text: '把规则撕成高定废稿 / 用针脚重新标定秩序的坐标' },
          { singer: 'ALL · SVL', color: 'pink', text: '137SVL —— 在裂隙中心点亮全场应援灯！' },
        ],
      },
    ],
  },
];

export const TWIN_WORLDS = {
  reality: {
    badge: 'WORLD A // REALITY ANCHOR (G15)',
    title: '圣托马斯 · 奥克兰联合学区（表世界）',
    ratio: '时间流速 1:1 · 正午晴空 / 城市暴雨',
    desc: '高中生的喧嚣日常与地下潮牌、拳馆、便利店交织的现实舞台。SVL 表面在这里经营视觉系摇滚演出，暗地里用舞台应援棒收集纯粹的青春信念力。',
    spots: [
      {
        name: '老洋房（SL 三层别墅阁楼工坊）',
        detail: '房东奶奶玛蒂尔达的旧宅改造而成的秘密基地：下层摆着斯凯勒的缝纫机与电竞双屏，上层漂浮着薇洛蒂的星星灯与双向传送镜，中央挂着露娜的拳击沙袋与贴满应援贴纸的冰箱。',
      },
      {
        name: 'Moonshine 咖啡馆阁楼',
        detail: '露娜家族经营的老牌咖啡馆与她偷偷保留的旧训练基地，空气里混着现磨深烘豆香与运动绷带味。',
      },
      {
        name: '星轨便利店（密码 137SVL）',
        detail: '埃迪·陈值守的深夜据点兼“番茄汁占卜站”，收银台下藏着应急绷带与备用舞台电源。',
      },
    ],
  },
  evernight: {
    badge: 'WORLD B // EVERNIGHT TOWN (1/137)',
    title: '永夜镇 · 倒悬齿轮城（镜像里世界）',
    ratio: '时空 180° 倒置（暴雨 = 血月）· 流速 1/137',
    desc: '经由苏格兰高地废弃拳击馆的「齿轮裂隙」踏入的暗黑镜像世界。纯血贵族「夜影家族」在此以人类情感维系永夜之心，而初代摇滚反抗军仍在暗处奏响反击和弦。',
    spots: [
      {
        name: '倒悬齿轮城 & 永夜之心',
        detail: '137 座逆向旋转的哥特齿轮高塔倒挂苍穹，塔尖悬浮着血族始祖的凝固心脏「永夜之心」——游戏第二层决战地标。',
      },
      {
        name: '星轨河（情绪共鸣水域）',
        detail: '血族眼泪与人类梦境交汇的银蓝长河，河面光芒与潮汐会随薇洛蒂的情绪剧烈变色。',
      },
      {
        name: '黑石庄园 / 守密人同盟',
        detail: '布莱克家族世袭守护齿轮魔法之地，而玛蒂尔达奶奶昔日所属的初代乐队「永夜齿轮」残部正以旧物与摇滚频率干扰情感虹吸。',
      },
    ],
  },
};

export const SUPPORTING_CAST = [
  {
    code: 'C',
    name: '赛勒斯·布莱克',
    role: '黑石庄园第 19 代执事 · 第 136 代守护者 · 家政社社长',
    look: '苍白古典颜、灰发妹妹头、深灰紫眼、三件套哥特西装、齿轮墨镜、18 世纪小提琴',
    bond: '薇洛蒂青梅竹马兼绝对守护者，偷偷用「星尘石」替 SVL 乐队资金兜底，并为现场拉小提琴伴奏；与修斯是宿命情敌。',
  },
  {
    code: 'PRIEST',
    name: '修斯·兰开斯特',
    role: '圣托马斯学生会主席 · 番茄教唯一首席神父',
    look: '188–190cm 及腰银白长发 + 银蝙蝠发夹、琉璃灰浅瞳、白西装黑神职立领 + 红宝石番茄念珠',
    bond: '对外轻浮冷酷的虚无主义者，却将薇洛蒂奉为唯一神明，暗袋全天候备着恒温无糖番茄汁。',
  },
  {
    code: 'O',
    name: '奥斯本',
    role: '理工学院机械天才 · 校外拳击队主将',
    look: '188cm 金发断眉壮汉、沾机油重机皮夹克、拎大号金属工具箱',
    bond: '曾终结露娜六连胜的宿敌兼纯情大型犬——会送 99 根手绣迷你拳套绷带花束，并熬夜替露娜改制防震齿轮护腕。',
  },
  {
    code: 'BASS',
    name: '房东奶奶 · 玛蒂尔达',
    role: '65 岁老洋房房东 · 初代乐队「永夜齿轮」贝斯手',
    look: '高丸子银发 + 小臂褪色贝斯纹身 + 无名指生锈齿轮戒指（危机时散开银发穿铆钉皮衣）',
    bond: '初代叛逃残存者，地下室保存初代全套档案，口头克制却始终为少年们留好退路。',
  },
  {
    code: 'WIFI',
    name: '埃迪·陈',
    role: '19 岁复读生 · 星轨便利店收银员 · 故障美学传教士',
    look: '常驻荧光绿 GLITCH QUEEN 工服、内置紫外线灯的 3D 打印齿轮蝴蝶手机壳',
    bond: '斯凯勒头号颜粉 & 番茄教编外能源官——发明「绷带换番茄汁」经济体系并破译 137SVL 暗号。',
  },
  {
    code: 'Λ-07',
    name: '月见拉达姆',
    role: '14 岁前「谬斯计划」实验体 · 漏洞战术顾问',
    look: '半粉白半墨蓝长短撞色发、左瞳金色 Λ 符号、Λ-07=∞ 卫衣 + 机械兔「小熵」',
    bond: '在 SVL 找到情感锚点的“完美失败品”；她的编号 Λ-07 与 136+Λ=137 暗藏破解血族诅咒的终极伏笔。',
  },
];

export const INITIAL_BBS_POSTS = [
  {
    id: 'bbs-1',
    tag: '天台目击',
    author: 'Anonymous_314',
    time: '今天 22:17',
    title: '【求助】奥克兰旧校舍天台刚才是不是有人一边打拳一边飙电吉他？？',
    body: '暴雨这么大我还以为打雷了，结果抬头看见荧光绿和粉色的光波扫过去，天上好像还飘着蓝色蝴蝶？？？顺便问一句那个穿 SKY 背带裙的高冷学姐是谁，太帅了救命！',
    uvHint: 'UV 批注 [Eddie_Chen]：那是常规舞台全息彩排啦（才怪，记得离裂隙远点，来便利店买瓶番茄汁压压惊）。',
    replies: 18,
  },
  {
    id: 'bbs-2',
    tag: '八卦闲聊',
    author: 'Boxing_Rookie',
    time: '今天 21:04',
    title: '劲爆！校外那个奥斯本昨天拎着一束用拳击绷带扎的红花站咖啡馆门口',
    body: '据前线情报，Moonshine 家的粉毛大小姐连看都没看他一眼，反手收下了防震齿轮护腕就回老洋房练沙袋了……这就是传说中的宿敌兼纯爱吗？',
    uvHint: 'UV 批注 [LM-07]：……太重了，下次别加那么多螺丝，震手。',
    replies: 34,
  },
  {
    id: 'bbs-3',
    tag: '番茄神教',
    author: 'St_Thomas_Freshman',
    time: '昨天 23:49',
    title: '为什么学生会修斯会长今天突然在公告栏贴了一箱无糖番茄汁的优惠券？',
    body: '全校都知道那位大人平时看谁都像看垃圾，今天居然亲手给某个蓝发妹子擦伞还拎保温杯。我怀疑那个所谓“番茄教”真的有点东西，星轨便利店 WiFi 密码听说还是 137SVL ？',
    uvHint: 'UV 批注 [H.Lancaster]：教主的信物，岂容外人议论。密码输入到下方终端，看看你有没有资格站上圣所。',
    replies: 42,
  },
];

export const CLASSIFIED_137_FILES = [
  {
    stamp: 'ARCHIVE #136+Λ=137',
    title: '黑石忏悔室录音文字版 · 赛勒斯·布莱克',
    body: '“黑石庄园的齿轮每一百三十七年便要校准一次心跳。大小姐以为那三座老洋房的防雨结界只是她用两块钱闪粉贴纸糊起来的——无妨。只要她愿意继续站在霓虹灯下唱人类世界的歌，布莱克家的星尘石与这把十八世纪小提琴，都会一直替她调准伴奏。”',
  },
  {
    stamp: 'EXP. MUSE // Λ-07',
    title: '永夜之心公式破译备忘（月见拉达姆）',
    body: '“136 代古老守护者加上未知变量 Λ，才是真正的 137。如果现实世界与永夜镇的时间比真的是 137:1，那么你们在天台上弹完一首《绷带与蝴蝶》的 3 分钟里——足以重写整个永夜镇半小时的潮汐频率。”',
  },
  {
    stamp: 'SECRET STAGE LINK',
    title: '实战通道解锁：双关卡裂隙频率直连',
    body: '你已破译星轨便利店最高暗号 137SVL！现已激活双层舞台传送协议：可直接从第一层「暴雨霓虹天台」迎战夜影虹吸领主，或直接携永夜备战祝福突入第二层「倒悬齿轮城 · 黑石圣所」直面仲裁者。',
  },
];
