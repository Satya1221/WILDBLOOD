extends CharacterBody3D
class_name WildlifeAgent
enum State { IDLE, WANDER, FLEE }
@export var species_id:String="unknown_species"
@export var move_speed:float=2.0
@export var flee_speed:float=4.2
@export var flee_distance:float=8.0
@export var wander_radius:float=8.0
@export var state_duration:Vector2=Vector2(2.0,5.0)
var state:State=State.IDLE
var home_position:Vector3
var target_position:Vector3
var state_timer:float=0.0
var observer:Node3D
func _ready() -> void: home_position=global_position; _choose_idle()
func set_observer(p:Node3D) -> void: observer=p
func _physics_process(delta:float) -> void:
 state_timer-=delta
 if observer!=null and is_instance_valid(observer) and global_position.distance_to(observer.global_position)<=flee_distance:
  state=State.FLEE; target_position=global_position+(global_position-observer.global_position).normalized()*12.0
 elif state_timer<=0.0:
  if state==State.IDLE: _choose_wander()
  else: _choose_idle()
 _move(delta)
func _choose_idle() -> void: state=State.IDLE; velocity=Vector3.ZERO; state_timer=randf_range(state_duration.x,state_duration.y)
func _choose_wander() -> void: state=State.WANDER; target_position=home_position+Vector3(randf_range(-wander_radius,wander_radius),0,randf_range(-wander_radius,wander_radius)); state_timer=randf_range(state_duration.x,state_duration.y)
func _move(delta:float) -> void:
 if state==State.IDLE: velocity=velocity.move_toward(Vector3.ZERO,move_speed*delta)
 else:
  var d:=target_position-global_position; d.y=0
  if d.length()<0.6: _choose_idle()
  else: velocity=d.normalized()*(flee_speed if state==State.FLEE else move_speed); look_at(global_position+d,Vector3.UP)
 move_and_slide()
