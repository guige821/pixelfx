class_name PegHitSpark
extends Node3D

## One shared, parameterized peg-hit burst: hard-edged spark streaks plus a thin
## expanding ring. All collision looks (normal/glancing, zone colors) are event
## parameters of play(); there is intentionally one scene for every look.
## Gameplay owns the values passed in; this node never reads or writes physics.

const SPARK_COUNT: int = 8
const NORMAL_SPARK_COUNT: int = 6
const MIN_LIFETIME: float = 0.18
const MAX_LIFETIME: float = 0.25
const DEFAULT_LIFETIME: float = 0.22

var _spark_meshes: Array[MeshInstance3D] = []
var _spark_directions: Array[Vector3] = []
var _spark_speeds: Array[float] = []
var _spark_material: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _age: float = 0.0
var _lifetime: float = DEFAULT_LIFETIME
var _color: Color = Color.WHITE
var _is_glancing: bool = false
var _is_active: bool = false
var _visible_spark_count: int = 0


func _ready() -> void:
	_build_geometry()
	reset_spark()


## Play one hit. `normal`/`tangent` are board-local unit directions supplied by
## the authoritative contact; `color` is the zone/collision color chosen by the
## caller. Ordinary hits fan along `normal`; glancing hits (GLANCING_55) travel
## along `tangent` as longer, thinner streaks. Lifetime is clamped to the
## requirement range 0.18-0.25s. Every call fully resets prior state so a pooled
## instance reused mid-flight leaves no residue of the previous event.
func play(position_local: Vector3, normal: Vector3, tangent: Vector3, color: Color, is_glancing: bool, lifetime: float = DEFAULT_LIFETIME) -> void:
	if _spark_meshes.is_empty() or _ring == null:
		push_error("PegHitSpark: geometry was not initialized before play().")
		return
	reset_spark()
	position = position_local
	_color = color
	_is_glancing = is_glancing
	_lifetime = clampf(lifetime, MIN_LIFETIME, MAX_LIFETIME)
	_is_active = true
	visible = true

	var base_direction := tangent if is_glancing else normal
	if base_direction.length_squared() < 0.000001:
		base_direction = Vector3(-normal.y, normal.x, normal.z)
	if base_direction.length_squared() < 0.000001:
		base_direction = Vector3.UP
	base_direction = base_direction.normalized()

	_visible_spark_count = SPARK_COUNT if is_glancing else NORMAL_SPARK_COUNT
	var fan_width := 0.50 if is_glancing else 0.85
	for index in range(_spark_meshes.size()):
		var fan := (float(index) / float(maxi(_spark_meshes.size() - 1, 1)) - 0.5) * fan_width
		_spark_directions[index] = base_direction.rotated(Vector3.FORWARD, fan).normalized()
		var streak := _spark_meshes[index]
		streak.visible = index < _visible_spark_count
		streak.position = Vector3.ZERO
		streak.rotation = Vector3(0.0, 0.0, atan2(_spark_directions[index].y, _spark_directions[index].x) - PI * 0.5)
		streak.scale = Vector3(1.0, 1.35 if is_glancing else 1.0, 1.0)
	_spark_material.albedo_color = Color(color.r, color.g, color.b, 1.0)
	_spark_material.emission = color
	_ring_material.albedo_color = Color(color.r, color.g, color.b, 0.9)
	_ring_material.emission = color
	_ring.scale = Vector3.ONE * 0.12
	_ring.visible = true
	_update_visuals()


## Hide and clear every piece of per-event state. Used on ready, before each
## replay, and when the pool retires an instance.
func reset_spark() -> void:
	_is_active = false
	_age = 0.0
	_is_glancing = false
	_visible_spark_count = 0
	visible = false
	for streak in _spark_meshes:
		streak.visible = false
		streak.position = Vector3.ZERO
		streak.scale = Vector3.ONE
	if _ring != null:
		_ring.visible = false
		_ring.scale = Vector3.ONE * 0.12


## Advance by logical (scaled) time only. The caller passes its anim_dt so the
## burst freezes/slows with bullet time instead of following wall-clock time.
func advance_visual_time(anim_dt: float) -> void:
	if not _is_active or anim_dt <= 0.0:
		return
	_age += anim_dt
	if _age >= _lifetime:
		reset_spark()
		return
	_update_visuals()


func get_is_active() -> bool:
	return _is_active


func get_is_glancing() -> bool:
	return _is_glancing


func get_color() -> Color:
	return _color


func get_age() -> float:
	return _age


func get_visible_spark_count() -> int:
	var count := 0
	for streak in _spark_meshes:
		if streak.visible:
			count += 1
	return count


func _build_geometry() -> void:
	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.0015, 0.014, 0.001)
	_spark_material = StandardMaterial3D.new()
	_spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_material.emission_enabled = true
	_spark_material.emission_energy_multiplier = 1.1
	for index in range(SPARK_COUNT):
		var streak := MeshInstance3D.new()
		streak.name = "Spark_%02d" % index
		streak.mesh = streak_mesh
		streak.material_override = _spark_material
		add_child(streak)
		_spark_meshes.append(streak)
		_spark_directions.append(Vector3.UP)
		_spark_speeds.append(0.065 + float(index % 4) * 0.018)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.017
	ring_mesh.outer_radius = 0.020
	ring_mesh.rings = 12
	ring_mesh.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.name = "ImpactRing"
	_ring.mesh = ring_mesh
	_ring.rotation.x = PI * 0.5
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.emission_enabled = true
	_ring_material.emission_energy_multiplier = 0.8
	_ring.material_override = _ring_material
	add_child(_ring)


func _update_visuals() -> void:
	var progress := clampf(_age / _lifetime, 0.0, 1.0)
	var remaining := 1.0 - progress
	_spark_material.albedo_color = Color(_color.r, _color.g, _color.b, remaining)
	_ring_material.albedo_color = Color(_color.r, _color.g, _color.b, remaining * 0.7)
	_ring.scale = Vector3.ONE * lerpf(0.12, 1.0, progress)
	for index in range(_spark_meshes.size()):
		var streak := _spark_meshes[index]
		if not streak.visible:
			continue
		var distance := _spark_speeds[index] * _age * (1.0 - 0.4 * progress)
		streak.position = _spark_directions[index] * distance
		streak.scale.y = (1.35 if _is_glancing else 1.0) * remaining
