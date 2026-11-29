extends Node
class_name ScanSystem
signal scan_progress(target: Node3D, progress: float)
signal scan_completed(target: Node3D)
@export var scan_range: float = 24.0
@export var scan_duration: float = 2.5
var target: Node3D
var progress := 0.0
var scanning := false
func begin_scan(new_target: Node3D) -> bool:
    if new_target == null: return false
    target = new_target
    progress = 0.0
    scanning = true
    return true
func cancel_scan() -> void:
    scanning = false
    target = null
    progress = 0.0
func advance_scan(delta: float, observer: Node3D) -> void:
    if not scanning or target == null or observer == null: return
    if observer.global_position.distance_to(target.global_position) > scan_range:
        cancel_scan(); return
    progress = minf(1.0, progress + delta / maxf(0.1, scan_duration))
    scan_progress.emit(target, progress)
    if progress >= 1.0:
        scan_completed.emit(target)
        cancel_scan()
