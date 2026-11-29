extends CharacterBody3D
class_name WildlifeAgent

enum State { IDLE, WANDER, FLEE, INVESTIGATE }
@export var species_id: String = "unknown_species"
@export var move_speed: float = 2.2
@export var flee_speed: float = 4.0
@export var flee_distance: float = 8.0
@export var wander_radius: float = 6.0
@export var state_duration: Vector2 = Vector2(2.0, 5.0)
var state: State = State.IDLE
var home_position: Vector3
var target_position: Vector3
var state_timer: float = 0.0
var observer: Node3D

func _ready() -> void:
    home_position = global_position
    _choose_idle()

func set_observer(player: Node3D) -> void:
    observer = player

func _physics_process(delta: float) -> void:
    state_timer -= delta
    if observer != null and global_position.distance_to(observer.global_position) <= flee_distance:
        state = State.FLEE
        target_position = global_position + (global_position - observer.global_position).normalized() * 12.0
    elif state_timer <= 0.0:
        if state == State.IDLE:
            _choose_wander()
        else:
            _choose_idle()
    _move_to_target(delta)

func _choose_idle() -> void:
    state = State.IDLE
    velocity = Vector3.ZERO
    state_timer = randf_range(state_duration.x, state_duration.y)

func _choose_wander() -> void:
    state = State.WANDER
    var offset := Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))
    target_position = home_position + offset
    state_timer = randf_range(state_duration.x, state_duration.y)

func _move_to_target(delta: float) -> void:
    if state == State.IDLE:
        velocity = velocity.move_toward(Vector3.ZERO, move_speed * delta)
    else:
        var direction := target_position - global_position
        direction.y = 0.0
        if direction.length() < 0.6:
            _choose_idle()
        else:
            var speed := flee_speed if state == State.FLEE else move_speed
            velocity = direction.normalized() * speed
            if direction.length() > 0.01:
                look_at(global_position + direction, Vector3.UP)
    move_and_slide()
