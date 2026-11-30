extends Node3D
class_name GatherableResource

@export var resource_id: String = "wood"
@export_range(1, 99) var amount: int = 2
@export_range(0.5, 8.0, 0.1) var interaction_distance: float = 4.0
@export_range(0.0, 1800.0, 1.0) var respawn_seconds: float = 240.0

var depleted: bool = false
var respawn_timer: float = 0.0
var mesh_instance: MeshInstance3D
var collision_shape: CollisionShape3D

func _ready() -> void:
	_build_resource_visual()

func get_reward_amount(player: Node) -> int:
	var has_knife := player != null and player.has_method("has_item") and player.has_item("stone_knife")
	return amount + (1 if resource_id == "fiber" and has_knife else 0)

func interact(player: Node) -> bool:
	if depleted or player == null:
		return false
	if not player is Node3D:
		return false
	var player_body := player as Node3D
	if player_body.global_position.distance_to(global_position) > interaction_distance:
		return false
	var inventory := player.get_node_or_null("Inventory") as WildbloodInventory
	var reward_amount := get_reward_amount(player)
	if inventory == null or not inventory.add_item(resource_id, reward_amount):
		return false
	depleted = true
	_set_active(false)
	respawn_timer = respawn_seconds
	return true

func get_item_title() -> String:
	match resource_id:
		"wood":
			return "Wood"
		"stone":
			return "Stone"
		"fiber":
			return "Plant Fiber"
		"berries":
			return "Wild Berries"
		_:
			return resource_id.capitalize()

func get_prompt_text() -> String:
	return "Gather " + get_item_title()

func _process(delta: float) -> void:
	if not depleted or respawn_seconds <= 0.0:
		return
	respawn_timer -= delta
	if respawn_timer <= 0.0:
		depleted = false
		_set_active(true)

func _build_resource_visual() -> void:
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "ResourceVisual"
	mesh_instance.position.y = 0.46
	var material := StandardMaterial3D.new()
	material.roughness = 0.94
	match resource_id:
		"wood":
			var wood_mesh := CylinderMesh.new()
			wood_mesh.top_radius = 0.15
			wood_mesh.bottom_radius = 0.19
			wood_mesh.height = 0.92
			wood_mesh.radial_segments = 7
			mesh_instance.mesh = wood_mesh
			mesh_instance.rotation.z = PI / 2.0
			material.albedo_color = Color(0.36, 0.20, 0.09)
		"stone":
			var stone_mesh := SphereMesh.new()
			stone_mesh.radius = 0.34
			stone_mesh.height = 0.62
			stone_mesh.radial_segments = 8
			stone_mesh.rings = 4
			mesh_instance.mesh = stone_mesh
			mesh_instance.scale = Vector3(1.0, 0.78, 1.12)
			material.albedo_color = Color(0.38, 0.40, 0.37)
		"fiber":
			var fiber_mesh := CylinderMesh.new()
			fiber_mesh.top_radius = 0.035
			fiber_mesh.bottom_radius = 0.13
			fiber_mesh.height = 0.86
			fiber_mesh.radial_segments = 5
			mesh_instance.mesh = fiber_mesh
			mesh_instance.scale = Vector3(1.0, 1.0, 1.6)
			material.albedo_color = Color(0.47, 0.55, 0.25)
		"berries":
			var berry_mesh := SphereMesh.new()
			berry_mesh.radius = 0.25
			berry_mesh.height = 0.42
			berry_mesh.radial_segments = 8
			berry_mesh.rings = 4
			mesh_instance.mesh = berry_mesh
			material.albedo_color = Color(0.48, 0.12, 0.17)
		_:
			var fallback_mesh := SphereMesh.new()
			fallback_mesh.radius = 0.3
			fallback_mesh.height = 0.55
			mesh_instance.mesh = fallback_mesh
			material.albedo_color = Color(0.55, 0.48, 0.31)
	mesh_instance.material_override = material
	add_child(mesh_instance)

	var body := StaticBody3D.new()
	body.name = "InteractionBody"
	body.position.y = 0.42
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body)

	collision_shape = CollisionShape3D.new()
	collision_shape.name = "InteractionShape"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.58
	collision_shape.shape = sphere
	body.add_child(collision_shape)

func _set_active(active: bool) -> void:
	visible = active
	if collision_shape:
		collision_shape.set_deferred("disabled", not active)
