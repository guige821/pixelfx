# P0 VFX 交接文档：供 BQG 项目直接接入

> 适用效果：`vfx_peg_hit_spark`（碰钉火花，专用对象池）、`vfx_ball_trail_std`（弹珠世界空间拖尾）。
> 交付来源：Pixelfx 仓库 `godot/` 目录（资产暂存工程）。目标：BQGGodot 仓库 `godot/` 工程（Godot 4.7.2、GL Compatibility）。
> 相关文档：`godot/docs/superpowers/specs/2026-12-14-p0-peg-spark-ball-trail-design.md`（设计与验收）、`godot/docs/superpowers/specs/2026-12-14-vfx-dynamic-parameter-direction.md`（参数方向）。
> 状态：资产已在独立 Godot 4.7.2 临时工程中通过 headless 测试；**BQGGodot 消费端接线尚未在真实工程验证**（消费端文件不在交付仓库内）。本文第 2 节的核对项必须逐项确认后再粘贴接线代码。

## 1. 交付物清单

把下列 5 个文件从交付仓库拷贝到 BQG 工程对应路径（路径保持一致，脚本内引用均为 `res://` 绝对路径，无需改路径）：

| # | 交付仓库源路径 | BQG 目标路径 | 类型 |
|---|---|---|---|
| 1 | `godot/scripts/vfx/peg_hit_spark.gd` | `godot/scripts/vfx/peg_hit_spark.gd` | 脚本（`class_name PegHitSpark`） |
| 2 | `godot/scripts/vfx/peg_hit_spark_pool.gd` | `godot/scripts/vfx/peg_hit_spark_pool.gd` | 脚本（`class_name PegHitSparkPool`） |
| 3 | `godot/scripts/vfx/ball_trail.gd` | `godot/scripts/vfx/ball_trail.gd` | 脚本（`class_name BallTrail`） |
| 4 | `godot/scenes/vfx/vfx_peg_hit_spark.tscn` | `godot/scenes/vfx/vfx_peg_hit_spark.tscn` | 场景（根 `PegHitSpark`） |
| 5 | `godot/scenes/vfx/vfx_ball_trail_std.tscn` | `godot/scenes/vfx/vfx_ball_trail_std.tscn` | 场景（根 `BallTrail`） |
| 6 | `godot/scripts/tools/vfx_runtime_test.gd` | `godot/scripts/tools/vfx_runtime_test.gd` | 测试（可选，§7 用） |

在交付仓库根目录执行（PowerShell，按 BQG 工程根目录实际位置改 `$bqg`）：

```powershell
$bqg = "<BQGGodot工程的 godot 目录>"
New-Item -ItemType Directory -Force -Path "$bqg/scripts/vfx", "$bqg/scenes/vfx", "$bqg/scripts/tools"
Copy-Item godot/scripts/vfx/*.gd        "$bqg/scripts/vfx/"
Copy-Item godot/scenes/vfx/*.tscn       "$bqg/scenes/vfx/"
Copy-Item godot/scripts/tools/vfx_runtime_test.gd "$bqg/scripts/tools/"
```

拷贝后用 Godot 4.7.2 打开 BQG 工程等待导入完成，确认 Output 无脚本解析错误。注意：三个新 `class_name`（`PegHitSpark`、`PegHitSparkPool`、`BallTrail`）若与 BQG 已有全局类同名会冲突，先在 BQG 全局搜索确认无同名类。

可选：把本文件拷贝到 BQG 的 `godot/docs/P0_VFX_BQG_HANDOVER.md` 留档。

## 2. 接入前核对清单（逐项确认，名称不一致时按实际代码适配）

以下名称来自此前对 BQG 代码的核查记录；接入时以 BQG 当前代码为准查证，查不到的不要臆造：

