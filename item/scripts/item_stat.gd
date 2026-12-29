class_name ItemStat
extends Resource

@export var damage_types: Dictionary[DamageTypes.DAMAGE_TYPES, float]
@export var status_types: Dictionary[Global.STATUS_TYPE, float]

@export_range(0.0, 1.0) var stance_damage: float

@export_category("Base Scaling Values")
@export_range(0.0, 1.0) var strength_scale: float
@export_range(0.0, 1.0) var dex_scale: float
@export_range(0.0, 1.0) var intelligence_scale: float
@export_range(0.0, 1.0) var faith_scale: float

@export_category("Scaling Curve Overrides")
@export var strength_scaling_curve_override: Curve
@export var dex_scaling_curve_override: Curve
@export var intelligence_scaling_curve_override: Curve
@export var faith_scaling_curve_override: Curve

@export var range: float

var strength_scaling_curve: Curve
var dex_scaling_curve: Curve
var intelligence_scaling_curve: Curve
var faith_scaling_curve: Curve

var _effective_strength_scale: float
var _effective_dex_scale: float
var _effective_intelligence_scale: float
var _effective_faith_scale: float

var scaling_damage: Dictionary[DamageTypes.DAMAGE_TYPES, float]
var final_damage: Dictionary[DamageTypes.DAMAGE_TYPES, float]


func calculate_damage():
	scaling_damage.assign(damage_types)
	final_damage.assign(damage_types)
	for i in damage_types:
		match i:
			DamageTypes.DAMAGE_TYPES.STRIKE:
				scaling_damage[i] = damage_types[i] * _effective_strength_scale
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.SLASH:
				scaling_damage[i] = damage_types[i] * (_effective_strength_scale + _effective_dex_scale)
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.THRUST:
				scaling_damage[i] = damage_types[i] * (_effective_strength_scale + _effective_dex_scale)
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.MAGIC:
				scaling_damage[i] = damage_types[i] * _effective_intelligence_scale
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.HOLY:
				scaling_damage[i] = damage_types[i] * _effective_faith_scale
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.MURK:
				scaling_damage[i] = damage_types[i] * (_effective_intelligence_scale + _effective_faith_scale)
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.FIRE:
				scaling_damage[i] = damage_types[i]
				final_damage[i] = scaling_damage[i] + damage_types[i]
			DamageTypes.DAMAGE_TYPES.POISON:
				scaling_damage[i] = damage_types[i]
				final_damage[i] = scaling_damage[i] + damage_types[i]


func _update_player_stats(stats: Dictionary[ItemEquippableType.ITEM_REQUIRED_STAT, int]):
	_effective_strength_scale = strength_scale
	_effective_dex_scale = dex_scale
	_effective_intelligence_scale = intelligence_scale
	_effective_faith_scale = faith_scale

	for i in stats.keys():
		match ItemEquippableType.ITEM_REQUIRED_STAT.keys()[i]:
			"STRENGTH":
				if strength_scale > 0.0:
					strength_scaling_curve = strength_scaling_curve_override if strength_scaling_curve_override else assign_scaling_curve(strength_scale)
					_effective_strength_scale = (strength_scale * strength_scaling_curve.sample(stats[i] / 100.0)) + strength_scaling_curve.sample(stats[i] / 100.0)
			"DEXTERITY":
				if dex_scale > 0.0:
					dex_scaling_curve = dex_scaling_curve_override if dex_scaling_curve_override else assign_scaling_curve(dex_scale)
					_effective_dex_scale = (dex_scale * dex_scaling_curve.sample(stats[i] / 100.0))+ dex_scaling_curve.sample(stats[i] / 100.0)
			"INTELLIGENCE":
				if intelligence_scale > 0.0:
					intelligence_scaling_curve = intelligence_scaling_curve_override if intelligence_scaling_curve_override else assign_scaling_curve(intelligence_scale)
					_effective_intelligence_scale = (intelligence_scale * intelligence_scaling_curve.sample(stats[i] / 100.0)) + intelligence_scaling_curve.sample(stats[i] / 100.0)
			"FAITH":
				if faith_scale > 0.0:
					faith_scaling_curve = faith_scaling_curve_override if faith_scaling_curve_override else assign_scaling_curve(faith_scale)
					_effective_faith_scale = (faith_scale * faith_scaling_curve.sample(stats[i] / 100.0)) + faith_scaling_curve.sample(stats[i] / 100.0)


func assign_scaling_curve(base_scale: float) -> Curve:
	if base_scale <= 0.5:
		return load("res://item/weapons/scaling_curves/weapon_scaling_curve_d.tres")
	if base_scale <= 0.65:
		return load("res://item/weapons/scaling_curves/weapon_scaling_curve_c.tres")
	if base_scale <= 0.75:
		return load("res://item/weapons/scaling_curves/weapon_scaling_curve_b.tres")
	if base_scale <= 0.85:
		return load("res://item/weapons/scaling_curves/weapon_scaling_curve_a.tres")
	return load("res://item/weapons/scaling_curves/weapon_scaling_curve_s.tres")
