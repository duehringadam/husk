extends Node

@export var hold_duration: float = 0.5
@export var weapon: Node3D
@export var state_chart: StateChart
@export var animation_tree: AnimationTree
@export var main_bone_attach: BoneAttachment3D
@export var off_bone_attach: BoneAttachment3D

@onready var end_timer: Timer = $"../../swing/endTimer"

var current_held_duration: float = 0.0

func _ready() -> void:
	SignalBus.connect("kick_active", on_kick)

func _on_idle_state_entered() -> void:
	current_held_duration = 0
	end_timer.start()
	state_chart.set_expression_property("can_transition", true)
	animation_tree.set("parameters/conditions/offhand", false)
	animation_tree.set("parameters/conditions/attack", false)
	animation_tree.set("parameters/conditions/idle", true)
	animation_tree.set("parameters/conditions/kick", false)
	SignalBus.emit_signal("is_blocking", false)
	if main_bone_attach.get_child_count() > 0:
		SignalBus.emit_signal("primary_active", false)
	weapon.can_attack = true


func _on_idle_state_exited() -> void:
	current_held_duration = 0
	animation_tree.set("parameters/conditions/idle", false)
	weapon.can_attack = false

func _on_idle_state_processing(delta: float) -> void:
	if Global.player.stamina_component.current_stamina <= 0: return
	
	if Input.is_action_pressed("attack_secondary") && weapon.mainhand_weapon != null && weapon.mainhand_weapon.item_category != ItemEquippableType.ITEM_WEAPON_CATEGORY.RANGED_WEAPON:
		if !weapon.offhand_weapon && weapon.can_attack && not Input.is_action_pressed("attack_primary"):
			transition_to("block")
			return
	
	if weapon.mainhand_weapon && weapon.can_attack && Global.player.can_attack:
		if Input.is_action_just_pressed("attack_primary"):
			if weapon.mainhand_weapon.item_category == ItemEquippableType.ITEM_WEAPON_CATEGORY.RANGED_WEAPON:
				transition_to("aim")
				return
	
	if weapon.mainhand_weapon && weapon.can_attack && Global.player.can_attack:
		if weapon.mainhand_weapon.item_category == ItemEquippableType.ITEM_WEAPON_CATEGORY.RANGED_WEAPON: return
		if Input.is_action_pressed("attack_primary"):
			current_held_duration += delta
			SignalBus.emit_signal("primary_active", true)
			animation_tree.set("parameters/conditions/attack", true)
		if Input.is_action_just_released("attack_primary") && current_held_duration < hold_duration:
			animation_tree.set("parameters/conditions/attack", true)
			transition_to("swing")
			return
		if current_held_duration >= hold_duration:
			transition_to("heavy")
			return
	
	if Input.is_action_just_pressed("attack_secondary") && weapon.offhand_weapon && weapon.can_attack && not Input.is_action_pressed("attack_primary"):
		weapon.can_attack = false
		transition_to("offhand")
		return

func on_kick(value: bool) -> void:
	if value:
		transition_to("kick")


func transition_to(event_name: String) -> void:
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
