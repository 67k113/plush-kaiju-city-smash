# 巨萌拆城 · Phase 4B 模型包

本版使用 Blender 4.5.18 建模并导出，Godot 4.8 验证。图像参考来自美术目录的 reference/player_character_source.jpg 和 concepts/01 至 06。角色正侧面以 02 为主，罐车采用 03 的红色车头与银色罐体，装甲车辆和道具采用 06 的轮廓和配色。低模材质与比例按小 Demo 预算调整，街景远景继续使用灰盒。

![开局](tests/evidence/phase4b/opening.png)

## 模型清单

| 分类 | 文件和三角面数 |
|---|---|
| 角色 | plush_platypus_kaiju 16,456 |
| 建筑 | glass_tower_35f 8,964，brick_shop_12f 6,756，market_5f 5,652，ruin_mound 3,780 |
| 民用车辆 | fuel_tanker 3,772，taxi 1,844，sedan 1,520 |
| 治安车辆 | water_cannon_truck 2,628，harpoon_winch_truck 3,036，sam_missile_truck 3,408 |
| 道具 | grapple_claw 1,908，cotton_bale 2,718，wrecking_ball 3,336，capture_net 3,376 |

![角色正侧面](tests/evidence/phase4b/character.png)

角色使用 7 根骨骼和 11 段独立动画。Idle、Walk、Punch1–3、Belly、Grab、Throw、Swing、Cheer、Sit 由玩法状态驱动。绒面法线随 GLB 打包，Godot 导入时提取为独立纹理。烟熏加深只修改当前角色的材质实例。

![建筑与废墟](tests/evidence/phase4b/buildings.png)
![六种车辆](tests/evidence/phase4b/vehicles.png)
![四种道具](tests/evidence/phase4b/gadgets.png)

所有模型放在 assets/models 下。游戏沿用原来的物理体。三类楼均单独导出幕墙、四段楼层、12 个碎块、各承重柱及屋顶挂点。倒塌时复制碎块网格并适配原有刚体高度。集市采用商业楼面数预算。展示图中各模型分别缩放以便看清细节。

## 复建与验证

在游戏项目根目录执行以下命令，可将模型复建到独立的 .verify/models 目录。确认结果后再复制到 assets/models 并重新导入。运行游戏不需要 Blender。

```powershell
& 'D:\Blender\blender-4.5.18-windows-x64\blender.exe' -b --factory-startup --python-exit-code 1 --python tools/build_models.py -- .verify/models
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1 -Render
```

本轮通过 491 项场景、165 项玩法、52 项铁球与音效、503 项模型及 17 项渲染检查。另生成四张模型预览。渲染开局首栋倒塌用时 0.373 秒，三次重开为 240、235、232 毫秒。测试会检查动画骨骼姿势变化、模型材质、节点契约、碰撞参数和开局模型回退次数。音频回归按混音帧数采样，避免加载大场景时只采到静音。

本轮没有进行真人试玩、整局配速复测或目标显卡性能验收。Phase 4C 仍需完成绒毛边光、幕墙着色器、黄金斜阳环境和直播 HUD。
