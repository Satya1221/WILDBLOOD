extends Node
class_name WorldMapData

@export var cell_size: float = 32.0
@export var reveal_radius: int = 3
@export var tracker_path: NodePath = NodePath("../Player")
var tracker: Node3D
var explored: Dictionary = {}
var tracks: Array[Dictionary] = []
var waypoint: Vector2 = Vector2.ZERO
var waypoint_set := false
var _save_path := "user://wildblood_map.save"

func _ready() -> void:
 tracker = get_node_or_null(tracker_path) as Node3D
 _load_data()

func _process(_delta: float) -> void:
 if tracker:
  var center := _cell(tracker.global_position)
  for x in range(center.x-reveal_radius, center.x+reveal_radius+1):
   for z in range(center.y-reveal_radius, center.y+reveal_radius+1):
    explored[Vector2i(x,z)] = true

func _cell(pos: Vector3) -> Vector2i:
 return Vector2i(floori(pos.x/cell_size),floori(pos.z/cell_size))

func add_track(position: Vector3, species: String, age_seconds: float = 0.0) -> void:
 tracks.append({"position":Vector2(position.x,position.z),"species":species,"age":age_seconds})
 if tracks.size()>100: tracks.pop_front()

func set_waypoint(world_position: Vector2) -> void:
 waypoint=world_position
 waypoint_set=true

func clear_waypoint() -> void:
 waypoint_set=false

func save_map() -> void:
 var cells=[]
 for c in explored.keys(): cells.append([c.x,c.y])
 var data={"explored":cells,"tracks":tracks,"waypoint":[waypoint.x,waypoint.y],"waypoint_set":waypoint_set}
 var f=FileAccess.open(_save_path,FileAccess.WRITE)
 if f: f.store_string(JSON.stringify(data))

func _load_data() -> void:
 if not FileAccess.file_exists(_save_path): return
 var f=FileAccess.open(_save_path,FileAccess.READ)
 if not f: return
 var parsed=JSON.parse_string(f.get_as_text())
 if typeof(parsed)!=TYPE_DICTIONARY: return
 for c in parsed.get("explored",[]):
  if c.size()==2: explored[Vector2i(int(c[0]),int(c[1]))]=true
 tracks=parsed.get("tracks",[])
 var w=parsed.get("waypoint",[0,0])
 if w.size()==2: waypoint=Vector2(w[0],w[1])
 waypoint_set=parsed.get("waypoint_set",false)
