extends CharacterBody3D
class_name WildbloodPlayer

signal interaction_hint_changed(text: String)
signal interaction_message_changed(text: String)

@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002
@export var camera_height: float = 1.65
@export var gravity: float = 9.8
@export_range(1.0, 8.0, 0.1) var interaction_range: float = 4.0

var camera: Camera3D
var pitch: float = 0.0
var survival: PlayerSurvival
var inventory: WildbloodInventory
var crafting: WildbloodCrafting
var interaction_target: GatherableResource
var campfire_target: WildbloodCampfire
var interaction_scan_timer: float = 0.0

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider:
		collider.shape = capsule
		collider.position.y = 0.9
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position.y = camera_height
	camera.current = true
	add_child(camera)
	survival = get_node_or_null("../PlayerSurvival") as PlayerSurvival
	inventory = get_node_or_null("Inventory") as WildbloodInventory
	crafting = get_node_or_null("Crafting") as WildbloodCrafting
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.45, 1.45)
		camera.rotation.x = pitch
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	interaction_scan_timer -= delta
	if interaction_scan_timer <= 0.0:
		interaction_scan_timer = 0.12
		_scan_interaction_target()
	if InputMap.has_action("interact") and Input.is_action_just_pressed("interact"):
		try_interact()
	if InputMap.has_action("use_wrap") and Input.is_action_just_pressed("use_wrap"):
		try_use_herbal_wrap()
	if InputMap.has_action("place_campfire") and Input.is_action_just_pressed("place_campfire"):
		try_place_campfire()

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	).normalized()
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var sprint := Input.is_action_pressed("sprint") and input_dir.length() > 0.0
	if survival:
		sprint = survival.set_sprinting(sprint)
	var speed := sprint_speed if sprint else move_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

func has_item(item_id: String, amount: int = 1) -> bool:
	return inventory != null and inventory.has_item(item_id, amount)

func try_interact() -> void:
	if is_instance_valid(campfire_target):
		if campfire_target.rest_player(self):
			interaction_message_changed.emit("Resting by the campfire")
		else:
			interaction_message_changed.emit("Move closer or wait before resting again")
		return
	if not is_instance_valid(interaction_target):
		interaction_message_changed.emit("Look at a resource or campfire")
		return
	if inventory == null:
		interaction_message_changed.emit("Inventory unavailable")
		return
	var collected_amount := interaction_target.get_reward_amount(self)
	if not inventory.can_add_item(interaction_target.resource_id, collected_amount):
		interaction_message_changed.emit("Pack full — make room before gathering")
		return
	var item_title := interaction_target.get_item_title()
	if interaction_target.interact(self):
		interaction_message_changed.emit("Collected %s × %d" % [item_title, collected_amount])
		_set_interaction_target(null)
	else:
		interaction_message_changed.emit("Move closer to gather")

func try_use_herbal_wrap() -> void:
	if inventory == null or survival == null:
		interaction_message_changed.emit("Survival kit unavailable")
		return
	if not inventory.has_item("herbal_wrap"):
		interaction_message_changed.emit("No herbal wraps in your pack")
		return
	if survival.health >= survival.max_health - 0.5:
		interaction_message_changed.emit("Health is already full")
		return
	if inventory.remove_item("herbal_wrap", 1):
		var restored := survival.heal(35.0)
		interaction_message_changed.emit("Herbal wrap restored %d health" % roundi(restored))

func try_place_campfire() -> void:
	if inventory == null or not inventory.has_item("campfire_kit"):
		interaction_message_changed.emit("No campfire kit in your pack")
		return
	if get_world_3d() == null:
		interaction_message_changed.emit("Campfire placement unavailable")
		return
	var forward := -global_basis.z
	var ray_origin := global_position + forward * 2.4 + Vector3.UP * 5.0
	var ray_end := ray_origin - Vector3.UP * 14.0
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		interaction_message_changed.emit("Find level ground to place the campfire")
		return
	var campfire := WildbloodCampfire.new()
	get_tree().current_scene.add_child(campfire)
	campfire.global_position = hit.position + Vector3.UP * 0.08
	if not inventory.remove_item("campfire_kit", 1):
		campfire.queue_free()
		interaction_message_changed.emit("Could not use the campfire kit")
		return
	interaction_message_changed.emit("Campfire placed — rest nearby with E")

func _scan_interaction_target() -> void:
	if camera == null or get_world_3d() == null:
		return
	var origin := camera.global_position
	var target_position := origin - camera.global_basis.z * interaction_range
	var query := PhysicsRayQueryParameters3D.create(origin, target_position)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var next_resource: GatherableResource
	var next_campfire: WildbloodCampfire
	if not hit.is_empty():
		var hit_node := hit.get("collider") as Node
		while hit_node != null:
			if hit_node is GatherableResource:
				next_resource = hit_node as GatherableResource
				break
			if hit_node is WildbloodCampfire:
				next_campfire = hit_node as WildbloodCampfire
				break
			hit_node = hit_node.get_parent()
	if next_resource != interaction_target or next_campfire != campfire_target:
		_set_interaction_target(next_resource, next_campfire)

func _set_interaction_target(next_resource: GatherableResource, next_campfire: WildbloodCampfire = null) -> void:
	interaction_target = next_resource
	campfire_target = next_campfire
	if is_instance_valid(campfire_target):
		interaction_hint_changed.emit("E  •  Rest at Campfire")
	elif is_instance_valid(interaction_target):
		interaction_hint_changed.emit("E  •  " + interaction_target.get_prompt_text())
	else:
		interaction_hint_changed.emit("")
