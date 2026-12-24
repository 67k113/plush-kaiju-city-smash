# 《巨萌拆城》小 Demo 技术补充方案 (MVP Vertical Slice Tech Spec)

> **版本**：v1.3（对齐 Phase 3 配速修订 + 合入「打哪碎哪 · 上截倾塌触地消散 · 写实破碎视觉」定稿版） · **日期**：2026-12-20  
> **配套主需求文档（只读对齐，保留 Phase 3 全部修订）**：[`PRD_巨萌拆城_小Demo开发需求文档.md`](./PRD_巨萌拆城_小Demo开发需求文档.md)  
> **定位**：补全小 Demo PRD 的引擎决策、**楼房“打哪碎哪 + 上截整段倒塌触地消散 + 写实破碎感视觉”全套技术方案**、工程目录、开发顺序、可行性/工作量红线与数值裁定；**本文档与小 Demo PRD（含 Phase 3 配速修订）构成 Demo 阶段唯一开发基准**。

---

## 1. 已锁定决策日志（Decisions）

| ID | 决策项 | 定稿结论 | 影响范围 |
|---|---|---|---|
| **TD-01** | Demo 唯一需求基准（含 Phase 3 配速） | 严格对齐 `PRD_巨萌拆城_小Demo开发需求文档.md` Phase 3 数值：通关目标 **`9,000 万 USD`**，升星阈值 **`1,800 万 / 4,500 万 / 7,200 万 USD`**（`20% / 50% / 80%`），共 **16 栋建筑**（6 写字楼 + 6 商业楼 + 4 绿色集市，建筑小计 `9,840 万`，全图静态总计 `1.164 亿`），单道具槽 `E` 键，仅商业楼掉棉花包 | `demo_config.gd`、通缉系统、HUD、测试断言 |
| **TD-02** | 地图尺度修正 | 可玩街区 **`280m × 280m`**（中心 `(0,0,0)`，边界 `±140m`），外围 **`50m` 宽治安车刷新与导弹停驻环道**（总地面碰撞体 `500m × 2m × 500m` `BoxShape3D`）；南侧两处横街各布置 5 件可破坏街件，全图街件总数保持 60 件 | 关卡布局、`SecurityDirector`、掉落物钳制 |
| **TD-03** | 引擎与美术工具链 | **Godot 4.8-stable（兼容 4.7+）+ `Forward+` 渲染器 + `Jolt 3D` 物理引擎 + `GDScript 2.0`**；配合本机 **Blender 4.5.18**（`D:\Blender\blender-4.5.18-windows-x64\blender.exe`）导出 `.glb` | 全局工程、渲染管线、资产导入 |
| **TD-04** | P1 美术写实度上限 | 锁定为 **「精简写实 PBR + 单层 Rim Fuzz 毛绒 + 不透明假室内视差冰裂纹大楼」**（不做多层 Fur Shell、真室内办公家具模型、Six-Way Lightmap 流体烟尘与实时布料抓捕网） | 角色、建筑、Shader、VFX 排期 |
| **TD-05** | 治安车计分封顶 | 摧毁治安车单台奖励 `80 万 USD`，**全局累计封顶 `1,500 万 USD`**；封顶后仍正常爆炸弹飞，强制玩家至少拆除 **`7,500 万 USD`** 的建筑、油罐车与街件 | `score_manager.gd`、防刷分测试 |
| **TD-06** | 目标性能基准 | `[ASSUMPTION]` 默认按主流独显（RTX 2060 / 3060 级别）验证 `1920×1080 @ 60 FPS`；默认关闭全动态 `SDFGI` 改为高画质可选开关 | 渲染配置、阴影、性能验收门禁 |
| **TD-07** | **楼房整体破碎感与物理机制升级** | 废除死板的“整楼瞬切 12–16 散块堆地 4s 转静态废墟山”，全面升级为：<br>1. **重型写字楼分层四象限“打哪碎哪”**（4 段加固层 × 2×2 四象限 = 16 个扇区块，完美对齐每段 `1,280 HP`）；<br>2. **断层失稳上截整段倾覆**（打穿第 `k` 层后，`0..k` 层留作原地可二次破坏残楼，`k+1..顶层` 存活块打包为 **1 个复合刚体 `UpperTowerRigidBody`** 保持已有破洞原貌歪倒）；<br>3. **触地 `1.1s` 浓烟掩护沉降溶解消失**（触地 `0.05s` 清空碰撞绝不挡路，喷射金色背光软烟尘浪 + GPU 地面弹跳碎石雨，配合 4×4 拜耳抖动溶解彻底 `queue_free()`，仅留地面灰痕 `Decal`）；<br>4. **内外四层解剖视觉与四尺度 GPU 粒子**（假室内视差 + 受击蛛网冰裂纹 + 暗色水泥楼板内芯 + 弯曲钢筋残茬 + 频闪玻璃雨 + 飘舞 A4 办公纸） | `sliced_building.tscn`、`upper_tower_body.gd`、`glass_facade.gdshader`、`building_vfx_spawner.gd`、抓钩动态残楼锚点 |

