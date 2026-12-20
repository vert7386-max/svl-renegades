# SVL 3D 角色资产导入说明（Three.js + Vite 俯视角肉鸽）

## 目录结构
- `01_skyler/`: `skyler_01_front.png` / `skyler_02_right_side.png` / `skyler_03_back.png` → 导出模型放入 `01_skyler/glb/skyler.glb`
- `02_luna/`: `luna_01_front.png` / `luna_02_right_side.png` / `luna_03_back.png` → 导出模型放入 `02_luna/glb/luna.glb`
- `03_velvet/`: `velvet_01_front.png` / `velvet_02_right_side.png` / `velvet_03_back.png` → 导出模型放入 `03_velvet/glb/velvet.glb`
- `svl_trio_front_lineup.png`: 全团正面 A-Pose 比例核对图

## Three.js 网页 3D 推荐导出参数
- 格式：`.glb`（内嵌贴图 + 骨骼 + 动画）
- 面数：15,000 ~ 25,000 tris（Quad 四边面重拓扑优先）
- 贴图：1K 或 2K PBR（避免 4K 导致网页首屏加载过慢）
- 骨骼：Humanoid 标准人形骨骼（Tripo3D Auto-Rig / Mixamo / AccuRIG）
