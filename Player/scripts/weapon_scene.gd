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

var can_attack: bool = true
var secondary_active_bool: bool = false
var tween: Tween

func _ready() -> void:
	damage_component.source = Global.player
	equip_sound.play()
	trail.length = 1
	trail.visible = true

func activate(value: bool):
	if value:
		trail.length = 12
		swing_sound.pitch_scale = randf_range(0.9,1.1)
		swing_sound.play()
	else:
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


func _on_rigid_body_3d_body_entered(body: Node) -> void:
	if body is RigidBody3D or body is PhysicalBone3D:
		pass