---

## 2. 数值裁定与破坏度账本（对齐 Phase 3 + TD-07）

### 2.1 核心配置参数表
| 参数项 | **Demo 最终锁定值** | 说明 |
|---|---|---|
| 通关目标金额 (`TARGET_USD`) | **`9,000 万 USD`（`90,000,000`）** | 达成同帧无敌通关（优先于同帧致死伤害） |
| 通缉星级与触发金额 | **`★1: 1,800 万` / `★2: 4,500 万` / `★3: 7,200 万`** | 对应 `20% / 50% / 80%` 破坏度，只升不降 |
| 同屏敌军上限 / 补员间隔 | **`0 / 3 / 6 / 8` 台**，`8.0s / 8.0s / 7.0s` | 仅水炮车（★1）、抓钩锚车（★2）、导弹车（★3） |
| 可玩街区与外环道 | **`280m × 280m` + `50m` 外环道** | 总地板 `BoxShape3D(500, 2, 500)`，掉落物钳制 `[-122, +122]` |
| 抓钩选点与飞荡上限 | **剔除遮挡、视锥内优先近楼、`anchor.y >= 15.0m`** | 残楼顶高动态随断层下移；超时 `max(1.0, 1.15 * dist / 58.0) s`，碰撞即退，重叠水平脱离（禁传楼顶） |
| 油罐车投掷与连锁 | **双手位置下落触地滚射，范围连锁引爆** | 抓取时清旧瞄准/松键信号；每辆仅结算一次；持车、安全放下与巨兽自身免伤 |

### 2.2 全图破坏度账本与分层扇区计分守恒表

| 物件类别 | 数量 | 单栋/单件总价 | 小计（USD） | TD-07 破碎机制与计分守恒规则 |
|---|:---:|---:|---:|---|
| **35 层玻璃幕墙写字楼**<br>（重型分层破坏核心） | `6` 栋 | `1,240 万` | `7,440 万` | **完美契合 Phase 3「4 段加固层 × 每段 `1,280 HP`」**：<br>• 纵向分为 **4 段加固层（`Tier 0..3`，每段高 `33.75m`）× 水平 `2×2` 四象限 = `16` 个扇区单元**；<br>• 单块耐久 **`320 HP`**（单段 4 块合计恰好 **`1,280 HP`**；同一攻击波对同一加固层设单波扣血保护）；<br>• **计分守恒**：外皮首创玻璃碎雨发 `15%`（`186 万`），16 个扇区块每块精确 **`658,750 USD`**（`16 × 658,750 = 1,054 万`，合计精确 `1,240 万 USD`）；打碎哪块当场发该块分值，第 `k` 层失稳断裂时**同帧一次性结清上方 `k+1..顶层` 所有存活块及未破表皮余款**！ |
| **12 层红砖商业楼**<br>（轻型建筑·掉棉花） | `6` 栋 | `320 万` | `1,920 万` | 受拳击/重击（或满足“楼心水平距离 + 至少 1 根承重柱空间距离均在半径内”的拍地/爆炸）直接整栋倾覆；若受局部擦伤则按断半结算。倒塌同样走 **触地 `1.1s` 浓烟沉降溶解消失**，一次性补齐满额 `320 万`，仅本类建筑按 **`40%`（`HP < 400` 时 `85%`）** 掉棉花包 |
| **5 层绿色集市**<br>（轻型建筑·零棉花） | `4` 栋 | `120 万` | `480 万` | 一击整栋倾覆并于触地 `1.1s` 浓烟溶解消失，发满 `120 万`，不掉棉花包 |
| **重型半挂油罐车** | `8` 辆 | `150 万` | `1,200 万` | 支持爆炸连锁引爆范围内其他油罐车（每辆锁死只结算 1 次） |
| **微缩轿车 / 路灯 / 消防栓** | `60` 件 | `5 万 – 15 万` | `~600 万` | 含南侧两处横街各 5 件，踩踏或气浪即碎 |
| **静态场景理论总值** | — | — | **`1.164 亿`** | **通关目标 `9,000 万 USD` 占静态总值的 `77.3%`** |
| **治安队车辆** | 动态刷 | `80 万 / 台` | **封顶 `1,500 万`** | 第 19 台仅发余款 `60 万`，强制玩家至少拆满 `7,500 万` 建筑/油罐车/街件 |