| 核对项 | 期望位置/名称 | 不存在时怎么办 |
|---|---|---|
| 盘面视觉控制器 | `godot/scripts/board/playfield_depth_poc.gd`，`class_name PlayfieldDepthPOC`；已有 `_slot_roots`、`_shaking_board_root`（`ShakingBoardRoot`）、`_screen`、`_board_bounds`、`_board_runtime` | 以实际控制器为准，火花池须挂到随摇板运动的根节点下，位置换算与之匹配 |
| 命中反馈入口 | `PlayfieldDepthPOC.play_slot_hit_feedback(slot_code, ...)`，由控制器在物理判定命中后调用 | 在实际命中调用点补传法线/切线/擦边（§4.3） |
| 权威碰撞结果 | `PachinkoPhysics.apply_peg_contact()` 返回法线、切线、速度等；控制器 `godot/scripts/board/pachinko_cabinet_controller.gd` | 只消费其返回值，不得修改其判定、命中数、PRNG、弹珠速度响应 |
| 擦边阈值 | 项目真源 `glancing_angle_deg = 55`（入射速度与法线夹角 ≥55° 为擦边） | 若已有分类结果直接用；没有才按定义计算，不另立阈值 |
| 区域颜色来源 | 如 `_board_runtime.get_slot(slot_code)` 的 `zone_tags`（含 `red`/`blue`/`cyan` 标签） | 改用 BQG 已有的区域/碰撞颜色来源；没有可靠来源时用默认冷白 `Color("#E2E8F0")`，不要猜测类别 |
| 弹珠类型颜色 | `godot/data/balls.json`，字段约定 `ball_type` / `color_hex`（见 §5.2 加载代码） | 若 BQG 的弹珠配置结构不同，改用现有配置加载链取主色，不要另建一份数据 |
| 拖尾父节点 | 独立的 `InertialBallLayer`，且不在 `ShakingBoardRoot` 之下 | 若当前层级不满足，先按 BQG 既有约束修正层级再挂拖尾 |
| 逻辑时间 | 控制器经 `TimeManager.tick()` 得到的 `anim_dt`，在 `_sync_ball_visuals()` 中可取 | 没有现成 `anim_dt` 时不要用墙钟 `delta` 或 `Timer` 代替，应由控制器侧接入逻辑时钟 |
| 盘面常量 | `PHYSICS_BOARD_WIDTH`、`PHYSICS_BOARD_HEIGHT`（§5.3 世界速度换算用） | 以 BQG 实际常量替换 |

## 3. 接入总览

只改两个消费端文件，资产文件本身不要改（调参方式见 §6）：

1. `playfield_depth_poc.gd`：创建火花池、推进 `anim_dt`、扩展命中反馈签名、加载弹珠颜色、扩展弹珠同步签名并挂拖尾、球结束时重置拖尾。
2. `pachinko_cabinet_controller.gd`：命中时把法线/切线/擦边传给盘面视觉层；弹珠同步时传入 `InertialBallLayer`、弹珠类型色、`anim_dt`。

数据流（单向，特效不读不改物理）：

```text
PachinkoPhysics 命中结果 ──► 控制器 ──► PlayfieldDepthPOC ──► PegHitSparkPool.play_hit(...)
弹珠位置/速度/类型色/anim_dt ──► 控制器 ──► PlayfieldDepthPOC ──► BallTrail.update_trail(...)
```

## 4. 火花接入（`playfield_depth_poc.gd`）

> 代码片段中的缩进按目标文件现有风格调整（该文件用 4 空格）。

### 4.1 预加载与成员变量

在文件顶部既有 `preload` 区加入：

```gdscript
const PEG_HIT_SPARK_SCENE := preload("res://scenes/vfx/vfx_peg_hit_spark.tscn")
const PEG_HIT_SPARK_POOL_SCRIPT := preload("res://scripts/vfx/peg_hit_spark_pool.gd")
const BALL_TRAIL_SCENE := preload("res://scenes/vfx/vfx_ball_trail_std.tscn")
```

成员变量区加入：

```gdscript
var _ball_trail: BallTrail
var _hit_spark_pool: PegHitSparkPool
var _ball_colors: Dictionary = {}
```

### 4.2 创建火花池（关键：`spark_scene` 必须在加入场景树之前赋值）

