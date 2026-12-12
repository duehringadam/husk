extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree

@export var hand: Node3D

var playback: AnimationNodeStateMachinePlayback

func _on_offhand_activate_state_entered() -> void:
	playback = animation_tree.get("parameters/playback")
	animation_tree.set("parameters/conditions/offhand", true)
	
	if Global.player.stamina_component.current_stamina <= 0:
		state_chart.send_event("offhand_cantuse")
		
	if hand.offhand_weapon.mana_cost > 0 && Global.player.mana_component.current_mana <= 0: 
		state_chart.send_event("offhand_cantuse")
	
	if hand.offhand_weapon.stamina_cost > 0:
		Global.player.stamina_component.modify_stamina(-hand.offhand_weapon.stamina_cost)
		
	if hand.offhand_weapon.mana_cost > 0:
		Global.player.mana_component.modify_mana(-hand.offhand_weapon.mana_cost)
	
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "activate")
	
func _on_offhand_activate_state_exited() -> void:
	pass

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
		state_chart.send_event("idle")
		
func _on_offhand_activate_state_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack_primary") && hand.mainhand_weapon:
		animation_tree.set("parameters/conditions/offhand", false)
		state_chart.send_event("swing")
		
	if event.is_action_released("attack_secondary"):
		var anim_length = animation_tree.get("parameters/offhandActivateBlendTree/output/current_length")
		var anim_current_pos = animation_tree.get("parameters/offhandActivateBlendTree/output/current_position")
		
		var time_left = anim_length - anim_current_pos
		await get_tree().create_timer(time_left).timeout
		bone_attach.get_child(0).deactivate()
		animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
		state_chart.send_event("idle")
