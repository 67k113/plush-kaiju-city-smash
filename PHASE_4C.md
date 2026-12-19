# Phase 4C · 斜阳街区与直播 HUD

从 phase-4b-rc1 继续。Godot 4.8 标准版，Forward+，Vulkan，RTX 4050 Laptop。用 play.cmd 进入正常试玩，用 blind.cmd 隐藏引导进行盲测。

![开场](tests/evidence/phase4c/opening.png)

## 本轮变化

- 米白色玩偶沿用 Blender 的绒面法线，再叠加高频细节与单层暖金边光。受伤时烟熏强度按损失的生命比例增加，最高 0.85，回血后同步变浅。黑豆眼粗糙度 0.06。
- 玻璃按楼层和窗格生成假室内、随机亮窗及视差。红砖表面增加砖缝。暖色平行光采用四段 PSSM 与 380 米阴影距离，配程序天空和薄雾。ReflectionProbe 在加载时捕获一次远景天际线，不捕获活动角色和可拆楼，SDFGI 关闭。
- 左上显示棉花，低于 300 HP 时头像红框闪动。顶部直播条显示损失、百分比、升星刻度和治安车计分封顶提示。右上显示通缉星级和时间，左下显示双抓钩充能环和铁球槽。按 Esc 可查看键位和调节震屏。
- 近墙时检测肩部偏移、头部和双肩到镜头的视线。必要时淡化遮挡楼层，镜头进入建筑时临时隐藏遮挡网格，保留物理体。拍地改为绕身体中心倾斜，靠近幕墙时收回前倾距离。

![导弹预警与屋顶锁定](tests/evidence/phase4c/patrol.png)

![受击后](tests/evidence/phase4c/low_hp.png)

## 复验

在工程根目录执行以下命令。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1 -Render
```

[复测记录](tests/evidence/phase4c/verification.txt) 包含 491 项场景、165 项玩法、52 项铁球与音频、503 项模型、38 项光照与界面、20 项实机渲染检查，共 1,269 项通过。另生成 4 张模型预览，录制脚本通过 2 项独立检查。渲染首栋倒塌 0.294 秒，三次重开为 248、250、252 毫秒。

检查覆盖 SC-05 零模型回退、角色材质及回血、16 栋楼的玻璃、探针、PSSM、红蓝警灯、遮挡恢复、零震屏、计分上限、原有物理与战斗规则。渲染检查对开场、贴墙、导弹预警三张图的角色区域采样，辅助检查整屏被挡的问题。渲染脚本中的胜负与追捕使用预设场景，不能用作完整通关计时。

[本机 64 秒实时录制](.verify/phase-4c.mp4) 使用 tests/record_phase_4c.gd 让脚本通过输入映射移动和攻击，记录 Godot 窗口与 Master 声道。输出为 1280×720、24 fps，渲染不足时会复用上一帧。这是视觉核验素材，不能作为 60 fps 性能证明。视频留在本机 .verify 目录，抽帧、截图和测试记录随代码保存。

[贴墙取景](tests/evidence/phase4c/wall.png) · [零震屏暂停菜单](tests/evidence/phase4c/pause.png) · [录制抽帧](tests/evidence/phase4c/contact.jpg)

之前的真人试玩、盲测和手感确认仍待完成。下一阶段为 1080p 性能压测与 Windows 打包验收。
