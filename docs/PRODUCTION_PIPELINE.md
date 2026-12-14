# PixelFX 特效生产流水线（BQG Target）v1.0

本文定义从 BQG 需求到 PixelFX 可交付资源的完整制作流程，补充 `docs/AUTHORING.md` 的绘制技术规范。共享字段和交付语义以 [VFX_CONTRACT.md](VFX_CONTRACT.md) 为准。

目标不是“写出能运行的特效代码”，而是生产一个**视觉成立、运动成立、可重复导出、元数据准确、可追溯并能被 BQG 接收**的资源包。

## 0. 流程总览与状态

```text
REQUESTED → BRIEFED → REUSE_CHECKED → DESIGN_LOCKED → DRAFTING
 → VISUAL_REVIEW ↔ REFINING → PIXELFX_CHECKED → EXPORTED
 → PACKAGE_READY → PIXELFX_READY → BQG_ACCEPTED
```

- `PIXELFX_READY` 仅代表 PixelFX 侧资源包可交付。
- `BQG_ACCEPTED` 只能由 BQG 在真实游戏场景验收后确认。
- 需求缺失退回 BRIEF；视觉不合格退回 REFINING；自动检查失败不得进入 EXPORTED；导出或打包不一致退回对应阶段。

## 1. 需求接收：先定义要解决的问题

输入必须来自 BQG 的具体需求 ID 和需求说明。至少确认：

| 项目 | 需要明确的内容 |
|---|---|
| 需求追踪 | BQG requirement ID、触发事件和触发条件 |
| 视觉目标 | 表现对象、视觉含义、主色、情绪/力度、禁止元素 |
| 画面位置 | 挂载目标、局部坐标空间、锚点语义 |
| 显示尺度 | 目标显示像素尺寸或参照物，不能只写“看起来大一点” |
| 时间 | one-shot / loop / sequence、期望时长、关键节奏 |
| 动态输入 | 哪些输入必须实时变化，哪些可以烘焙成 variant |
| 分层需求 | 是否需要独立控制颜色、显隐、位置、时序或生命周期 |
| 验收 | 一眼可读的成功标准、必须避免的问题 |

如果触发语义、目标、显示尺寸或动态控制需求不清楚，先提出缺口，不得自行编造玩法规则。可先做不依赖未知信息的视觉探索，但不能标记 BRIEFED。

### Brief 模板

```yaml
requirement_ids: []
effect_id: vfx_example
intent: "玩家/游戏事件发生时，画面需要让玩家读到什么"
trigger: "BQG 权威事件名称及触发条件"
target: "视觉挂载对象"
placement_space: local_2d | screen_ui | board_plane
anchor: "逻辑锚点名称或坐标语义"
display_size_px: [0, 0]
visual_direction: "轮廓、运动、主视觉、色彩和节奏"
forbidden: []
lifecycle: one_shot | loop | sequence
duration_seconds: 0
dynamic_inputs: []
bake_variants: []
independent_layers: []
acceptance:
  - "目标尺寸下轮廓清晰"
  - "运动阶段和触发语义一致"
  - "结束/循环状态正确"
```

## 2. 复用检索：先找已有答案

1. 用 `node tools/list.mjs <keywords>` 搜索 ID、名称、标签和描述。
2. 查阅 `docs/CATALOG.md`，筛选 2–5 个候选。
3. 用 `node tools/render.mjs <candidate-id> --zoom 3` 渲染；必要时加 `--all`、`--mp4`。
4. 打开 contact sheet 和动画，比较轮廓、节奏、颜色、画布、pivot 与需求差异。
5. 记录结论：`REUSE_AS_IS`、`REUSE_WITH_BAKE_OPTIONS`、`MODIFY_EXISTING` 或 `CREATE_NEW`。

不能只凭名字相似就认定复用成功；必须实际看过渲染。

## 3. 设计锁定：先决定技术路径再写代码

### 3.1 实现类型