池在 `_ready()` 预热生成 16 个实例，`spark_scene` 为空会报错且池为空。所以在创建 `ShakingBoardRoot` 之后、加入子节点之前赋值，并把池挂到 `ShakingBoardRoot` 下（命中位置按该根节点的局部坐标传入，见 §4.4）：

```gdscript
_hit_spark_pool = PEG_HIT_SPARK_POOL_SCRIPT.new() as PegHitSparkPool
_hit_spark_pool.name = "PegHitSparkPool"
_hit_spark_pool.set("spark_scene", PEG_HIT_SPARK_SCENE)
_shaking_board_root.add_child(_hit_spark_pool)
```

若编辑器已完成新类导入，也可写强类型：`_hit_spark_pool.spark_scene = PEG_HIT_SPARK_SCENE`。两种等价，前者对导入时序不敏感。

### 4.3 推进视觉时间

在已有的 `advance_visual_time(anim_dt)`（若无此方法，在控制器每 tick 调到盘面的位置新增）开头加入对池的推进；原有的 peg 脉冲/计时代码保持不变：

```gdscript
func advance_visual_time(anim_dt: float) -> void:
    if anim_dt <= 0.0:
        return
    if _hit_spark_pool != null:
        _hit_spark_pool.advance_visual_time(anim_dt)
    # ……原有代码保持不变……
```

### 4.4 扩展命中反馈签名

把 `play_slot_hit_feedback` 的签名与函数体替换为：

```gdscript
func play_slot_hit_feedback(slot_code: String, contact_normal: Vector2 = Vector2.UP, contact_tangent: Vector2 = Vector2.ZERO, is_glancing: bool = false) -> void:
    if not _slot_roots.has(slot_code):
        return
    _hit_pulses[slot_code] = {"time": 0.18}
    var peg_root := _slot_roots.get(slot_code) as Node3D
    if peg_root != null and peg_root.has_method("play_hit_feedback"):
        peg_root.call("play_hit_feedback", contact_normal)
    if _hit_spark_pool == null or peg_root == null:
        return
    var tangent := contact_tangent
    if tangent.length_squared() < 0.000001:
        tangent = Vector2(-contact_normal.y, contact_normal.x)
    var local_position := _shaking_board_root.to_local(peg_root.global_position)
    var color := _hit_spark_color_for_slot(slot_code)
    _hit_spark_pool.play_hit(local_position, Vector3(contact_normal.x, contact_normal.y, 0.0), Vector3(tangent.x, tangent.y, 0.0), color, is_glancing)
```

并新增颜色映射（工具函数；`get_slot`/`zone_tags` 不存在时按 §2 第 5 行适配）：

```gdscript
func _hit_spark_color_for_slot(slot_code: String) -> Color:
    if _board_runtime == null:
        push_error("PlayfieldDepthPOC: board runtime is unavailable for hit spark color mapping.")
        return Color.WHITE
    var slot := _board_runtime.get_slot(slot_code)
    var tags: Array = slot.get("zone_tags", [])
    for tag_variant in tags:
        var tag := str(tag_variant).to_lower()
        if tag.contains("red"):
            return Color("#EF4444")
        if tag.contains("blue") or tag.contains("cyan"):
            return Color("#38BDF8")
    return Color("#E2E8F0")
```

坐标说明：`play_hit` 的位置是池父节点（`ShakingBoardRoot`）局部坐标，上面已用 `to_local` 换算。方向默认按盘面 XY 平面 `Vector3(x, y, 0)` 传入；若 BQG 的盘面根节点有旋转，须把世界方向同样换算到池局部空间，例如：

```gdscript
var local_basis := _shaking_board_root.global_transform.basis.inverse()
var local_normal := (local_basis * Vector3(contact_normal.x, contact_normal.y, 0.0)).normalized()
```

接入时对照盘面实际朝向确认，不要默认照抄 XY 写法。

### 4.5 控制器侧命中调用（`pachinko_cabinet_controller.gd`）

在 `apply_peg_contact()` 结果判定为命中、调用 `play_slot_hit_feedback` 的原位置，补传返回值中的法线/切线与擦边分类：

