extends Node3D
class_name WildbloodTerrain

@export var chunk_size: float = 64.0
@export var chunk_resolution: int = 24
@export var height_scale: float = 18.0
@export var seed_value: int = 81273
@export var load_radius: int = 1
@export var vegetation_per_chunk: int = 45
@export_enum("Mobile", "Balanced", "High") var quality_mode: int = 1
@export_range(1, 4) var chunks_per_frame: int = 1
@export var tracker_path: NodePath = NodePath("../Player")

var noise: FastNoiseLite
var biome_noise: FastNoiseLite
var tracker: Node3D
var chunks: Dictionary = {}
var pending: Array[Vector2i] = []
var last_center := Vector2i(999999, 999999)
var terrain_material: ShaderMaterial

func _ready() -> void:
	_apply_quality()
	noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.48
	biome_noise = FastNoiseLite.new()
	biome_noise.seed = seed_value + 991
	biome_noise.frequency = 0.0035
	tracker = get_node_or_null(tracker_path) as Node3D
	terrain_material = _terrain_material()
	_refresh_chunks(true)

func _process(_delta: float) -> void:
	if tracker:
		var center := Vector2i(floori(tracker.global_position.x / chunk_size), floori(tracker.global_position.z / chunk_size))
		if center != last_center:
			last_center = center
			_refresh_chunks(false)
	_process_chunk_queue()

func _apply_quality() -> void:
	if quality_mode == 0:
		load_radius = 1
		chunk_resolution = 16
		vegetation_per_chunk = 20
	elif quality_mode == 2:
		load_radius = 2
		chunk_resolution = 32
		vegetation_per_chunk = 90
	else:
		load_radius = 1
		chunk_resolution = 24
		vegetation_per_chunk = 45

func _height(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * height_scale + noise.get_noise_2d(x * 2.6, z * 2.6) * height_scale * 0.22

func _biome(x: float, z: float) -> String:
	var value := biome_noise.get_noise_2d(x, z)
	if value < -0.30:
		return "wetland"
	if value > 0.38:
		return "woodland"
	return "grassland"

func _refresh_chunks(_force: bool) -> void:
	if not tracker:
		return
	var center := Vector2i(floori(tracker.global_position.x / chunk_size), floori(tracker.global_position.z / chunk_size))
	last_center = center
	var wanted: Dictionary = {}
	var requests: Array[Vector2i] = []
	for x in range(center.x - load_radius, center.x + load_radius + 1):
		for z in range(center.y - load_radius, center.y + load_radius + 1):
			var key := Vector2i(x, z)
			wanted[key] = true
			if not chunks.has(key) and not pending.has(key):
				requests.append(key)
	requests.sort_custom(func(a, b): return a.distance_squared_to(center) < b.distance_squared_to(center))
	pending = requests
	for key in chunks.keys():
		if not wanted.has(key):
			chunks[key].queue_free()
			chunks.erase(key)

func _process_chunk_queue() -> void:
	var budget := maxi(chunks_per_frame, 1)
	while budget > 0 and not pending.is_empty():
		var key: Vector2i = pending.pop_front()
		if key.distance_squared_to(last_center) > load_radius * load_radius + load_radius:
			continue
		if not chunks.has(key):
			_create_chunk(key)
		budget -= 1

func _create_chunk(key: Vector2i) -> void:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(key.x * chunk_size, 0.0, key.y * chunk_size)
	add_child(chunk)
	chunks[key] = chunk

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := chunk_size / chunk_resolution
	for x in range(chunk_resolution):
		for z in range(chunk_resolution):
			var x0 := x * step
			var z0 := z * step
			var x1 := x0 + step
			var z1 := z0 + step
			var a := Vector3(x0, _height(chunk.position.x + x0, chunk.position.z + z0), z0)
			var b := Vector3(x1, _height(chunk.position.x + x1, chunk.position.z + z0), z0)
			var c := Vector3(x0, _height(chunk.position.x + x0, chunk.position.z + z1), z1)
			var d := Vector3(x1, _height(chunk.position.x + x1, chunk.position.z + z1), z1)
			surface.add_vertex(a)
			surface.add_vertex(c)
			surface.add_vertex(b)
			surface.add_vertex(b)
			surface.add_vertex(c)
			surface.add_vertex(d)
	surface.generate_normals()
	var mesh := surface.commit()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = terrain_material
	chunk.add_child(mesh_instance)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	chunk.add_child(body)
	_scatter_chunk(chunk, key)
	_spawn_gatherables(chunk, key)

func _scatter_chunk(chunk: Node3D, key: Vector2i) -> void:
	var region := _biome(chunk.position.x + chunk_size * 0.5, chunk.position.z + chunk_size * 0.5)
	var density := 0.55 if region == "wetland" else (1.35 if region == "woodland" else 1.0)
	var count := roundi(vegetation_per_chunk * density)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + key.x * 7919 + key.y * 104729
	var foliage := SphereMesh.new()
	foliage.radius = 0.9
	foliage.height = 1.8
	foliage.radial_segments = 6
	foliage.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.23, 0.34, 0.18) if region == "wetland" else (Color(0.12, 0.25, 0.08) if region == "woodland" else Color(0.16, 0.31, 0.10))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = foliage
	multi.instance_count = count
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	for i in range(count):
		var px := rng.randf_range(2.0, chunk_size - 2.0)
		var pz := rng.randf_range(2.0, chunk_size - 2.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		var py := _height(wx, wz)
		var scale_value := rng.randf_range(0.5, 1.35)
		var rotation := rng.randf_range(0.0, TAU)
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3(scale_value, scale_value, scale_value)), Vector3(px, py + 0.65 * scale_value, pz)))
	chunk.add_child(instance)

func _spawn_gatherables(chunk: Node3D, key: Vector2i) -> void:
	var center_biome := _biome(chunk.position.x + chunk_size * 0.5, chunk.position.z + chunk_size * 0.5)
	var resource_kinds: Array[String] = ["wood", "stone", "fiber"]
	if center_biome == "woodland":
		resource_kinds = ["wood", "fiber", "berries", "stone"]
	elif center_biome == "wetland":
		resource_kinds = ["fiber", "berries", "wood"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + key.x * 15485863 + key.y * 32452843 + 701
	for index in range(4):
		var px := rng.randf_range(5.0, chunk_size - 5.0)
		var pz := rng.randf_range(5.0, chunk_size - 5.0)
		var world_x := chunk.position.x + px
		var world_z := chunk.position.z + pz
		var kind: String = resource_kinds[index % resource_kinds.size()]
		var resource := GatherableResource.new()
		resource.name = "Gatherable_%s_%d" % [kind, index]
		resource.resource_id = kind
		resource.amount = 3 if kind == "fiber" else 2
		resource.respawn_seconds = 240.0
		resource.position = Vector3(px, _height(world_x, world_z), pz)
		chunk.add_child(resource)

func biome_at(world_position: Vector3) -> String:
	return _biome(world_position.x, world_position.z)

func _terrain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode roughness=0.96; varying vec3 world_pos; void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} void fragment(){float n=hash(floor(world_pos.xz*0.5));float slope=1.0-abs(NORMAL.y);vec3 grass=mix(vec3(0.12,0.22,0.10),vec3(0.3,0.39,0.18),n);vec3 rock=vec3(0.4,0.38,0.35);vec3 col=mix(grass,vec3(0.36,0.32,0.2),smoothstep(0.2,0.9,hash(floor(world_pos.xz*0.04))*0.65));col=mix(col,rock,smoothstep(0.35,0.75,slope));ALBEDO=col;ROUGHNESS=0.96;}"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