- **Pure / time-derived**：每帧由时间直接决定，适合无缝循环、光环、光束、常驻能量。
- **Simulated**：通过 `create(o)` 和 `update(dt)` 维护粒子/碎片状态，适合爆炸、碰撞、火花、烟雾等 one-shot。
- **Actor / Act**：只有 BQG 明确要求角色动作时才使用，默认不带 PixelFX stock dummy。
- **Composition**：多个效果必须分别控制时才拆成多个资源；不可分割的视觉整体优先一个资源。

### 3.2 视觉设计锁定

明确主轮廓和焦点、主色阶/亮暗层级、运动路径与速度变化、时间阶段、画布尺寸、origin/pivot、地面线或局部参考线、duration/fps/loop。按 BQG 目标显示尺寸审查，不能只看放大图。

### 3.3 参数和分层

- 只声明真实需要的参数，不预设无意义的通用字段。
- palette、seed、粒子数量、形状和内部运动通常是 bake-time。
- 需要改变内部视觉结构时，评估离散 variant、独立 layer；连续控制确有必要时交由 BQG 原生运行时特效。
- 只有独立控制有实际价值时才拆层。

## 4. Draft：写出可观察的第一个版本

创建新效果：

```bash
node tools/new.mjs <category>/<name>
node tools/new.mjs <category>/<name> --loop
```

模板只是起点。按 `docs/AUTHORING.md` 实现 `meta` 和 `draw(p,t,o)` 或 `create(o)`。

- 使用现有 painter、Particles、Bits、Lights 等工具，避免重复造轮子。
- 随机过程必须 seeded；禁止 `Math.random()` 和时间依赖随机。
- 遵守 local coordinates、origin、direction 和画布边界。
- one-shot 在 `t = duration` 时不得残留绘制；loop 必须首尾连续。
- meta/options 必须与实际行为一致。
- BQG 目标特效默认不包含 PixelFX stock actor。

若视觉方向开放，先做 3–5 个真正不同的草稿（轮廓、运动路径或色彩节奏不同），渲染后选 1–2 个继续精修。只改 seed 或颜色不算不同方案。方向明确时直接做一个，不强制凑多方案。

## 5. Render：渲染足够的信息供人判断

```bash
node tools/render.mjs <effect-id> --zoom 3
node tools/render.mjs <effect-id> --all
node tools/render.mjs <effect-id> --mp4
node tools/render.mjs <effect-id> --gif
```

检查 `records/<effect-id>/` 下实际生成的文件。GIF/MP4 预览依赖本机 ffmpeg。命令成功只说明渲染执行完成，不代表视觉通过。

每轮至少检查：

1. **Contact sheet**：整体轮廓、阶段变化、首尾状态、突兀帧。
2. **连续运动**：加速度、缓入缓出、粒子寿命、节奏、方向和消散。
3. **目标尺寸**：在 BQG 预期显示尺寸下检查清晰度，不能让放大预览掩盖 1x 模糊。
4. **透明边缘**：裁切、孤立像素、透明度和 glow 脏边。
5. **锚点**：是否围绕约定 origin 展开，碰撞/落地效果是否漂移。
6. **背景适配**：深色/亮色背景下是否可读。基线 Sprite Sheet 已合成 color/light，不得假设仍有独立实时光照通道。

若需求包含角色动作，额外执行 `node tools/act.mjs <effect-id>` 并检查连续帧。

## 6. Inspect：明确质量门禁

| 维度 | 通过标准 | 退回原因 |
|---|---|---|
| 语义可读性 | 不看说明也能读出大致意图 | 视觉符号与触发含义不匹配 |
| 轮廓与焦点 | 主体清楚，焦点层级明确 | 一团噪点、亮部无重点 |
| 像素质量 | 目标尺寸下像素干净、边缘清晰 | 孤立噪点、糊边、过密 |
| 运动 | 起势、爆发、惯性和消散自然 | 匀速机械、漂浮、瞬移 |
| 节奏 | 时长与游戏事件重量相符 | 过拖、过快、关键帧缺失 |
| 构图 | 主体在画布内，pivot 正确 | 裁切、偏心、挂载漂移 |
| 结束状态 | one-shot 干净结束；loop 无明显接缝 | 残留像素、首尾跳变 |
| 可复用性 | 参数、变体和层数克制 | 无意义参数、过度拆层 |

