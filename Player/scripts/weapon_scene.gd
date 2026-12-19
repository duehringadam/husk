class_name Weapon
extends Node3D

signal damage_dealt

@export var hit_particles_add: GPUParticles3D
@export var damage_sound: AudioStreamPlayer3D
@export var swing_sound: AudioStreamPlayer3D
@export var block_sound: AudioStreamPlayer3D
@export var equip_sound: AudioStreamPlayer3D
@export var damage_component: DamageComponent
@export var blood_drip: GPUParticles3D
@export var bloodtimer: Timer
@export var weapon_mesh: MeshInstance3D
@export var trail: GPUTrail3D
@export var rigid_body: RigidBody3D

var can_attack: bool = true
var secondary_active_bool: bool = false
var tween: Tween

func _ready() -> void:
	damage_component.source = Global.player
	equip_sound.play()
	trail.length = 1
	trail.visible = true
	
	if rigid_body == null:
		for i in self.get_children():
			if i is RigidBody3D:
				rigid_body = i

func activate(value: bool):
	if value:
		rigid_body.collision_mask = 12
		rigid_body.collision_layer = 1
		trail.length = 12
		swing_sound.pitch_scale = randf_range(0.9,1.1)
		swing_sound.play()
	else:
		rigid_body.collision_mask = 0
		rigid_body.collision_layer = 0
		trail.length = 1

func _on_bloodtimer_timeout() -> void:
	blood_drip.emitting = false
	remove_blood()

func remove_blood():
	blood_drip.emitting = false
	#var blend_dir: bool = weapon_mesh.material_override["shader_parameter/invert_blend_direction"]
	#if blend_dir:
		#tween.tween_property(weapon_mesh.material_override, "shader_parameter/blend_roughness", 1.0, 120)
	#else:
		#tween.tween_property(weapon_mesh.material_override, "shader_parameter/blend_roughness", 1.0, 120)
