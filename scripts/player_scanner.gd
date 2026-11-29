extends Node
class_name PlayerScanner
signal target_changed(target: Node3D, profile: Dictionary)
signal scan_started(target: Node3D)
signal scan_cancelled()
signal scan_completed(species_id: String)
@export var camera: Camera3D
@export var observer: Node3D
@export var research_manager: Node
@export var scan_distance: float = 28.0
@export var target_refresh_interval: float = 0.12
var current_target: Node3D
var refresh_timer: float = 0.0
func _process(delta: float) -> void:
    refresh_timer -= delta
    if refresh_timer <= 0.0:
        refresh_timer = target_refresh_interval
        _refresh_target()
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F: begin_scan()
    elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE: cancel_scan()
func _refresh_target() -> void:
    if camera == null: return
    var from := camera.global_position
    var to := from + -camera.global_transform.basis.z * scan_distance
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.collide_with_areas = true; query.collide_with_bodies = true
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
    var candidate: Node3D = null
    if not hit.is_empty(): candidate = _find_researchable(hit.collider)
    if candidate != current_target:
        current_target = candidate
        var profile: Dictionary = {}
        if is_instance_valid(candidate) and candidate.has_method("get_research_profile"): profile = candidate.get_research_profile()
        target_changed.emit(candidate, profile)
func _find_researchable(node: Object) -> Node3D:
    var cursor := node as Node
    while cursor != null:
        if cursor.is_in_group("research_targets") and cursor is Node3D: return cursor as Node3D
        cursor = cursor.get_parent()
    return null
func begin_scan() -> bool:
    if not is_instance_valid(current_target) or research_manager == null or observer == null: return false
    if not research_manager.start_observation(current_target, observer): return false
    scan_started.emit(current_target)
    if not research_manager.discovery_recorded.is_connected(_on_discovery): research_manager.discovery_recorded.connect(_on_discovery)
    return true
func cancel_scan() -> void:
    if research_manager != null and research_manager.has_method("cancel_observation"): research_manager.cancel_observation()
    scan_cancelled.emit()
func _on_discovery(species_id: String) -> void: scan_completed.emit(species_id)
