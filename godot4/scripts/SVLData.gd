class_name SVLData
extends RefCounted

const ORDER := ["luna", "skyler", "velvet"]

const MEMBERS := {
	"luna": {
		"id": "luna",
		"key": "1",
		"name": "LUNA",
		"cn_name": "露娜·莫恩 Shine",
		"role": "拳击爆发 · 30% 护体",
		"color": Color("#ed70a7"),
		"glb": "res://assets/models/chars/luna.glb",
		"portrait": "res://assets/portraits/luna.jpg",
		"speed": 8.4,
		"attack_interval": 0.31,
		"base_damage": 38.0,
		"skill_name": "LM-07 裂地连打震荡",
		"skill_cd": 6.5,
		"quote": "“我的拳头，比任何咖啡杯都更滚烫！”",
	},
	"skyler": {
		"id": "skyler",
		"key": "2",
		"name": "SKYLER",
		"cn_name": "斯凯勒·格林",
		"role": "电吉他三叉音刃",
		"color": Color("#00e6a8"),
		"glb": "res://assets/models/chars/skyler.glb",
		"portrait": "res://assets/portraits/skyler.jpg",
		"speed": 7.9,
		"attack_interval": 0.37,
		"base_damage": 34.0,
		"skill_name": "SKY 相机快门定格",
		"skill_cd": 7.5,
		"quote": "“别把破洞当成伤口，那是布料呼吸的地方。”",
	},
	"velvet": {
		"id": "velvet",
		"key": "3",
		"name": "VELVET",
		"cn_name": "薇洛蒂·夜影",
		"role": "137 星轨追踪蝴蝶",
		"color": Color("#3b82f6"),
		"glb": "res://assets/models/chars/velvet.glb",
		"portrait": "res://assets/portraits/velvet.jpg",
		"speed": 7.6,
		"attack_interval": 0.41,
		"base_damage": 30.0,
		"skill_name": "星星贴纸瞬移落雷",
		"skill_cd": 7.0,
		"quote": "“永夜的鳞片，也能反射人类的星光呢~”",
	},
}

const STAGES := {
	1: {
		"id": 1,
		"title": "LAYER 01 // 暴雨霓虹天台 · 永夜信号塔",
		"boss_type": "boss",
		"boss_name": "夜影虹吸领主 · 永夜守卫",
		"ambient": Color("#14192b"),
		"fog": Color("#080b16"),
		"accent": Color("#00e6a8"),
	},
	2: {
		"id": 2,
		"title": "LAYER 02 // 巨型黑胶舞台 · 无限回声",
		"boss_type": "arbiter",
		"boss_name": "黑石钟楼仲裁者 · 永夜之心守护机",
		"ambient": Color("#131d36"),
		"fog": Color("#070d1e"),
		"accent": Color("#3b82f6"),
	},
	3: {
		"id": 3,
		"title": "WORLD // 圣托马斯 · 霓虹街区",
		"boss_type": "boss",
		"boss_name": "夜影虹吸领主 · 废弃 Livehouse 守卫",
		"ambient": Color("#1b2138"),
		"fog": Color("#0b0f1e"),
		"accent": Color("#ed70a7"),
	},
}

const UPGRADES := [
	{"id": "dmg", "tag": "攻击增幅", "title": "高能舞台过载", "desc": "全员攻击伤害提升 +24%"},
	{"id": "rate", "tag": "攻速增幅", "title": "朋克节拍倍速", "desc": "全员普通攻击频率提升 +18%"},
	{"id": "speed", "tag": "机动强化", "title": "故障瞬步鞋底", "desc": "移动速度 +14%，冲刺冷却缩短 20%"},
	{"id": "crit", "tag": "暴击爆发", "title": "荧光音刃共振", "desc": "全员暴击率 +14%，大招充能速度 +20%"},
	{"id": "tomato", "tag": "生存续航", "title": "特调无糖番茄汁", "desc": "最大生命 +35 并立即回复 45 HP"},
	{"id": "butterfly", "tag": "弹幕拓展", "title": "星轨磷粉增殖", "desc": "薇洛蒂额外 +2 只蝴蝶，斯凯勒音刃射程强化"},
]