---

## 3. 不可实现 / 工作量过大功能降级与楼房破碎对比裁定

| 等级 | 原方案痛点 / 风险项 | 问题本质 | **本技术方案最终执行标准（TD-04 & TD-07）** |
|---|---|---|---|
| 🔴 **硬伤** | 用 `CSGCombiner3D` 实时布尔挖洞做“打哪碎哪” | 每拳实时重算网格拓扑与碰撞体必严重卡帧，UV、法线与室内横梁断面全乱 | 改用 **「4 段加固层 × 2×2 四象限」预制 16 扇区矩阵** + 整楼连续 UV：完好时无缝一体，击碎单块隐藏外皮并亮出内凹锯齿水泥与钢筋残茬 |
| 🔴 **硬伤** | 倒塌后 `12–16` 个散装刚体长期堆在街上或突兀变成巨型废墟山 | 散装刚体挤压拖垮 Jolt 帧率；静态废墟山在 `16` 栋楼高密度街区会堵死十字路口治安车与巨兽走位 | **上截整段打包为仅 `1` 个复合 `RigidBody3D` 倾覆**；触地 **`0.05s` 冻结清碰撞**（零挡路），借浓烟与碎石粒子掩护在 **`1.1s` 内下沉 + 4×4 拜耳抖动溶解彻底 `queue_free()`**，地面仅留平坦灰痕 `Decal` |
| 🔴 **硬伤** | 敲碎大楼像“敲实心塑料块”或“空壳纸箱” | 缺口内部无明暗结构反差、切割面平整如刀切豆腐、烟尘扁平死灰且插地有硬切线 | **四层洋葱解剖结构 + 四尺度 GPU 粒子**（详见 §4.4）：外亮反射幕墙 vs 幽暗井字水泥内芯 + 弯曲钢筋 `Alpha Scissor` 毛边 + 频闪玻璃雨 + GPU 弹跳碎石 + 飘舞 A4 白纸 + 金色背光软粒子烟尘 |
| 🔴 **硬伤** | `WorldBoundaryShape3D` 地面 + 全动态 `SDFGI` | 4.7+ Jolt 下无限平面反转且有限界；135m 大楼倾覆导致 `SDFGI` 滞后闪烁掉帧 | 地面统一 `BoxShape3D(500, 2, 500)`；光照采用 `DirectionalLight3D (PSSM)` + 静态烘焙 `ReflectionProbe` + `Sky`（默认关 `SDFGI`） |
| 🟠 **超大** | `SoftBody3D` 主角 / 多层 Fur Shell / 实时布料抓捕网 | 物理与半透明 Overdraw 极高，Jolt 下 `SoftBody3D` 误触 `Area3D` | `12k–20k` 面主角 + 恒定主胶囊体 + `$VisualPivot` 果冻缩放 + 单层 `plush_rim_fuzz.gdshader`；抓捕网用顶点偏移降落缩放网格 |

---

## 4. 楼房整体破碎感优化全套技术方案（核心专章）

### 4.1 建筑“四层洋葱式”内外解剖模型架构（Blender 4.5.18 → `.glb`）

人眼判定大楼破坏“真不真”，50% 取决于**外立面高反光与破口内部幽暗钢筋水泥结构的强烈解剖反差**。在 Blender 4.5.18（`1m = 1 Unit`, `-Z` 前 / `+Y` 上）中导出标准扇区母体（或由 `MeshFactory` 程序化构建同构节点）时，严格按由外向内拆分为 **4 层视觉结构**：

```text
[外层 1] IntactFacade (不透明假室内幕墙/砖墙) ── 完好时高菲涅尔反射+窗内灯带视差；邻块碎时浮现蛛网冰裂纹
   │
[内层 2] BrokenStump (锯齿混凝土断茬+弯曲钢筋) ── 默认隐藏；本块或邻块碎裂时在交界边缘显露，消除平直切口假感
   │
[核心 3] InteriorSkeleton (幽暗井字水泥楼板芯) ── 深冷灰(#3A3E42, Roughness 0.92)每隔2-3层一块横梁楼板，破洞后不看穿天空
   │
[物理 4] CellCollider (独立 BoxShape3D 碰撞盒) ── 绑定元数据 (tier, qx, qz)，打碎单块即 set_deferred("disabled", true)
```

