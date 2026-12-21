extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree

@export var hand: Node3D

var _can_finish: bool = false
var _anim_started: bool = false

func _on_offhand_activate_state_entered() -> void:
	_anim_started = false
	animation_tree.set("parameters/conditions/offhand", true)
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "activate")
	state_chart.set_expression_property("can_deactivate", true)
	
	hand.can_attack = false
	_can_finish = not hand.offhand_weapon.is_channeled
	
	if Global.player.stamina_component.current_stamina <= 0:
		state_chart.send_event("offhand_cantuse")
		
	if hand.offhand_weapon.mana_cost > 0 && Global.player.mana_component.current_mana <= 0: 
		state_chart.send_event("offhand_cantuse")
	
	if hand.offhand_weapon.stamina_cost > 0:
		Global.player.stamina_component.modify_stamina(-hand.offhand_weapon.stamina_cost)
		
	if hand.offhand_weapon.mana_cost > 0:
		Global.player.mana_component.modify_mana(-hand.offhand_weapon.mana_cost)
	
	
	
func _on_offhand_activate_state_exited() -> void:
	bone_attach.get_child(0).deactivate()
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
	animation_tree.set("parameters/conditions/offhand", false)

func _on_offhand_activate_state_physics_processing(delta: float) -> void:
	if hand.offhand_weapon.constant_stamina_drain > 0:
		Global.player.stamina_component.modify_stamina(-hand.offhand_weapon.constant_stamina_drain*delta)
	
	if hand.offhand_weapon.constant_mana_drain:
		Global.player.mana_component.modify_mana(-hand.offhand_weapon.mana_cost * delta)
		
	if hand.offhand_weapon.mana_cost > 0 && Global.player.mana_component.current_mana <= 0:
		state_chart.send_event("offhand_cantuse")

	if Global.player.stamina_component.current_stamina <= 0:
		bone_attach.get_child(0).deactivate()
		animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
		animation_tree.set("parameters/conditions/offhand", false)
		state_chart.send_event("idle")

	
	if hand.offhand_weapon.is_channeled and not Input.is_action_pressed("attack_secondary"):
		if _can_finish:
			bone_attach.get_child(0).deactivate()
			animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
			animation_tree.set("parameters/conditions/offhand", false)
			state_chart.send_event("idle")
		_can_finish = true
		return
	
	if not _can_finish:
		return
		
	var anim_length = animation_tree.get("parameters/offhandActivateBlendTree/output/current_length")
	var anim_current_pos = animation_tree.get("parameters/offhandActivateBlendTree/output/current_position")

	if anim_length == null or anim_length <= 0.0:
		return

	if not _anim_started:
		if anim_current_pos < anim_length * 0.5:
			_anim_started = true
		return

	if anim_current_pos >= anim_length - delta:
		_can_finish = false
		bone_attach.get_child(0).deactivate()
		animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
		animation_tree.set("parameters/conditions/offhand", false)
		state_chart.send_event("idle")
		state_chart.set_expression_property("can_deactivate", false)
	
		
func _on_offhand_activate_state_input(event: InputEvent) -> void:
	if event.is_action_released("attack_secondary") and hand.offhand_weapon.is_channeled:
		_can_finish = true
