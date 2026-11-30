extends Node
class_name WorldWeatherManager
signal weather_changed(weather: Weather)
enum Weather { CLEAR, CLOUDY, FOG, RAIN, STORM }
@export var auto_cycle: bool = true
@export var change_interval: float = 240.0
@export var fog_clear: float = 0.0
@export var fog_dense: float = 0.045
@export var rain_scene_audio: AudioStream
var current_weather: Weather = Weather.CLEAR
var elapsed: float = 0.0
func _process(delta: float) -> void:
 if not auto_cycle: return
 elapsed += delta
 if elapsed >= change_interval:
  elapsed = 0.0
  set_weather(Weather.values().pick_random())
func set_weather(value: Weather) -> void:
 current_weather = value
 weather_changed.emit(value)
func get_weather_name() -> String:
 return Weather.keys()[current_weather].to_lower()
func get_fog_density() -> float:
 return fog_dense if current_weather == Weather.FOG or current_weather == Weather.STORM else fog_clear
func is_raining() -> bool:
 return current_weather == Weather.RAIN or current_weather == Weather.STORM