- **双材质槽与钢筋毛边关键要求**：
  - 槽 0（外墙面）：写字楼绑定 `glass_facade.gdshader`（整楼连续高度 UV，确保 `4×4` 块拼合后完全无接缝），商业楼/集市绑定红砖/绿棚 PBR 材质。
  - 槽 1（内部断面与 `BrokenStump`）：粗糙深灰混凝土碎石法线材质，并在断面四周穿插 4–6 片低面片**生锈弯曲螺纹钢筋贴片**（使用 `ALPHA_SCISSOR_THRESHOLD = 0.5` 硬裁剪，留在 Opaque Pass 投射真实硬阴影！）。

---

### 4.2 “打哪碎哪 → 断层失稳 → 上截整段倾覆 → 触地 1.1s 消散”物理编排

```mermaid
flowchart TD
    Hit["拳击 / 肚皮拍 / 抓钩飞踢 / 油罐车爆炸\n命中写字楼扇区块 Cell(tier=k, qx, qz)"] --> WaveGuard["同波攻击防重扣校验\n扣减该扇区块 HP (单块 320 HP, 整层4块共 1280 HP)"]
    WaveGuard --> CheckCell{"该扇区块 HP <= 0?"}
    CheckCell -- "否 (受创未碎)" --> Crack["调高本块 Shader crack_amount = 0.75\n浮现钢化玻璃蛛网冰裂纹并扭曲反射"]
    CheckCell -- "是 (打哪碎哪!)" --> BreakCell["① 隐藏本块 IntactFacade + 禁用本块 CollisionShape3D\n② 显露本块残根及相邻存活块侧面的 BrokenStump 钢筋断茬，调高邻块 crack_amount = 0.6\n③ 在破口爆发局部四尺度粒子(玻璃雨+碎石+A4纸+烟团) + 发放单块赏金"]
    BreakCell --> CheckSupport{"检查第 k 层承重是否失稳断裂?\n条件A: 第 k 层 4 个象限块已碎 >= 3 块\n条件B: 第 k 层同侧相邻 2 块全碎 且 上方至少还有 >= 1 层存活块"}
    CheckSupport -- "仍稳固" --> Remain["大楼保留真实局部大破洞继续矗立"]
    CheckSupport -- "第 k 层断裂!" --> Detach["call_deferred 执行上下截分离:\n① 0..k 层保留为原地静态残楼 (动态下移 RoofAnchor 至 k*层高; 若 <15m 则注销锚点)\n② 同帧一次性结清 k+1..顶层全部存活扇区块赏金 (总账 100% 精确等于 1,240 万!)\n③ 新建 1 个 UpperTowerRigidBody，将 k+1..顶层所有存活块视觉网格 reparent 过去(保留已有破洞!)"]
    Detach --> Topple["三段式真重力倾覆:\n① 0.00-0.22s 压溃屈服微沉降 1.5m + 钢筋拉扯哀鸣音 + 0.10s 重顿帧\n② 自定义偏心质心朝第 k 层缺口方向偏移 2.5m + 施加倾覆角冲量轰然歪倒\n③ 半空扫中邻楼 L3 结构层则附加 400 dmg 触发多米诺连锁砸断!"]
    Topple --> TouchGround["body_entered 触碰 L1 柏油地面 (或生成满 3.5s 超时强制兜底)"]
    TouchGround --> Vanish["触地 1.10s 浓烟掩护粉碎消失 (零残留挡路):\n① t=0.05s: freeze=true 且清空碰撞层 + 0.08s 触地顿帧 + 1.0s 地鸣震屏\n② 沿落点长条包络喷出 20m 高金色背光水泥烟尘海啸 + 900片频闪玻璃雨 + GPU地面弹跳碎石\n③ t=0.15-1.10s: 浓烟峰值遮蔽下，楼体以 18m/s 向下塌缩 + 驱动 4x4 Bayer 抖动 dissolve_amount 0→1\n④ t=1.10s: queue_free() 彻底销毁，地面仅印上平坦灰痕碎玻 Decal 与安全坐标掉落物"]
```