```gdscript
# contact 为 apply_peg_contact() 的既有返回值，字段名以 BQG 实际定义为准
var is_glancing := <项目既有擦边分类结果>  # 或按 glancing_angle_deg=55 由入射速度与法线夹角计算
playfield.play_slot_hit_feedback(slot_code, contact.normal, contact.tangent, is_glancing)
```

只在已判定命中时调用；不得因播特效改动物理结果。

## 5. 拖尾接入

### 5.1 弹珠类型颜色加载（`playfield_depth_poc.gd`）

在 `_initialize_depth_board()` 调 `_build_depth_board()` 之前调用 `_load_ball_colors()`，并加入下列函数；`balls.json` 每行需要 `ball_type` 与 `color_hex`，且必须有 `normal` 行。BQG 若已有弹珠配置加载链，直接复用，不要再维护一份：

```gdscript
func _load_ball_colors() -> void:
    var file := FileAccess.open("res://data/balls.json", FileAccess.READ)
    if file == null:
        push_error("PlayfieldDepthPOC: unable to open res://data/balls.json for VFX colors.")
        return
    var parser := JSON.new()
    var parse_error := parser.parse(file.get_as_text())
    if parse_error != OK or typeof(parser.data) != TYPE_ARRAY:
        push_error("PlayfieldDepthPOC: invalid balls.json: %s" % parser.get_error_message())
        return
    for row_variant in parser.data:
        if typeof(row_variant) != TYPE_DICTIONARY:
            continue
        var row: Dictionary = row_variant
        var ball_type := str(row.get("ball_type", "")).strip_edges()
        var color_hex := str(row.get("color_hex", "")).strip_edges()
        if ball_type.is_empty() or color_hex.is_empty():
            push_error("PlayfieldDepthPOC: each ball color row requires ball_type and color_hex.")
            continue
        _ball_colors[ball_type] = Color.from_string(color_hex, Color.MAGENTA)
    if not _ball_colors.has("normal"):
        push_error("PlayfieldDepthPOC: balls.json must define the normal ball color.")

func get_ball_color(ball_type: String) -> Color:
    if not _ball_colors.has(ball_type):
        push_error("PlayfieldDepthPOC: unknown ball_type '%s'; trail color was not resolved." % ball_type)
        return Color.MAGENTA
    return _ball_colors[ball_type]
```

### 5.2 扩展弹珠同步签名

把 `sync_ball_visual` 的签名改为追加三个可选参数（保持既有位置参数顺序）：

```gdscript
func sync_ball_visual(physics_position: Vector2, physics_velocity: Vector2, physics_radius: float, delta: float, trail_parent: Node3D = null, trail_color: Color = Color.WHITE, anim_dt: float = -1.0) -> void:
```

函数体内弹珠视觉更新代码保持不变，在其后（原函数末尾）加入拖尾同步。`_ball_root` 为既有弹珠视觉根节点，其 `global_position` 即世界位置，可直接作采样点：

```gdscript
    if trail_parent == null:
        push_error("PlayfieldDepthPOC: InertialBallLayer is required for ball trail rendering.")
        return
    if _ball_trail == null or not is_instance_valid(_ball_trail):
        _ball_trail = BALL_TRAIL_SCENE.instantiate() as BallTrail
        if _ball_trail == null:
            push_error("PlayfieldDepthPOC: ball trail scene root must be BallTrail.")
            return
        _ball_trail.name = "ActiveBallTrail"
        trail_parent.add_child(_ball_trail)
    elif _ball_trail.get_parent() != trail_parent:
        _ball_trail.reparent(trail_parent)
    var world_velocity_local := Vector3(physics_velocity.x * _board_bounds.size.x / PHYSICS_BOARD_WIDTH, physics_velocity.y * 1.5 / PHYSICS_BOARD_HEIGHT, 0.0)
    var world_velocity := _screen.global_transform.basis * world_velocity_local
    var visual_dt := delta if anim_dt < 0.0 else anim_dt
    _ball_trail.update_trail(_ball_root.global_position, world_velocity, trail_color, visual_dt)
```

要点：

