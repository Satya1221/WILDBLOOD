extends Node3D
class_name WildbloodCampfire

@export_range(1.0, 8.0, 0.1) var rest_radius: float = 4.0
@export_range(1.0, 30.0, 1.0) var rest_cooldown: float = 8.0

var rest_timer: float = 0.0
var flame: MeshInstance3D
var fire_light: OmniLight3D
var flicker_time: float = 0.0

func _ready() -> void:
	add_to_group("wildblood_campfires")
	_build_visuals()

func _process(delta: float) -> void:
	if rest_timer > 0.0:
		rest_timer = maxf(0.0, rest_timer - delta)
	flicker_time += delta
	if fire_light:
		fire_light.light_energy = 1.2 + sin(flicker_time * 8.0) * 0.16 + sin(flicker_time * 13.0) * 0.08
	if flame:
		flame.scale = Vector3(0.32, 0.55 + sin(flicker_time * 6.0) * 0.04, 0.32)

func rest_player(player: Node) -> bool:
	if player == null or not player is Node3D or rest_timer > 0.0:
		return false
	var player_body := player as Node3D
	if player_body.global_position.distance_to(global_position) > rest_radius:
		return false
	var survival := player.get_node_or_null("../PlayerSurvival") as PlayerSurvival
	if survival == null:
		return false
	survival.rest(2.5)
	survival.heal(5.0)
	survival.consume_water(2.0)
	rest_timer = rest_cooldown
	return true

func _build_visuals() -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.23, 0.25, 0.23)
	stone_material.roughness = 1.0
	for index in range(7):
		var stone := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.19
		mesh.height = 0.3
		mesh.radial_segments = 7
		mesh.rings = 3
		stone.mesh = mesh
		stone.material_override = stone_material
		var angle := TAU * float(index) / 7.0
		stone.position = Vector3(cos(angle) * 0.58, 0.16, sin(angle) * 0.58)
		stone.scale = Vector3(1.0, 0.72, 1.0)
		add_child(stone)

	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.25, 0.12, 0.055)
	wood_material.roughness = 0.98
	for index in range(3):
		var log := MeshInstance3D.new()
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.09
		log_mesh.bottom_radius = 0.09
		log_mesh.height = 1.05
		log_mesh.radial_segments = 6
		log.mesh = log_mesh
		log.material_override = wood_material
		log.position = Vector3(0.0, 0.18 + float(index) * 0.035, 0.0)
		log.rotation = Vector3(0.0, float(index) * PI / 3.0, PI / 2.0)
		add_child(log)

	var flame_material := StandardMaterial3D.new()
	flame_material.albedo_color = Color(1.0, 0.31, 0.045)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.18, 0.025)
	flame_material.emission_energy_multiplier = 2.0
	flame = MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.42
	flame_mesh.height = 0.86
	flame_mesh.radial_segments = 8
	flame_mesh.rings = 4
	flame.mesh = flame_mesh
	flame.material_override = flame_material
	flame.position.y = 0.7
	add_child(flame)

	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.43, 0.16)
	fire_light.light_energy = 1.2
	fire_light.omni_range = 7.0
	fire_light.shadow_enabled = false
	fire_light.position.y = 1.0
	add_child(fire_light)

	var body := StaticBody3D.new()
	body.name = "CampfireInteractionBody"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	collider.shape = sphere
	collider.position.y = 0.45
	body.add_child(collider)
