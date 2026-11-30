extends Node
class_name WildbloodVFX
static func spawn_dust(parent: Node3D,position: Vector3,amount: int = 10,color: Color = Color(0.48,0.4,0.3,0.7)) -> GPUParticles3D:
	if parent == null: return null
	var p := GPUParticles3D.new()
	p.position=position
	p.amount=clampi(amount,2,24)
	p.lifetime=0.65
	p.one_shot=true
	p.explosiveness=0.9
	p.emitting=true
	var process := ParticleProcessMaterial.new()
	process.direction=Vector3.UP
	process.spread=35.0
	process.initial_velocity_min=0.35
	process.initial_velocity_max=1.4
	process.gravity=Vector3(0,-1.3,0)
	process.scale_min=0.035
	process.scale_max=0.11
	process.color=color
	p.process_material=process
	var mesh := SphereMesh.new()
	mesh.radius=0.045
	mesh.height=0.09
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material=mat
	p.draw_pass_1=mesh
	parent.add_child(p)
	var timer := Timer.new()
	timer.wait_time=1.2
	timer.one_shot=true
	p.add_child(timer)
	timer.timeout.connect(p.queue_free)
	timer.start()
	return p
static func spawn_spark(parent: Node3D,position: Vector3,amount: int = 8) -> GPUParticles3D:
	return spawn_dust(parent,position,amount,Color(1.0,0.72,0.25,1.0))
static func spawn_leaf_burst(parent: Node3D,position: Vector3,amount: int = 6) -> GPUParticles3D:
	return spawn_dust(parent,position,amount,Color(0.22,0.45,0.16,0.85))
