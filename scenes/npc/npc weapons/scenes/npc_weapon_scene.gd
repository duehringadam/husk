class_name npc_weapon_scene
extends Node3D

@export var damage_component: DamageComponent
@export var trail: GPUTrail3D

func activate():
	damage_component.monitorable = true
	damage_component.monitoring = true
	trail.length = 12

func deactivate():
	damage_component.monitorable = false
	damage_component.monitoring = false
	trail.length = 1
