extends SceneTree

## Headless acceptance for the two P0 effects.
## Run (from the Godot project root that contains scripts/ and scenes/):
##   godot --headless --path . --script res://scripts/tools/vfx_runtime_test.gd
## Covers: spark pool hard cap 16 + oldest-steal + full reset on reuse,
## normal (6 streaks) vs glancing (8 streaks) modes, logical-time finish;
## shared ball trail speed visibility, color-as-parameter, world-space
## decoupling from a moving parent, lifetime expiry/clamp, and reset.

const SPARK_POOL_PATH := "res://scripts/vfx/peg_hit_spark_pool.gd"
const SPARK_SCENE_PATH := "res://scenes/vfx/vfx_peg_hit_spark.tscn"
const BALL_TRAIL_PATH := "res://scripts/vfx/ball_trail.gd"
const BALL_TRAIL_SCENE_PATH := "res://scenes/vfx/vfx_ball_trail_std.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _test_spark_pool_contract()
	await _test_ball_trail_contract()
	if _failures.is_empty():
		print("VFX_RUNTIME_TEST_PASS")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_spark_pool_contract() -> void:
	var pool_script: Script = load(SPARK_POOL_PATH) as Script
	var spark_scene: PackedScene = load(SPARK_SCENE_PATH) as PackedScene
	_expect(pool_script != null, "spark pool script resource exists")
	_expect(spark_scene != null, "shared spark scene resource exists")
	if pool_script == null or spark_scene == null:
		return
	var pool := pool_script.new() as Node3D
	_expect(pool != null, "spark pool instantiates as Node3D")
	if pool == null:
		return
	pool.set("spark_scene", spark_scene)
	root.add_child(pool)
	await process_frame
	_expect(int(pool.call("get_pool_size")) == 16, "spark pool prewarms exactly 16 entries")
	var first: Node = null
	for index in range(16):
		var spark: Node = pool.call("play_hit", Vector3(index, 0.0, 0.0), Vector3.UP, Vector3.RIGHT, Color.WHITE, false)
		if index == 0:
			first = spark
	_expect(first != null and int(first.call("get_visible_spark_count")) == 6, "normal hit shows 6 spark streaks")
	_expect(int(pool.call("get_pool_size")) == 16, "spark pool stays within its hard cap")
	var replacement: Node = pool.call("play_hit", Vector3(20.0, 0.0, 0.0), Vector3.UP, Vector3.RIGHT, Color.RED, true)
	_expect(replacement == first, "full pool reuses the oldest active spark")
	_expect(replacement.call("get_color") == Color.RED, "reused spark receives new color")
	_expect(bool(replacement.call("get_is_glancing")), "reused spark receives new collision mode")
	_expect(int(replacement.call("get_visible_spark_count")) == 8, "glancing hit shows 8 spark streaks")
	_expect(replacement.get("position") == Vector3(20.0, 0.0, 0.0), "reused spark moves to the new hit position")
	_expect(float(replacement.call("get_age")) == 0.0, "reused spark restarts its age at zero")
	_expect(int(pool.call("get_active_count")) == 16, "steal keeps all 16 instances active, never more")
	pool.call("advance_visual_time", 0.3)
	_expect(int(pool.call("get_active_count")) == 0, "spark instances finish on logical visual time")
	pool.queue_free()
	await process_frame


func _test_ball_trail_contract() -> void:
	var trail_script: Script = load(BALL_TRAIL_PATH) as Script
	var trail_scene: PackedScene = load(BALL_TRAIL_SCENE_PATH) as PackedScene
	_expect(trail_script != null, "shared ball trail script resource exists")
	_expect(trail_scene != null, "shared ball trail scene resource exists")
	if trail_script == null:
		return
	var parent := Node3D.new()
	root.add_child(parent)
	var trail: Node3D = trail_scene.instantiate() as Node3D if trail_scene != null else trail_script.new() as Node3D
	_expect(trail != null, "ball trail instantiates as Node3D")
	if trail == null:
		parent.queue_free()
		return
	parent.add_child(trail)
	await process_frame
	trail.call("update_trail", Vector3.ZERO, Vector3.ZERO, Color.CYAN, 0.0)
	_expect(not bool(trail.call("is_trail_visible")), "ball trail hides below its speed threshold")
	trail.call("update_trail", Vector3(0.0, 0.2, 0.0), Vector3(0.0, 12.0, 0.0), Color.CYAN, 1.0 / 60.0)
	_expect(bool(trail.call("is_trail_visible")), "ball trail appears at high speed")
	_expect(trail.call("get_trail_color") == Color.CYAN, "shared trail updates color without an asset variant")
	var sample_count_before: int = int(trail.call("get_sample_count"))
	var first_sample_before: Vector3 = trail.call("get_sample_world_position", 0)
	parent.position = Vector3(5.0, 3.0, 0.0)
	_expect(trail.get_global_transform() == Transform3D.IDENTITY, "trail renderer remains in world space when parent moves")
	_expect(int(trail.call("get_sample_count")) == sample_count_before, "parent motion does not rewrite world history")
	_expect(trail.call("get_sample_world_position", 0) == first_sample_before, "world samples do not move with the parent")
	trail.set("sample_lifetime", 1.0)
	trail.call("advance_visual_time", 0.3)
	_expect(int(trail.call("get_sample_count")) == 0, "sample lifetime is clamped to 0.22s and expires on logical time")
	trail.call("reset_trail")
	_expect(not bool(trail.call("is_trail_visible")), "reset clears visibility and stale trail data")
	parent.queue_free()
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