# ------------------------------------------------------------------
# Open-world NPCs & quests (Stage 3). npc id == StageNPC.npc_id in the scene.
# quest.type: "kill" (any enemy x count) | "visit" (reach StagePOI with poi_id) | "boss" (defeat a boss)
# ------------------------------------------------------------------
const NPCS := {
	"mattilda": {
		"name": "玛蒂尔达奶奶",
		"title": "老洋房房东 · 初代贝斯手",
		"color": Color("#c9b8ff"),
		"intro": [
			"哎呀，是你们啊。外面的夜影又多起来了，这几天连路灯都被它们吸得发暗。",
			"奶奶年轻的时候也在『永夜齿轮』弹过贝斯，那时候的夜晚可比现在亮多了。",
			"先帮我把老洋房周围清一清吧，打倒 6 只夜影，回来奶奶给你们做番茄汤。",
		],
		"requires": "",
		"quest": {"id": "q1", "title": "清理老洋房", "desc": "击败 6 只夜影", "type": "kill", "count": 6, "reward_hp": 40, "reward_xp": 60},
		"waiting": ["还差一点呢，别逞强，累了就回来喝口汤。"],
		"done": ["做得好。看到你们站在这里，奶奶就想起当年的舞台了。去找便利店的埃迪吧，他有话要说。"],
		"after": ["路上小心，天黑以后夜影会更活跃。"],
	},
	"eddie": {
		"name": "埃迪·陈",
		"title": "星轨便利店 · 故障美学传教士",
		"color": Color("#a8ec45"),
		"intro": [
			"欢迎光临星轨便利店！暗号是……算了你们知道的，137SVL。",
			"我这里的番茄汁补给被昨晚一伙夜影抢光了，货可能被运去了 Moonshine 咖啡馆。",
			"你们去 Moonshine 咖啡馆看一眼好不好？回来我免费给你们换绷带。",
		],
		"requires": "q1",
		"quest": {"id": "q2", "title": "寻找番茄汁补给", "desc": "前往 Moonshine 咖啡馆", "type": "visit", "poi": "moonshine", "reward_hp": 60, "reward_xp": 80},
		"waiting": ["Moonshine 就在东南边的街角，看到咖啡色的招牌就是了！"],
		"done": ["哇，补给找回来了！果然靠谱。修斯会长在黑胶广场找你们，好像是什么大事。"],
		"after": ["下次来我给你们打折，用绷带结算也行。"],
	},
	"hughes": {
		"name": "修斯·兰开斯特",
		"title": "学生会主席 · 番茄教首席神父",
		"color": Color("#e6e9ff"),
		"intro": [
			"……来了。黑胶广场的夜影越聚越多，影响到了薇洛蒂的『星轨』。",
			"我不喜欢多管闲事，但这件事不一样。清理掉 10 只夜影，别让它们靠近广场。",
			"别误会，我只是不想让她的演出被打扰。",
		],
		"requires": "q2",
		"quest": {"id": "q3", "title": "肃清黑胶广场", "desc": "击败 10 只夜影", "type": "kill", "count": 10, "reward_hp": 80, "reward_xp": 120},
		"waiting": ["还没处理完。别让我失望。"],
		"done": ["……不错。月见拉达姆在找你们，她发现了夜影的源头，在北边那座废弃的 Livehouse。"],
		"after": ["这条街，暂时安全了。"],
	},
	"radam": {
		"name": "月见拉达姆",
		"title": "Λ-07 · 漏洞战术顾问",
		"color": Color("#ff9bd8"),
		"intro": [
			"检测到异常能量源，坐标：废弃 Livehouse，北侧街区。小熵说那里有一个非常大的『漏洞』。",
			"夜影领主就在里面，它在吸收整条街的『信念力』。",
			"击败它，这条街区的永夜就会退去。这是个完美的失败品，也能完成的任务。",
		],
		"requires": "q3",
		"quest": {"id": "q4", "title": "讨伐夜影虹吸领主", "desc": "击败废弃 Livehouse 的领主", "type": "boss", "reward_hp": 150, "reward_xp": 300},
		"waiting": ["领主在 Livehouse 北侧。准备好就出发，小熵会在后台盯着你们的数据。"],
		"done": ["漏洞已修复。136+Λ=137……我好像，有点开心。大世界第一章，完成了。"],
		"after": ["之后还会有新的漏洞。我会继续记录的。"],
	},
}