#### 关键 Jolt 4.8 物理实现约束：
1. **单复合刚体极速性能**：无论第 `k` 层上方还剩 1 层还是 3 层，始终只实例化 **`1` 个 `UpperTowerRigidBody`**（挂载每层合并后的 `BoxShape3D`），显式开启 `contact_monitor = true`、`max_contacts_reported = 4`、`continuous_cd = true`。所在物理层 `L4 building_debris` 仅检测 `L1 world_ground` 与 `L3 building_structure`（**不与 `L2` 巨兽和 `L6` 治安车产生物理阻挡**，杜绝倒塌瞬间把巨兽顶飞到天上或卡进地底）。
2. **轻型建筑（商业楼 & 绿色集市）统一接入触地消散管线**：10 栋轻型楼被一拳或拍地/爆炸直接打塌时，整栋楼体直接转为一个 `UpperTowerRigidBody` 朝受击方向倾倒，触地后执行**完全相同的 `1.10 s` 浓烟爆碎 + 下沉拜耳抖动消散流程**，全城破坏视觉语言 100% 统一且街道永远畅通无阻！
3. **残楼继续可拆与动态抓钩适配**：写字楼被拦腰打断上半截并落地消失后，留在原地的下半截残楼（如 `Tier 0..1`，高 `67.5m`）依然是完整的静态可破坏建筑——既能被 `Q` 键抓钩吸附其断口顶端，也能被玩家回头一拳打断 `Tier 0` 把剩下的半截也放倒拿满全部分值！

---

### 4.3 三合一写实幕墙着色器（`assets/shaders/glass_facade.gdshader`）

集 **① 切线空间假室内办公灯带视差（Interior Mapping）**、**② 受击钢化玻璃蛛网冰裂纹法线扭曲（`crack_amount`）**、**③ 触地 4×4 拜耳像素抖动消散（`dissolve_amount`）** 于一体。**全程不走半透明 Alpha Blend，100% 留在 Opaque 渲染通道**（投射真实建筑阴影、保留 `SSAO` 与 `ReflectionProbe` 高亮天空反射，零排序错误）：

```glsl
shader_type spatial;
// 全程保持 Opaque Pass：利用 ALPHA_SCISSOR_THRESHOLD + 4x4 Bayer Dither 实现零排序开销的触地粉碎消散

uniform vec4 glass_tint : source_color = vec4(0.22, 0.32, 0.40, 1.0);
uniform vec4 interior_warm_light : source_color = vec4(1.0, 0.88, 0.70, 1.0);
uniform vec2 room_grid = vec2(8.0, 35.0);                   // 整楼连续高度 UV：宽8间 × 高35层
uniform float room_depth : hint_range(0.2, 2.0) = 0.75;
uniform float lit_room_ratio : hint_range(0.0, 1.0) = 0.55;
uniform float crack_amount : hint_range(0.0, 1.0) = 0.0;    // 邻块破碎或本块受创时设为 0.6~1.0
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0; // 触地后 0.95s 内由 Tween 从 0.0 推至 1.0
uniform sampler2D crack_normal_tex : hint_normal, repeat_enable;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float bayer4x4(vec2 screen_px) {
    ivec2 p = ivec2(mod(screen_px, 4.0));
    int idx = p.y * 4 + p.x;
    const float m[16] = float[16](
        0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
       12.0/16.0,  4.0/16.0, 14.0/16.0,  6.0/16.0,
        3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
       15.0/16.0,  7.0/16.0, 13.0/16.0,  5.0/16.0
    );
    return m[idx];
}

void fragment() {
    // 触地浓烟掩护下的屏幕空间拜耳抖动裁剪
    float dither = bayer4x4(FRAGCOORD.xy);
    ALPHA = step(dissolve_amount, dither + 0.001);
    ALPHA_SCISSOR_THRESHOLD = 0.5;

    // 1. 铝合金窗框与单扇玻璃划分
    vec2 scaled_uv = UV * room_grid;
    vec2 cell_id = floor(scaled_uv);
    vec2 cell_uv = fract(scaled_uv);
    float frame_mask = step(0.05, cell_uv.x) * step(cell_uv.x, 0.95)
                     * step(0.06, cell_uv.y) * step(cell_uv.y, 0.94);

    // 2. 切线空间视线投射假室内天花板灯管与隔间纵深
    vec3 t_view = normalize(vec3(
        dot(-VIEW, TANGENT),
        dot(-VIEW, BINORMAL),
        max(dot(VIEW, NORMAL), 0.05)
    ));
    vec2 parallax_uv = clamp(cell_uv + (t_view.xy / t_view.z) * room_depth * 0.25, 0.0, 1.0);
    float ceiling_strip = smoothstep(0.78, 0.92, parallax_uv.y) * step(fract(parallax_uv.x * 3.0), 0.65);
    float is_lit = step(1.0 - lit_room_ratio, hash21(cell_id));
    vec3 interior_col = mix(vec3(0.03, 0.04, 0.06), interior_warm_light.rgb * (0.35 + 0.65 * ceiling_strip), is_lit);

    // 3. 菲涅尔镀膜天空反射 + 受击钢化冰裂纹法线扰动
    float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
    vec3 crack_n = texture(crack_normal_tex, scaled_uv * 0.8).rgb;
    float crack_edge = length(crack_n.xy - vec2(0.5)) * 2.0 * crack_amount;

    vec3 glass_surface = mix(interior_col, glass_tint.rgb, clamp(0.35 + fresnel * 0.65, 0.0, 1.0));
    glass_surface = mix(glass_surface, vec3(0.92, 0.96, 1.0), clamp(crack_edge * 1.8, 0.0, 0.85));

    ALBEDO = mix(vec3(0.14, 0.16, 0.18), glass_surface, frame_mask);
    METALLIC = mix(0.85, 0.18, frame_mask);
    ROUGHNESS = mix(0.45, clamp(0.05 + crack_amount * 0.42, 0.05, 0.65), frame_mask);
    EMISSION = interior_col * is_lit * 0.45 * frame_mask * (1.0 - crack_amount * 0.5);
    if (crack_amount > 0.01 && frame_mask > 0.5) {
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), crack_n, crack_amount);
    }
}
```

