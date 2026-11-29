extends Node3D
class_name WildlifeSpawnDirector
@export var species_catalog: Array[WildlifeSpeciesData] = []
@export var spawn_radius: float = 45.0
@export var spawn_count: int = 8
@export var player: Node3D
@export var ray_height: float = 80.0
@export var ray_depth: float = 160.0
@export var spawn_interval: float = 8.0
@export var max_alive: int = 24
@export var biome_tag: String = "temperate"
var timer: float = 0.0
var alive: Array[Node3D] = []
func _ready() -> void: _initial_spawn()
func _process(delta: float) -> void:
 timer -= delta; _cleanup()
 if timer <= 0.0 and alive.size() < max_alive: timer=spawn_interval; _spawn_one()
func _initial_spawn() -> void:
 for i in range(spawn_count): _spawn_one()
func _cleanup() -> void: alive=alive.filter(func(n): return is_instance_valid(n))
func _spawn_one() -> void:
 if species_catalog.is_empty() or player==null: return
 var candidates: Array[WildlifeSpeciesData]=[]
 for d in species_catalog:
  if d!=null and d.biome_tags.has(biome_tag) and d.scene!=null: candidates.append(d)
 if candidates.is_empty(): return
 var selected: WildlifeSpeciesData=_weighted_pick(candidates)
 var angle:=randf()*TAU; var distance:=randf_range(12.0,spawn_radius)
 var point:=player.global_position+Vector3(cos(angle)*distance,0,sin(angle)*distance)
 var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*ray_height,point-Vector3.UP*ray_depth)
 var hit:=get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty(): return
 var creature:=selected.scene.instantiate() as Node3D
 if creature==null: return
 get_tree().current_scene.add_child(creature); creature.global_position=hit.position
 if creature.has_method("set_observer"): creature.set_observer(player)
 if creature is WildlifeAgent: creature.species_id=selected.species_id
 alive.append(creature)
func _weighted_pick(items: Array[WildlifeSpeciesData]) -> WildlifeSpeciesData:
 var total:=0.0
 for d in items: total+=maxf(0.01,d.rarity)
 var roll:=randf()*total
 for d in items:
  roll-=maxf(0.01,d.rarity)
  if roll<=0.0: return d
 return items.back()
