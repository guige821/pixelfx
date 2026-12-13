class_name BallTrail
extends Node3D

## Shared world-space trail for every ball type (vfx_ball_trail_std).
## One scene/script serves all balls: the caller feeds world position, world
## velocity and the ball-type color each sync, and this node maps speed to
## visibility/length/width. Samples and ribbon vertices live in world space
## and the root is top-level at identity, so a shaking board transform above
## (or beside) this node cannot drag the trail with it. Sample lifetime is
## clamped to the requirement range 0.12-0.22s and advanced only by the
## caller's logical anim_dt.

const MIN_SAMPLE_LIFETIME: float = 0.12
const MAX_SAMPLE_LIFETIME: float = 0.22
const DEFAULT_SAMPLE_LIFETIME: float = 0.18
const MAX_SAMPLES: int = 24

@export_range(0.0, 20.0, 0.1) var minimum_visible_speed: float = 1.0
@export_range(1.0, 40.0, 0.5) var maximum_speed: float = 12.0
@export_range(0.12, 0.22, 0.01) var sample_lifetime: float = DEFAULT_SAMPLE_LIFETIME

var _samples: Array[Dictionary] = []
var _mesh_instance: MeshInstance3D
var _trail_mesh: ArrayMesh
var _trail_material: StandardMaterial3D
var _trail_color: Color = Color.WHITE
var _speed: float = 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "TrailRibbon"
	_trail_mesh = ArrayMesh.new()
	_mesh_instance.mesh = _trail_mesh
	_trail_material = StandardMaterial3D.new()
	_trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_material.vertex_color_use_as_albedo = true
	_trail_material.albedo_color = Color.WHITE
	_trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh_instance.material_override = _trail_material
	add_child(_mesh_instance)
	visible = false


## Feed one ball sync. `world_position`/`world_velocity` must already be in
## world space (the caller converts board-local physics values); `anim_dt` is
## logical time, used only to age existing samples.
func update_trail(world_position: Vector3, world_velocity: Vector3, color: Color, anim_dt: float) -> void:
	if anim_dt < 0.0:
		push_error("BallTrail: anim_dt must not be negative.")
		return
	_speed = world_velocity.length()
	_trail_color = color
	_age_samples(anim_dt)
	if _samples.is_empty() or (_samples[-1]["position"] as Vector3).distance_to(world_position) > 0.0005:
		_samples.append({"position": world_position, "age": 0.0})
	while _samples.size() > MAX_SAMPLES:
		_samples.pop_front()
	_trim_to_speed_length()
	_update_mesh()


## Age samples without a new ball position (ball gone quiet / sync paused).
func advance_visual_time(anim_dt: float) -> void:
	if anim_dt <= 0.0:
		return
	_age_samples(anim_dt)
	_update_mesh()


## Clear all history and hide. Call when the ball ends, is recycled, or a new
## ball starts, so the next ball never inherits the previous trail.
func reset_trail() -> void:
	_samples.clear()
	_speed = 0.0
	_trail_color = Color.WHITE
	visible = false
	if _trail_mesh != null:
		_trail_mesh.clear_surfaces()


func is_trail_visible() -> bool:
	return visible


func get_trail_color() -> Color:
	return _trail_color


func get_sample_count() -> int:
	return _samples.size()


func get_sample_world_position(index: int) -> Vector3:
	if index < 0 or index >= _samples.size():
		push_error("BallTrail: sample index is out of range.")
		return Vector3.ZERO
	return _samples[index]["position"]


func _effective_lifetime() -> float:
	return clampf(sample_lifetime, MIN_SAMPLE_LIFETIME, MAX_SAMPLE_LIFETIME)


func _age_samples(anim_dt: float) -> void:
	var lifetime := _effective_lifetime()
	for sample in _samples:
		sample["age"] = float(sample.get("age", 0.0)) + anim_dt
	while not _samples.is_empty() and float(_samples[0].get("age", 0.0)) > lifetime:
		_samples.pop_front()


func _trim_to_speed_length() -> void:
	var speed_ratio := clampf(_speed / maxf(maximum_speed, 0.001), 0.0, 1.0)
	var max_length := lerpf(0.10, 0.20, speed_ratio)
	while _samples.size() > 2:
		var total_length := 0.0
		for index in range(1, _samples.size()):
			total_length += (_samples[index]["position"] as Vector3).distance_to(_samples[index - 1]["position"] as Vector3)
		if total_length <= max_length:
			break
		_samples.pop_front()


func _update_mesh() -> void:
	if _trail_mesh == null:
		return
	_trail_mesh.clear_surfaces()
	var sample_count := _samples.size()
	if sample_count < 2 or _speed < minimum_visible_speed:
		visible = false
		return

	var lifetime := _effective_lifetime()
	var speed_ratio := clampf(_speed / maxf(maximum_speed, 0.001), 0.0, 1.0)
	var width := lerpf(0.02, 0.04, speed_ratio)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for index in range(1, sample_count):
		var previous: Dictionary = _samples[index - 1]
		var current: Dictionary = _samples[index]
		var start: Vector3 = previous["position"]
		var finish: Vector3 = current["position"]
		var direction := finish - start
		if direction.length_squared() < 0.000001:
			continue
		direction = direction.normalized()
		var side := direction.cross(Vector3.FORWARD)
		if side.length_squared() < 0.000001:
			side = direction.cross(Vector3.UP)
		if side.length_squared() < 0.000001:
			side = Vector3.RIGHT
		side = side.normalized()
		var segment_width := side * width * 0.5
		var start_alpha := clampf(1.0 - float(previous.get("age", 0.0)) / lifetime, 0.0, 1.0)
		var end_alpha := clampf(1.0 - float(current.get("age", 0.0)) / lifetime, 0.0, 1.0)
		var base_index := vertices.size()
		vertices.append(start - segment_width)
		vertices.append(start + segment_width)
		vertices.append(finish + segment_width)
		vertices.append(finish - segment_width)
		colors.append(Color(_trail_color.r, _trail_color.g, _trail_color.b, start_alpha))
		colors.append(Color(_trail_color.r, _trail_color.g, _trail_color.b, start_alpha))
		colors.append(Color(_trail_color.r, _trail_color.g, _trail_color.b, end_alpha))
		colors.append(Color(_trail_color.r, _trail_color.g, _trail_color.b, end_alpha))
		uvs.append(Vector2(0.0, 0.0))
		uvs.append(Vector2(0.0, 1.0))
		uvs.append(Vector2(1.0, 1.0))
		uvs.append(Vector2(1.0, 0.0))
		indices.append_array(PackedInt32Array([base_index, base_index + 1, base_index + 2, base_index, base_index + 2, base_index + 3]))
	if vertices.is_empty():
		visible = false
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_trail_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	visible = true