- 拖尾只有一个复用实例（`_ball_trail`），后续帧重复调用不会新建节点。
- `trail_parent` 必须传 `InertialBallLayer`；传 `null` 时弹珠视觉照常更新，但拖尾不画且每次同步打印一条错误，接入时应保证控制器主路径始终传入。
- `PHYSICS_BOARD_WIDTH` / `PHYSICS_BOARD_HEIGHT` 与 `1.5` 的 Y 换算沿用弹珠视觉位置的既有换算口径；接入时对照 `sync_ball_visual` 原有位置计算确认一致。
- `BallTrail` 根节点自设 `top_level` 与世界恒等变换、顶点全部为世界坐标，所以不用再依赖 `local_coords = false` 的假设；但父节点仍须是 `InertialBallLayer`（层级契约）。

### 5.3 弹珠结束时重置

在已有的 `clear_ball_visual()` 末尾加入：

```gdscript
    if _ball_trail != null and is_instance_valid(_ball_trail):
        _ball_trail.reset_trail()
```

球被回收/重新发射之间不重置会出现上一发轨迹残留，务必接上。

### 5.4 控制器侧同步调用（`pachinko_cabinet_controller.gd`）

在 `_sync_ball_visuals()` 中把现有 `sync_ball_visual(...)` 调用补齐参数（变量名以 BQG 实际代码为准）：

```gdscript
sync_ball_visual(
    ball_position, ball_velocity, ball_radius, delta,
    inertial_ball_layer,                                     # InertialBallLayer 节点
    playfield.get_ball_color(current_ball_type),             # 当前弹珠类型主色
    anim_dt)                                                 # TimeManager.tick() 的逻辑时间增量
```

`anim_dt` 必须走逻辑时钟：倍速/子弹时间时拖尾与火花同步减速，暂停时停滞。不要传墙钟 `delta` 冒充（签名里 `anim_dt = -1` 的回退仅供旧调用点过渡，最终应全部传入）。

## 6. 参数与调校

### 6.1 火花（一般不改资产，参数由事件传入）

| 参数 | 传入方式 | 默认/范围 |
|---|---|---|
| 位置 | `play_hit(position_local, ...)`，池父节点局部坐标 | 钉子位置换算后传入 |
| 法线/切线 | 权威碰撞返回值（`Vector3`，盘面局部） | 普通命中算法线；擦边算法线时内部自动推切线 |
| 颜色 | 区域映射（§4.4） | 红 `#EF4444`、蓝/青 `#38BDF8`、默认 `#E2E8F0` |
| 擦边 | `is_glancing`，阈值取项目真源 55° | 切线方向、8 火星、火星拉长 |
| 寿命 | 池调用用默认 `0.22s`；单发直调 `PegHitSpark.play(..., lifetime)` 可传 | 内部夹取 `0.18–0.25s` |
| 数量 | 内部固定：普通 6、擦边 8（需求 4–8 内） | — |
| 尺寸 | 资产内硬编码米制：火星 `0.0015 × 0.014`，环半径约 `0.017–0.020` 后扩散至约 2cm | BQG 盘面尺度不同时改 `peg_hit_spark.gd::_build_geometry()`，不要按颜色复制场景 |

### 6.2 拖尾（导出参数，改实例属性即可）

| 导出参数 | 默认 | 说明 |
|---|---|---|
| `minimum_visible_speed` | `1.0` | 世界速度低于此值隐藏（m/s，须与世界速度量级一致） |
| `maximum_speed` | `12.0` | 映射满速：轨迹长度 `0.10 → 0.20`、宽度 `0.02 → 0.04` 在此区间插值 |
| `sample_lifetime` | `0.18` | 内部夹取 `0.12–0.22s`；样本超过即裁剪 |

**上线前必须实测速度量级**：在 `update_trail` 入口或控制器同步点打印高速下落时的 `world_velocity.length()`，若峰值只有个位数 m/s，就把 `maximum_speed` 设到接近峰值（例如峰值 6 → `maximum_speed = 6.0`），且 `minimum_visible_speed` 设为峰值约 5%–10%。量级不对会导致拖尾永远隐藏或永远满强度，这是本资产最常见的误调。