---

### 4.4 “四尺度速度分离” GPU 破碎粒子与环境增真配置（`building_vfx_spawner.gd`）

真实大楼崩塌之所以震撼，是因为不同重量的碎片飞行阻尼完全不同。全部采用 **零 Jolt CPU 物理消耗的 `GPUParticles3D` 对象池** 实现：

| 物质尺度层 | 局部破口数量 / 上截触地数量 | Godot 4.8 粒子与材质精确参数 | 贡献的真实感细节 |
|---|:---:|---|---|
| **① 阳光频闪钢化玻璃碎雨** | `250` / `900` 片 | Draw Pass: 2 三角面薄片网格；材质 `Roughness = 0.04, Metallic = 0.25, cull_disabled`；`angular_velocity = 360~900°/s` | 薄片在空中高速翻滚切割斜阳，呈现真实摩天楼爆裂时**如碎钻般忽明忽暗的高光频闪雨** |
| **② GPU 地面弹跳水泥碎石** | `80` / `320` 块 | 场景地板挂载 1 个全局 **`GPUParticlesCollisionBox3D(500, 2, 500)`**；粒子开启 `collision_mode = COLLISION_RIGID`（`bounce = 0.35, friction = 0.70`） | 拳头大的碎石块砸在柏油路上**真实弹跳两下再滚停消散**，显卡直接解算，CPU 零负担！ |
| **③ 高阻尼飘舞 A4 办公白纸** | `40` / `80` 张 | 双面白色小矩形；低重力 `gravity = Vector3(0, -1.8, 0)` + 高空气阻尼 `damping = 6.0` + `turbulence_enabled = true` | 破墙气浪吹出的文件白纸在半空**慢速打旋飘落**，瞬间赋予写字楼“真实有人办公”的尺度灵魂 |
| **④ 金色背光立体软烟尘浪** | `24` / `65` 团 | `StandardMaterial3D` 必开三项：<br>• `proximity_fade_enabled = true (2.0m)`<br>• 绑定球面凹凸 `Normal Map`<br>• `backlight_enabled = true (#FFD699)` | 彻底消除烟雾插进马路的生硬刀口线；向阳面金白蓬松、背阴面深灰厚重，边缘透出电影级夕阳金边 |

- **环境光影与声效倍增器**：
  1. **全街区静态 `ReflectionProbe`**：置于十字路口中心 `(0, 35, 0)` 覆盖 `320m × 180m × 320m`（`Update Mode = Once`），让未破幕墙与满天玻璃片反射出真实的蓝天与街景轮廓。
  2. **爆炸瞬态火光染色**：油罐车爆炸点生成 `0.45 s` 快速衰减的无阴影暖橙 `OmniLight3D (Range = 65m)`，从内部把灰色大楼坍塌烟云与鸭嘴兽半边绒毛照得通红。
  3. **三频段分层破坏音效（受 `AudioManager` 并发限流保护）**：单块碎裂 = `高频玻璃清脆炸裂 + 中频水泥崩落`；断层失稳前 `0.22s` = **`中低频钢结构拉扯哀鸣（Metal Groan）`**；上截触地 = **`低频重锤地鸣闷响（Sub-bass Thud）+ 碎渣哗啦散落尾音`**。

---

## 5. 其他全局子系统与物理层矩阵契约

