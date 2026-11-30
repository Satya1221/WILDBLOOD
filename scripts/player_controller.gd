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

func try_interact() -> void:
	if not is_instance_valid(interaction_target):
		interaction_message_changed.emit("Look at a resource to gather it")
		return
	if inventory == null:
		interaction_message_changed.emit("Inventory unavailable")
		return
	if not inventory.can_add_item(interaction_target.resource_id, interaction_target.amount):
		interaction_message_changed.emit("Pack full — make room before gathering")
		return

	var item_title := interaction_target.get_item_title()
	var collected_amount := interaction_target.amount
	if interaction_target.interact(self):
		interaction_message_changed.emit("Collected %s × %d" % [item_title, collected_amount])
		_set_interaction_target(null)
	else:
		interaction_message_changed.emit("Move closer to gather")

func _scan_interaction_target() -> void:
	if camera == null or get_world_3d() == null:
		return
	var origin := camera.global_position
	var target_position := origin - camera.global_basis.z * interaction_range
	var query := PhysicsRayQueryParameters3D.create(origin, target_position)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var next_target: GatherableResource
	if not hit.is_empty():
		var hit_node := hit.get("collider") as Node
		while hit_node != null:
			if hit_node is GatherableResource:
				next_target = hit_node as GatherableResource
				break
			hit_node = hit_node.get_parent()
	if next_target != interaction_target:
		_set_interaction_target(next_target)

func _set_interaction_target(next_target: GatherableResource) -> void:
	interaction_target = next_target
	if is_instance_valid(interaction_target):
		interaction_hint_changed.emit("E  •  " + interaction_target.get_prompt_text())
	else:
		interaction_hint_changed.emit("")
