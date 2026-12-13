class_name PegHitSparkPool
extends Node3D

## Dedicated fixed-capacity pool for the highest-frequency feedback (peg hits).
## This is deliberately not a generic VFX pool: it exists only for
## vfx_peg_hit_spark, prewarms a hard cap of 16 instances, and never grows.
## When full, play_hit() steals the earliest-started still-active instance and
## replays it with the new event parameters (full reset inside PegHitSpark).

const POOL_CAPACITY: int = 16

@export var spark_scene: PackedScene

var _sparks: Array[PegHitSpark] = []
var _started_order: Array[int] = []
var _next_order: int = 1


func _ready() -> void:
	if spark_scene == null:
		push_error("PegHitSparkPool: spark_scene must be assigned before the pool enters the tree.")
		return
	for index in range(POOL_CAPACITY):
		var spark := spark_scene.instantiate() as PegHitSpark
		if spark == null:
			push_error("PegHitSparkPool: spark_scene root must be a PegHitSpark (Node3D).")
			return
		spark.name = "PooledSpark_%02d" % index
		add_child(spark)
		_sparks.append(spark)
		_started_order.append(0)


## Fire one hit from authoritative contact data. Prefers a free instance;
## otherwise steals the oldest-started active one. Returns the spark used.
func play_hit(position_local: Vector3, normal: Vector3, tangent: Vector3, color: Color, is_glancing: bool) -> PegHitSpark:
	if _sparks.size() != POOL_CAPACITY:
		push_error("PegHitSparkPool: pool is not initialized to its hard capacity.")
		return null
	var selected_index := -1
	for index in range(_sparks.size()):
		if not _sparks[index].get_is_active():
			selected_index = index
			break
	if selected_index < 0:
		selected_index = 0
		for index in range(1, _sparks.size()):
			if _started_order[index] < _started_order[selected_index]:
				selected_index = index
	var spark := _sparks[selected_index]
	spark.play(position_local, normal, tangent, color, is_glancing)
	_started_order[selected_index] = _next_order
	_next_order += 1
	return spark


func advance_visual_time(anim_dt: float) -> void:
	if anim_dt <= 0.0:
		return
	for spark in _sparks:
		if spark.get_is_active():
			spark.advance_visual_time(anim_dt)


func get_pool_size() -> int:
	return _sparks.size()


func get_active_count() -> int:
	var count := 0
	for spark in _sparks:
		if spark.get_is_active():
			count += 1
	return count