### 6.3 禁止事项

- 不得修改物理判定、命中数、PRNG、分数结算来“配合”特效。
- 不得用 `get_tree().create_timer()`、墙钟 `delta`、Shader `TIME` 驱动这两个效果；统一用逻辑 `anim_dt`。
- 不得按颜色/区域/弹珠类型复制场景、脚本或池；差异全部走参数。
- 不得把火花池扩容超过 16；满池语义是抢占最旧实例，不是丢弃新命中。
- 不得让拖尾挂在 `ShakingBoardRoot` 下冒充世界空间（即使画面看似不动，层级契约验收会失败）。

## 7. API 参考（资产对外接口）

### `PegHitSparkPool`（`peg_hit_spark_pool.gd`）

| 成员 | 说明 |
|---|---|
| `@export spark_scene: PackedScene` | 须在加入场景树前赋值（`vfx_peg_hit_spark.tscn`） |
| `play_hit(position_local: Vector3, normal: Vector3, tangent: Vector3, color: Color, is_glancing: bool) -> PegHitSpark` | 发射一次命中；空闲优先，没有则抢占最早开始的实例；返回所用实例 |
| `advance_visual_time(anim_dt: float)` | 每 tick 以逻辑时间推进全部活跃火花 |
| `get_pool_size() -> int` | 恒为 16（未初始化时为 0 并报错） |
| `get_active_count() -> int` | 当前活跃数，验收时应 ≤16 |

### `PegHitSpark`（单发表现，池托管，一般不直调）

| 成员 | 说明 |
|---|---|
| `play(position_local, normal, tangent, color, is_glancing, lifetime = 0.22)` | 完整重置后播放一次（参数见 §6.1），寿命夹取 `0.18–0.25s` |
| `advance_visual_time(anim_dt)` / `reset_spark()` | 逻辑时间推进 / 全量重置（位置、方向、颜色、材质、年龄、粒子显隐、环、可见性） |
| `get_is_active()` / `get_is_glancing()` / `get_color()` / `get_age()` / `get_visible_spark_count()` | 状态查询（调试与验收用） |

### `BallTrail`（`ball_trail.gd`）

| 成员 | 说明 |
|---|---|
| `update_trail(world_position: Vector3, world_velocity: Vector3, color: Color, anim_dt: float)` | 每帧弹珠同步时调用；`anim_dt < 0` 会报错拒绝 |
| `advance_visual_time(anim_dt: float)` | 无新位置时仅推进样本老化 |
| `reset_trail()` | 清空样本与网格、隐藏；球结束/回收时调用 |
| `is_trail_visible()` / `get_trail_color()` / `get_sample_count()` / `get_sample_world_position(i)` | 状态查询（验收用） |

## 8. 验证清单

### 8.1 Headless 资产测试（§1 第 6 项文件已拷贝时）

用 BQG 登记的 Godot 4.7.2 可执行文件运行（按 BQG 的 `AGENTS.md` 机器登记选可执行路径，不要猜路径）：

```powershell
& $GodotBin --headless --path .\godot --script res://scripts/tools/vfx_runtime_test.gd
```

期望：输出 `VFX_RUNTIME_TEST_PASS`、退出码 0。测试覆盖：池预热 16、连续命中抢占最旧实例且不超 16、复用后颜色/模式/位置/年龄/火星数全重置、逻辑时间推进结束；拖尾低速隐藏/高速可见、颜色参数更新、父节点移动不改变世界样本、`0.22s` 寿命夹取过期、`reset_trail` 清理。

### 8.2 游戏内验收

