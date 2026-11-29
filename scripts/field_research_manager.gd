extends Node
class_name FieldResearchManager

signal progress_changed(target: Node3D, value: float)
signal discovery_recorded(species_id: String)

@export var scan_range: float = 24.0
@export var scan_duration: float = 3.0
@export var save_path: String = "user://wildblood_research.json"

var active_target: Node3D
var active_observer: Node3D
var progress: float = 0.0
var scanning: bool = false
var research: Dictionary = {}

func _ready() -> void:
    load_research()

func start_observation(target: Node3D, observer: Node3D) -> bool:
    if target == null or observer == null:
        return false
    if observer.global_position.distance_to(target.global_position) > scan_range:
        return false
    active_target = target
    active_observer = observer
    progress = 0.0
    scanning = true
    return true

func cancel_observation() -> void:
    scanning = false
    active_target = null
    active_observer = null
    progress = 0.0

func _process(delta: float) -> void:
    if not scanning:
        return
    if not is_instance_valid(active_target) or not is_instance_valid(active_observer):
        cancel_observation()
        return
    if active_observer.global_position.distance_to(active_target.global_position) > scan_range:
        cancel_observation()
        return
    progress = minf(1.0, progress + delta / maxf(0.1, scan_duration))
    progress_changed.emit(active_target, progress)
    if progress >= 1.0:
        _finish_observation()

func _finish_observation() -> void:
    var species_id := str(active_target.get("species_id"))
    if species_id == "Null" or species_id.is_empty():
        species_id = "unidentified"
    var entry: Dictionary = research.get(species_id, {"observations": 0, "first_seen": Time.get_unix_time_from_system()})
    entry["observations"] = int(entry.get("observations", 0)) + 1
    entry["last_observed"] = Time.get_unix_time_from_system()
    research[species_id] = entry
    save_research()
    discovery_recorded.emit(species_id)
    cancel_observation()

func save_research() -> void:
    var file := FileAccess.open(save_path, FileAccess.WRITE)
    if file == null:
        push_warning("Could not save field research data")
        return
    file.store_string(JSON.stringify(research, "\t"))
    file.close()

func load_research() -> void:
    if not FileAccess.file_exists(save_path):
        research = {}
        return
    var file := FileAccess.open(save_path, FileAccess.READ)
    if file == null:
        research = {}
        return
    var parsed = JSON.parse_string(file.get_as_text())
    file.close()
    research = parsed if parsed is Dictionary else {}