### 5.1 全局核心 `Autoload` 与 Jolt 7 层碰撞矩阵
- **`demo_config.gd`**：唯一常量源（`TARGET_USD = 90_000_000`、`WANTED_USD = [18_000_000, 45_000_000, 72_000_000]`、`SECURITY_SCORE_CAP_USD = 15_000_000`、`TOWER_TIERS = 4`、`TOWER_TIER_HP = 1280`、`TOWER_CELL_HP = 320`、`UPPER_TOWER_DESPAWN_SEC = 1.1`）。
- **`event_bus.gd`**：强类型信号解耦破坏计分、通缉升级、HUD 与胜负。
- **`hit_feedback.gd`**：全工程唯一 `Engine.time_scale` 拥有者（真实微秒截止时间戳防重叠顿帧锁死）+ 真实时间衰减相机 `trauma`。
- **`audio_manager.gd`**：3 总线 + 单类音效最大并发（`2–3` 路）与 `80–120ms` 冷却。
- **`ActionBuffer` 与防吞键**：`physical_keycode`（禁裸绑 `Shift`）+ `DisplayServer.ime_set_active(false)` + `0.15s` 游戏时间缓冲（优先级：`Q 绳索 > E 道具 > Space 跳跃 > 右键重击 > 左键普攻`）。

| 物理层 | 名称 | 承载对象 | 碰撞/检测掩码说明 |
|:---:|---|---|---|
| `L1` | `world_ground` | `BoxShape3D(500, 2, 500)` 大地板、外围空气墙 | 2, 3, 4, 5, 6 |
| `L2` | `kaiju_body` | 65m 巨兽恒定主胶囊体（挤压仅作用于 `$VisualPivot`） | 1, 3（重叠优先水平脱离，严禁传上楼顶） |
| `L3` | `building_structure` | 存活的建筑扇区块 `StaticBody3D` | 2, 4（被倒塌上截多米诺砸穿）, 5, 7 |
| `L4` | `building_debris` | 断层剥离的 `UpperTowerRigidBody`（单复合刚体） | 1（触地即启动 `1.1s` 消散）, 3（多米诺伤害；**不碰 2 与 6 防绊脚堵路**） |
| `L5` | `street_props` | 油罐车（连锁引爆单次结算）、微缩轿车/路灯/消防栓 | 1, 2(碾压Area), 3, 6, 7 |
| `L6` | `security_units` | 水炮车（★1）、电磁抓钩锚车（★2）、外环道导弹车（★3） | 1, 3, 6, 7 |
| `L7` | `hitboxes` | 拳/肚皮/铁球/爆炸 `Area3D` | 3, 5, 6（油罐车爆炸排除 `L2` 确保巨兽 0 自伤） |

### 5.2 精简版 Demo 工程目录（`D:\PlushKaiju_CitySmash_Game\`）

```text
D:\PlushKaiju_CitySmash_Game\
├── project.godot                      # Forward+, Jolt 3D, AgX, 1920x1080, 7层碰撞命名, physical_keycode
├── autoload/                          # demo_config.gd, event_bus.gd, hit_feedback.gd, audio_manager.gd
├── data/                              # glass_tower_4x4.tres, brick_shop.tres, green_market.tres, gadgets/*.tres
├── assets/
│   ├── models/                        # kaiju/, building_cells/ (含 BrokenStump 钢筋断茬), vehicles/, gadgets/
│   ├── shaders/                       # plush_rim_fuzz.gdshader, glass_facade.gdshader (假室内+冰裂纹+Bayer消散)
│   └── audio/
├── scenes/
│   ├── main/                          # game_root.tscn (<1.5s 重开), cbd_arena.tscn (280m+50m + GPUParticlesCollisionBox3D)
│   ├── kaiju/                         # plush_kaiju.tscn, kaiju_camera_rig.tscn
│   ├── buildings/
│   │   ├── sliced_building.tscn       # 4x4 扇区矩阵(写字楼) / 轻型楼整栋倾覆、失稳判定、动态残楼抓钩锚点
│   │   └── upper_tower_body.gd        # 单复合刚体：0.22s 压溃微颤 + 偏心倾覆 + 多米诺扫掠 + 触地 1.1s 浓烟抖动销毁
│   ├── props/                         # fuel_tanker.tscn (双手下落滚射+连锁引爆), street_prop.tscn
│   ├── security/                      # security_director.gd, road_waypoint_graph.gd, 水炮/锚车/导弹车/capture_net_prop.tscn
│   ├── gadgets/                       # grapple_rope.gd (遮挡剔除+优先近楼+残楼锚点), gadget_pickup.tscn, wrecking_ball.tscn
│   └── ui/                            # demo_hud.tscn, result_overlay.tscn
├── scripts/
│   ├── core/                          # action_buffer.gd, mesh_factory.gd, score_manager.gd
│   └── vfx/                           # building_vfx_spawner.gd (四尺度GPU粒子池), decal_ring_pool.gd
└── tests/
    ├── test_demo_rules.gd             # 无头规则断言（扇区守恒/断层倾覆/触地<=1.15s销毁/封顶/解控/同帧胜利）
    ├── compile_shaders.gd             # 无头强制编译全部 .gdshader 校验零 SHADER ERROR
    └── check_3d_scene.gd              # 无头检查 Camera3D / Light / AgX / BoxShape3D 地面 / 零 SCRIPT ERROR
```