### 精修轮次

至少进行 **3 轮有效视觉迭代**。每轮必须：
1. 指出当前最影响质量的 1–3 个具体问题。
2. 修改对应代码或 meta。
3. 重新渲染受影响效果。
4. 对照修改前后确认问题是否解决。
5. 若引入新问题，记录并继续处理。

每轮记录“问题 → 修改目标 → 修改内容 → 复查结果”。只重复渲染、只换 seed、只调色但未解决主要问题，不计为有效迭代。若首轮已经很好，三轮分别检查构图、运动、像素/结束状态，不为凑轮次做无意义改动。展示级特效可超过三轮。

## 7. Refine：按影响面从大到小修正

1. 语义与轮廓。
2. 时间结构和运动。
3. 构图、画布、origin 和目标尺寸。
4. 颜色层级、亮部和 glow。
5. 粒子密度、细节、收尾和边缘。
6. 性能和实现复杂度。

每次修改后重新执行对应 render/inspect。修改 duration、fps、origin、size、loop、actor 或 act 后，必须重新检查所有受影响内容。

## 8. Check：自动检查与人工审查分开

运行：

```bash
node tools/check.mjs <effect-id>
```

工具会检查 meta、画布越界、随机确定性、one-shot 结束状态、loop 接缝、act 数据和运行耗时等问题。

- **FAIL**：必须修复，禁止导出。
- **warn**：逐项复核并记录接受理由或修复结果。影响目标尺寸、循环/结束、画面边界或性能的警告必须修复。
- 检查工具对超过 4 ms/帧发出性能警告；这不是理想预算，也不能据此推断 Godot 运行时性能。
- 退出码为 0 不等于视觉合格，contact sheet、连续运动、目标尺寸和语义可读性仍需人工通过。

改过源码、meta 或参数后，重新运行 check 和相关视觉检查。

## 9. Final Export：导出审查通过的版本

```bash
node tools/render.mjs <effect-id> --sheet
```

核对 PNG/JSON：
- PNG 存在、可打开、透明背景正确、帧排列无误。
- JSON 可解析，frame rect 与 PNG 网格一致。
- `meta.pixelfx` 的 fps、loop、columns、frame size、pivot 与源 meta 一致。
- Pivot 使用真实 origin，不擅自改成图像中心。
- palette、seed、options 与最终审查版本一致。
- 导出后若改过源文件，必须重新导出。
- Glow 在标准 sheet 导出时已合成，不得声明不存在的独立 light texture。

## 10. Package：形成可追溯交付物

推荐结构：

```text
<effect_id>/
  <effect-name>.png
  <effect-name>.json
  manifest.json
  README.md
```

README/Manifest 至少记录：BQG requirement IDs、PixelFX 源码路径和 commit、effect ID/version、Contract version、导出文件、实际 fps/loop/frame size/columns/pivot、placement space/目标尺寸、bake options/variants、真实支持的 runtime 控制、已知限制。

不把 rejected drafts、contact sheet、GIF、MP4 或临时产物混入正式资源包，除非任务明确要求作为评审材料交付。

## 11. PIXELFX_READY 交付门禁

- [ ] BQG requirement ID 和 Brief 完整。
- [ ] 已检索并记录复用结论。
- [ ] 源码遵守 `docs/AUTHORING.md`。
- [ ] 至少三轮有效视觉审查，有问题和修正记录。
- [ ] Contact sheet、连续运动、目标尺寸均已人工检查。
- [ ] `node tools/check.mjs <effect-id>` 无 FAIL，警告已处理或说明。
- [ ] PNG、JSON 与源 meta 一致。
- [ ] Manifest 和 README 完整。
- [ ] Source revision、effect version、contract version 可追溯。
- [ ] 没有声明未实现的 runtime 参数、独立光照通道或 Godot 能力。

## 12. 生产记录模板

