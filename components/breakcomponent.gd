class_name PhysicsBreakComponent

extends Node3D

@export var placeholder_mesh: MeshInstance3D
@export var PhysicsObjectArray: Array[RigidBody3D]
@export var health_component: HealthComponent
@export var hurtboxcomponent : hurtbox_component
@export var gpu_particles_array: Array[GPUParticles3D]
@export var destroy_sfx: AudioStreamPlayer3D


func _ready() -> void:
	if health_component != null:
		if !health_component.is_connected("died", _on_broken):
			health_component.connect("died", _on_broken)
			
func _on_broken():
	if placeholder_mesh:
		placeholder_mesh.visible = false
	var player_dir = global_position.direction_to(Global.player.global_position)
	hurtboxcomponent.monitoring = false
	hurtboxcomponent.monitorable = false
	for i in PhysicsObjectArray:
		i.visible = true
		i.freeze = false
		i.linear_velocity -= player_dir*4
		i.collision_layer = 16
	if gpu_particles_array.size() > 0:
		for i in gpu_particles_array:
			i.emitting = true
	await get_tree().create_timer(30).timeout.connect(func(): queue_free())


func _on_health_component_died() -> void:
	destroy_sfx.pitch_scale = randf_range(.8,1.2)
	destroy_sfx.play()
