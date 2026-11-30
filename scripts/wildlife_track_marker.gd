extends Area3D
class_name WildlifeTrackMarker

@export var species_id: String = "unknown"
@export var age_seconds: float = 0.0
@export var lifetime: float = 240.0
@export var trail_direction: Vector3 = Vector3.ZERO
var _age_timer: float = 0.0

func _ready() -> void:
	add_to_group("wildlife_tracks")
	set_meta("species_id", species_id)
	set_meta("age_seconds", age_seconds)
	set_meta("trail_direction", trail_direction)
	_refresh_visual()
	set_process(true)

func _process(delta: float) -> void:
	_age_timer += delta
	age_seconds += delta
	set_meta("age_seconds", age_seconds)
	if age_seconds >= lifetime:
		queue_free()
	elif _age_timer >= 8.0:
		_age_timer = 0.0
		_refresh_visual()

func clue_quality(weather_factor: float = 1.0) -> float:
	return FieldExpeditionTracker.clue_quality(age_seconds, weather_factor)

func clue_text(weather_factor: float = 1.0) -> String:
	return FieldExpeditionTracker.clue_summary(species_id, clue_quality(weather_factor))

func _refresh_visual() -> void:
	var mesh_node := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh_node == null:
		return
	var q := clue_quality()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.12, 0.07, lerpf(0.25, 0.85, q))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_node.material_override = material

static func place(tree: SceneTree, position: Vector3, species: String, lifetime_seconds: float = 240.0, direction: Vector3 = Vector3.ZERO) -> Area3D:
	var root := tree.current_scene
	if root == null:
		return null
	var marker := Area3D.new()
	marker.set_script(load("res://scripts/wildlife_track_marker.gd"))
	marker.name = "Track_" + species
	marker.add_to_group("wildlife_tracks")
	marker.set_meta("species_id", species)
	marker.set_meta("trail_direction", direction)
	marker.collision_layer = 1
	marker.collision_mask = 0
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 0.2, 0.55)
	shape_node.shape = shape
	marker.add_child(shape_node)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "MeshInstance3D"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32, 0.025, 0.38)
	mesh_node.mesh = mesh
	marker.add_child(mesh_node)
	root.add_child(marker)
	marker.global_position = position + Vector3.UP * 0.04
	marker.species_id = species
	marker.lifetime = lifetime_seconds
	marker.trail_direction = direction
	return marker

static func serialize(marker: Node3D) -> Dictionary:
	if not is_instance_valid(marker):
		return {}
	var direction: Vector3 = marker.get_meta("trail_direction", Vector3.ZERO)
	return {"species": str(marker.get_meta("species_id", "unknown")), "position": [marker.global_position.x, marker.global_position.y, marker.global_position.z], "age": float(marker.get_meta("age_seconds", 0.0)), "direction": [direction.x, direction.y, direction.z]}