---

## 6. 开发顺序与验收门禁

| 阶段 | 工时参考 | 核心交付内容 | 退出门禁（Exit Criteria） |
|---|:---:|---|---|
| **0. 环境与基准搭建** | `0.5 天` | 安装 Godot 4.8-stable；初始化 `D:\PlushKaiju_CitySmash_Game\`、7 层碰撞矩阵、`demo_config.gd`（对齐 `9,000 万` 目标与 16 栋楼账本）与 `event_bus.gd` | 无头启动空工程零报错 |
| **1. P0 打哪碎哪核心灰盒** | `2–3 天` | `MeshFactory` 灰盒扇区拼装、巨兽操控与油罐车连锁、`sliced_building`（写字楼 `4×4` 指哪打哪 + 轻型楼一击倾覆、断层剥离 `UpperTowerRigidBody`、触地 `1.1s` 沉降销毁）、`HitFeedback` | 打中任意层象限精准破洞；打断任一层后上截整段歪倒并在触地 `1.1s` 内无残留销毁；单栋写字楼任意拆法总分精确等于 `1,240 万 USD` |
| **2. P0 攻防与胜负闭环** | `2–3 天` | `SecurityDirector`（`1,800万/4,500万/7,200万` 升星）+ 三类治安车、`ScoreManager`（警车 `1,500 万` 封顶）、`Q` 键抓钩（剔除遮挡+优先近楼+追踪残楼顶高+`65m` 滑铲）、商业楼棉花包 `40%/85%` 保底、胜负与 `<1.5s` 重开 | 完整跑通 3 分钟循环；高楼拦腰折断后抓钩仍可吸附 `>=15m` 残楼顶口，重开不残留空中刚体 |
| **3. P0 无头测试与手感校准** | `1 天` | 跑通 `test_demo_rules.gd`、`compile_shaders.gd` 与 `check_3d_scene.gd`；校准倾倒角冲量、压溃停顿 `0.22s` 与顿帧震屏 | 全部无头脚本退出码 `0`（含 0 `SHADER ERROR`、触地 `<=1.15s` 刚体归零断言、同帧胜利优先断言） |
| **4. P1 写实破碎视觉与美术接入** | `4–7 天` | 接入 `E` 键拆迁铁球；Blender 4.5.18 导出鸭嘴兽简模、**带暗色井字内芯与弯曲钢筋断茬 `BrokenStump` 的扇区母体 `.glb`**、治安车与油罐车；上线 `glass_facade.gdshader`（假室内+冰裂纹+Bayer 消散）、`plush_rim_fuzz.gdshader`、四尺度 GPU 粒子（频闪玻璃雨+GPU 地面弹跳碎石+飘舞 A4 纸+金色背光软烟尘）、`Decal` 灰痕池与三频段限流音效 | 破口内外明暗与钢筋毛边极具真实建筑解剖感；上截触地浓烟吞没与抖动溶解过渡丝滑零闪跳 |
| **5. 压测调优与交付打包** | `1–2 天` | 目标独显 1080p 同屏连断 3 栋写字楼 + 四尺度 GPU 粒子 + 8 台车交火跑 Profiler 调优；导出 Windows 可执行包 | 实机 `1080p ≥ 60 FPS`，街道全程无废墟卡路，全部验收断言通过 |

---

## 7. 待补充确认项（不阻塞开发）
- `[ASSUMPTION]` 实机 `1080p @ 60 FPS` 验收硬件默认按主流独显（RTX 2060 / 3060 档）评估；若需兼容核显，可在设置菜单提供 GPU 粒子半载与 `Scaling 3D = 0.75` 档位。
- `[ASSUMPTION]` 阶段 4 角色动作优先走 Blender 简易骨架关键帧 + `$VisualPivot` 程序化果冻缩放。
