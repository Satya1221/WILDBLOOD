extends Node
class_name WorldEnvironmentManager
signal time_changed(hour: float, is_day: bool)
@export_range(0.0, 24.0) var start_hour: float = 8.0
@export var time_scale: float = 60.0
@export var pause_time: bool = false
var hour: float = 8.0
func _ready() -> void:
 hour = start_hour
func _process(delta: float) -> void:
 if pause_time: return
 hour = fmod(hour + delta * time_scale / 3600.0, 24.0)
 time_changed.emit(hour, is_day())
func is_day() -> bool:
 return hour >= 6.0 and hour < 19.0
func get_period_tag() -> String:
 return "day" if is_day() else "night"
func get_hour_text() -> String:
 var h := int(hour)
 var m := int((hour - h) * 60.0)
 return "%02d:%02d" % [h, m]