1. 普通命中：钉子处有火花沿法线喷射 + 一圈扩散环；红区偏红、蓝区偏青、默认冷白。
2. 擦边命中（≥55°）：火花改沿切线、细长。
3. 连续高速命中（含一次 17+ 连击）：画面不卡顿、不报错，旧火花被新命中顶掉且无残影（不出现上一发颜色/方向的残留火花）。
4. 弹珠快速下落：拖尾可辨、长度/宽度随速度增强；低速/静止时拖尾隐藏。
5. 换不同类型弹珠：拖尾颜色随类型变化，且全程只有一个 `ActiveBallTrail` 节点（远程检查场景树确认不随弹珠生成新增拖尾节点）。
6. 一发球结束后立即发射下一发：无上一发轨迹残留。
7. 摇板晃动时：拖尾留在世界中原处，不随盘面抖动；火花则随他们所在的盘面平面一起运动（这是预期差异）。
8. 子弹时间/倍速切换：火花寿命、拖尾寿命同步快慢；暂停逻辑时间（`anim_dt = 0`）时两者停滞。

## 9. 常见错误对照

| 现象 | 最可能原因 |
|---|---|
| 启动报错 `pool is not initialized` / `spark_scene must be assigned` | `spark_scene` 在 `add_child` 之后才赋值，或池 `_ready` 后才创建；按 §4.2 顺序改 |
| 类名冲突/脚本解析错误 | BQG 已有同名 `class_name`，或拷贝后编辑器未完成导入就运行；先全局搜索同名类，等待导入完成 |
| 火花位置错误（不在钉子上） | 传入了全局坐标而池按局部坐标理解，或反之；按 §4.4 用池父节点换算 |
| 火花方向错误 | 盘面根节点有旋转但方向未换算到局部空间；按 §4.4 的局部基准换算 |
| 拖尾永远不出现 | 世界速度量级与 `maximum_speed`/`minimum_visible_speed` 不匹配（§6.2，先打印实测速度）；或 `trail_parent` 传了 `null` |
| 拖尾颜色是洋红色 | `get_ball_color` 未找到类型：检查 `balls.json` 的 `ball_type` 与传入字符串一致且有 `normal` 行 |
| 拖尾跟随摇板抖动 | 拖尾实例的父节点在 `ShakingBoardRoot` 下且被当作局部坐标用；应挂 `InertialBallLayer`（脚本本身已是世界坐标，挂错层不会自动纠正验收口径） |
| 下一发弹珠带着旧轨迹 | 未在球结束时调用 `reset_trail()`（§5.3） |
| `BallTrail: anim_dt must not be negative` | 有调用点传入了默认 `-1` 或未初始化值；控制器主路径须传入 `anim_dt`，`sync_ball_visual` 内的 `visual_dt` 回退只兜底旧调用点 |
| 子弹时间下效果仍按真实时间走 | 某处用了 `delta`/`Timer`/`TIME` 而非逻辑 `anim_dt`；按 §5.4、§4.3 全链路改逻辑时间 |

## 10. 回滚

两个效果都是纯表现层叠加，回滚不需要数据迁移：

1. 撤销 `playfield_depth_poc.gd` 与 `pachinko_cabinet_controller.gd` 的 §4–§5 改动（恢复原签名与原调用点）。
2. 删除目标路径的 5 个资产文件（含可选测试文件）。
3. 在编辑器中确认无残留 `class_name` 引用后重新导入。

物理、PRNG、结算未被资产触碰，回滚后行为应与接入前一致；接入前后各跑一遍 BQG 既有物理/回归测试确认命中序列不变。

## 11. 已知未验证项（接入时闭环）

- 消费端接线代码（§4–§5）未在真实 BQG 工程编译运行过；§2 核对项与各片段中的变量/字段名必须以 BQG 当前代码为准。
- `glancing_angle_deg=55` 的分类口径（速度与法线的夹角定义、法线朝向符号）以 BQG 物理代码为准。
- 拖尾速度导出默认值（`1.0` / `12.0 m/s`）是占位量级，须按 §6.2 实测后调整。
- 火花尺寸为米制硬编码（§6.1），若 BQG 盘面在场景中的实际尺度与交付时假设不同，目测调整 `_build_geometry()` 中的尺寸。
- `zone_tags` 颜色映射为建议口径（红 `#EF4444`、蓝青 `#38BDF8`、默认 `#E2E8F0`）；若与需求清单的主题色不同，以清单与运行时主题映射为准统一。
