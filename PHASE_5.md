# Phase 5 · Windows 候选版

[试玩说明](PLAY.md) · [本机压缩包](build/PlushKaiju-Windows-x64.zip) · [自动化记录](tests/evidence/phase5/)

Godot 4.8 stable 6b1d9928d，Windows x86_64 Release，Vulkan Forward+，Jolt，RTX 4050 Laptop。解压后保留同目录的 EXE、PCK、README.txt、Godot-Licenses.txt。压缩包 39,825,688 字节，EXE 104,544,768 字节，PCK 2,376,388 字节。导出清单已排查 tests、tools、本机证书、override.cfg 和美术源目录。

- ZIP SHA-256 `E3267CC25017B29BF38EDAE1410F72DC051AC1CA53ACB293990F27E04CFEADA7`
- PCK SHA-256 `D753C6022201B1C426A9B1ED8C9E8A1027A51D78BCC5729EB388F7E940E65AFE`

## 本轮改动与测量

本轮通过 1,257 项无界面检查、20 项渲染检查，生成 4 张预览图。

抓钩滑行、飞荡及撞墙回弹共用水平边界检查。先截断运动目标，再处理 Jolt 去穿透引入的额外位移。新增四向贴边撞障碍反弹测试，保留滑行终点 ±132 米及玩家硬边界 ±140 米。未调整目标金额、建筑强度或治安伤害。

- PV-01 在 1920×1080 实际渲染纹理上关闭垂直同步，预热 3.5 秒。三星 3 水炮、3 锚车、2 导弹车，间隔 0.4 秒击倒两栋 35 层楼，释放 24 块动态刚体。覆盖坍塌到两座废墟生成，受到 245 点伤害。[首轮有效记录](tests/evidence/phase5/perf5b.txt) 平均 191.12 FPS，最低滚动一秒 146 帧，物理时间最大读数 4.144 ms。[最终 ZIP 单独复测](tests/evidence/phase5/release-Stress.txt) 平均 275.56 FPS，最低滚动一秒 240 帧，物理时间最大读数 2.807 ms。通过内置 Performance.TIME_PHYSICS_PROCESS 采样，读数按引擎刷新周期更新，未获取编辑器 Profiler 的逐帧跟踪。初测系统窗口被压到 1055 高，编辑器出现 15.297 ms 读数，该轮不计入 1080p 结果。Release 达标后保留现有刚体数量、粒子规模和阴影距离。
- PV-02 [连续从暂停菜单重开 12 次](tests/evidence/phase5/release-Burst.txt)，从鼠标按键到新局绘制完成 236–280 ms。每次 2,374 节点，生命、分数、钢缆、抓钩、音效恢复检查通过。Release 的静态内存接口读数为 0，另由 PowerShell 抽样 Windows 进程专用字节数。前 3 次分别为 2010423296、2020036608、2021412864，第 5–12 次在 2029989888–2037821440 之间波动。短测未见持续暴涨。
- PV-03/04 [输入回放](tests/evidence/phase5/round5b.txt) 首楼 0.424 秒，一至三星分别 38.636、81.285、118.052 秒，159.996 秒胜利，剩余 570 HP，损失 9,111 万。以游戏时钟为准，包含顿帧并扣除暂停。第二局二星后停止操作，101.991 秒被捕。胜利、被捕、暂停各点击重开一次，分别 254、394、276 ms。
- PV-10 [原包独立启动](tests/evidence/phase5/release-Launch.txt) 在新建临时目录解压后启动，240 帧后退出。完整两局使用另一个隔离目录的同哈希 EXE 和资源包，另挂自动输入驱动，未修改分数、生命和位置。两种启动方式的游戏标准错误均为空。早期生成验证驱动时编辑器有一次 Windows 根证书读取报错，复现工具已沿用本地验证的临时证书配置。发布包不含验证驱动。

## 复现

准备 Godot 4.8 标准版与 console 版，放入 .verify，安装匹配的官方导出模板。也可将 windows_release_x86_64.exe 放在 .verify/profile/Godot/export_templates/4.8.stable/。在工程根目录依次运行，避免同时写临时配置。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/verify.ps1 -Render
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/windows_release.ps1 Build
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/windows_release.ps1 Launch
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/windows_release.ps1 Stress
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/windows_release.ps1 Round
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/windows_release.ps1 Burst
```

## 仍待确认

保留候选版状态。目标档 2060/3060 复测、编辑器 Profiler 录制、真人双击原包完成胜负和重开、首玩盲测、中文输入法和切窗、烟尘中辨识、镜头手感、视听表现与震屏偏好需人工核验。未签署全部 L3，未发布正式 phase-5 标签。