```markdown
## Production Record
- Requirement IDs:
- Effect ID / version:
- Source path / commit:
- Reuse decision:
- Design direction:
- Implementation: pure | simulated | composition
- Canvas / origin / duration / fps / loop:
- Bake variants / independent layers:
- Review round 1: issue → change → result
- Review round 2: issue → change → result
- Review round 3: issue → change → result
- Automated check: pass/fail + warnings
- Export files:
- Manifest validation:
- Known limitations:
- PixelFX status:
- BQG integration status:
```

## 13. 变更与返工

- BQG 需求变更导致触发语义、挂载、动态输入、尺寸或时长变化时，回到 Brief/Design 重新评估。
- 纯视觉微调可增加 PATCH；新增兼容 variant/layer 可增加 MINOR；改变帧布局、pivot 或参数语义等不兼容内容需增加 MAJOR。
- Contract 字段或语义变更必须同步更新两个仓库。
- BQG 集成反馈必须带 effect ID/version、真实场景、复现条件、预期与实际表现。PixelFX 负责视觉资源修正；BQG 负责运行时适配问题。


## 14. Agent 自动执行与人工介入

BQG Agent 执行边界见 [AGENT_AUTOMATION.md](AGENT_AUTOMATION.md)。默认自主完成本流水线，不逐阶段询问用户：
- Brief 已完整时直接复用检索和制作；从仓库、需求任务记录读取已知信息，不要求用户重复提供。
- 视觉方向明确时直接制作；只有方向开放且无法从既有规范推断时，才提交 3–5 个实质不同方案供人选择。
- 三轮有效精修由 Agent 自主完成并保留问题、改动、渲染和复查证据，不是三轮人工审批。
- Check、导出、PNG/JSON/manifest 一致性和交付包检查全部自动执行；失败先修复并重跑。
- 自动修复最多进行三次有效尝试；仍失败、环境不可用、需求语义冲突或需要改变 Contract 时，才请求人工决策。
- 人工视觉确认只发生在视觉方向未定或最终 BQG 真实场景验收，不要求每轮精修逐项签字。
- 不得把自动化的视觉指标当作真实游戏观感的替代；不得越权修改 BQG 玩法、物理或 Godot 场景。


## 15. 分支生产与特效交付合入

PixelFX 源码生产侧每个 effect ID 默认在独立生产分支完成完整闭环；这条分支规则只约束 PixelFX 仓库，不约束 BQG 的 Godot 集成：

- 从最新 `main` 创建任务分支：`vfx/<effect_id>`；一个分支只处理一个特效或一个明确绑定的特效组。
- Brief、复用检索、设计锁定、源码实现、渲染预览、至少三轮有效精修、自动检查、最终导出、manifest/README/production record 和交付自检，全部在该分支完成。允许在分支内反复提交和保留必要的制作过程记录。
- 分支内必须验证最终提交对应的源码、PNG、JSON、manifest 和生产记录一致；最终导出后若源码再变更，必须重新导出并复验。
- 只有达到 `PIXELFX_READY` 才创建面向 `main` 的交付 PR。PR 只包含该特效的正式源码、正式导出包，以及维持目录/目录索引正确所必需的最小元数据变更。
- 临时草稿、拒绝方案、测试输出、个人预览、无关重构、生产工具/CI 改动和通用规范变更不得混入特效交付 PR；这些内容需要时另开基础设施或文档 PR。
- 合入前核对 PR 文件清单，确保变更范围与该 effect ID 一致。合入后更新交付状态并关闭/归档任务分支；不得将未验收分支内容直接推入 `main`。

分支内完整流程通过不等于自动获准合入：`PIXELFX_READY` 是交付候选状态，Maintainer 仍需审核交付 PR。此规则只约束 PixelFX 仓库；BQG 的 Godot 特效集成按 `BQGGodot/godot/docs/PIXELFX_INTEGRATION_WORKFLOW.md` 在 BQG `main` 直接开发并分阶段提交，真实场景验收通过后标记 `ACCEPTED`。不得为单特效创建 BQG 集成分支或 PR；不得绕过 BQG 仓库分支保护和必需 CI。
