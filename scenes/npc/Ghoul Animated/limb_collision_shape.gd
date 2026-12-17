class_name limb_collision_shape
extends CollisionShape3D

signal hit_react(bone_to_affect: PhysicalBone3D,impulse: Vector3, hit_point: Vector3)

@export var dynamic_hit_reactor: DynamicHitReactionComponent
@export var bone_health_component: BoneHealthComponent

func _ready() -> void:
	if hit_react:
		hit_react.connect(dynamic_hit_reactor.hit_react)

func bone_take_damage(damage_types: Dictionary[DamageTypes.DAMAGE_TYPES, float], actual: float, source: DamageComponent):
	if bone_health_component:
					if damage_types.keys().has(DamageTypes.DAMAGE_TYPES.STRIKE):
						bone_health_component.last_damage_taken = DamageTypes.DAMAGE_TYPES.STRIKE
					if damage_types.keys().has(DamageTypes.DAMAGE_TYPES.SLASH):
						bone_health_component.last_damage_taken = DamageTypes.DAMAGE_TYPES.SLASH
					if !damage_types.keys().has(DamageTypes.DAMAGE_TYPES.SLASH):
						bone_health_component.last_damage_taken = null
					bone_health_component.modify_health(-actual)

func react(source: DamageComponent):
	if bone_health_component:
		var hit_dir = (source.global_position - global_position).normalized()
		var local_hit_offset = global_position - source.global_position
		emit_signal("hit_react", bone_health_component.bones_to_affect[0].bone_name, hit_dir, local_hit_offset)
