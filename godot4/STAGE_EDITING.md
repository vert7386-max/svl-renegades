# 自己设计关卡与大世界（Godot 编辑器）

场景文件都在 `scenes/stages/`：
- `Stage3World.tscn`：**圣托马斯 · 霓虹街区（160m × 160m 城市大世界）**
- `Stage1.tscn`：暴雨霓虹天台（竞技场）
- `Stage2.tscn`：巨型黑胶舞台（竞技场）

双击 `open_editor.bat` 打开工程，在左下“文件系统”里双击打开对应场景。

## 开始之前：先复制一份！
`tools/bake_world.gd` 与 `tools/bake_stages.gd` 重跑会覆盖默认模板。想改自己的版本，先右键 `Stage3World.tscn` → 复制，重命名（例如 `MyWorld.tscn`）后再编辑。

## 场景结构（游戏按节点类型与名称自动识别）
| 节点 / 类型 | 作用 |
|---|---|
| 根节点（`StageLayout`） | 在检查器里设置 `open_world`、`enable_day_night`、起始时间、天气、雾效、光影 |
| `Bounds` | **外围可走边界**。里面的 `Marker3D` 按顺序连成多边形（编辑器中显示为黄线） |
| `PlayerStart` | 玩家出生点 |
| `StageObstacle` | **建筑/围墙实心碰撞框**。挂在任意建筑根节点上，在检查器设 `footprint`（宽×深），角色与敌人会自动沿墙滑行不穿模（编辑器里显示蓝框） |
| `StageNPC` | **剧情 NPC**。设 `npc_id`（对应 `SVLData.NPCS`）、名称、角色标签、主题色与交互半径，走近按 `F` 对话接任务 |
| `StagePOI` | **街区地标 / 任务探索点**。进入范围弹出地标提示并触发探索类任务 |
| `StageEncounterZone` | **区域遇敌刷怪点**。设小怪数量（`stalkers`/`casters`/`sentinels`/`boss_kind`）、触发半径与刷新时间；靠近自动开打，打完区域变安全 |
| `Sanctuary`（`StageSanctuary`） | 共鸣增益圈（站在里面大招充能与技能冷却加速） |
| `StageProp` | 导入带 SVL 卡通+霓虹描边效果的 `.glb` 3D 模型 |

## 常用操作与试玩
- 运行 `play_stage.bat res://scenes/stages/MyWorld.tscn` 直接试玩你的大世界或竞技场。
- 游戏中按 **`V`** 切换 **第一人称 / 第三人称**，按 **`F`** 与 NPC 对话，按 **`T`** 切昼夜，按 **`G`** 切天气。
- 想把正式入口换成你的场景：修改 `scripts/ArenaController.gd` 顶部的 `STAGE_SCENES`。
