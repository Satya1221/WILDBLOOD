extends Node
class_name PlayerSurvival

signal health_changed(value: float)
signal stamina_changed(value: float)
signal hydration_changed(value: float)
signal survival_state_changed(state: String)

@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var max_hydration: float = 100.0
@export var stamina_regen: float = 18.0
@export var stamina_drain_sprint: float = 24.0
@export var hydration_loss_per_minute: float = 2.0
@export var damage_when_dehydrated: float = 0.5
var health: float = 100.0
var stamina: float = 100.0
var hydration: float = 100.0
var sprinting: bool = false

func _ready() -> void:
	health = max_health
	stamina = max_stamina
	hydration = max_hydration

func _process(delta: float) -> void:
	hydration = maxf(0.0, hydration - hydration_loss_per_minute * delta / 60.0)
	if sprinting and stamina > 0.0:
		stamina = maxf(0.0, stamina - stamina_drain_sprint * delta)
	else:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
	if hydration <= 0.0:
		health = maxf(0.0, health - damage_when_dehydrated * delta)
	health_changed.emit(health)
	stamina_changed.emit(stamina)
	hydration_changed.emit(hydration)
	if health <= 0.0:
		survival_state_changed.emit("critical")
	elif hydration <= 15.0:
		survival_state_changed.emit("dehydrated")
	else:
		survival_state_changed.emit("stable")

func set_sprinting(value: bool) -> bool:
	sprinting = value and stamina > 0.0
	return sprinting

func consume_water(amount: float = 25.0) -> void:
	hydration = minf(max_hydration, hydration + amount)
	hydration_changed.emit(hydration)

func apply_damage(amount: float) -> void:
	health = maxf(0.0, health - maxf(0.0, amount))
	health_changed.emit(health)

func heal(amount: float) -> float:
	var previous := health
	health = minf(max_health, health + maxf(0.0, amount))
	health_changed.emit(health)
	return health - previous

func rest(seconds: float) -> void:
	stamina = minf(max_stamina, stamina + seconds * stamina_regen)
	stamina_changed.emit(stamina)
