extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var hand: Node3D

var _is_finishing: bool = false
var _anim_started: bool = false
var _has_exited: bool = false

func _ready() -> void:
	SignalBus.connect("kick_active", on_kick)

func on_kick(value: bool) -> void:
	if value:
		_exit_state("kick")

func _on_offhand_activate_state_entered() -> void:
	SignalBus.emit_signal("secondary_active",true)
	_anim_started = false
	_has_exited = false
	_is_finishing = not hand.offhand_weapon.is_channeled
	
	
	if Global.player.stamina_component.current_stamina <= 0:
		_exit_state("offhand_cantuse")
		return
		
	if hand.offhand_weapon.mana_cost > 0 and Global.player.mana_component.current_mana <= 0:
		_exit_state("offhand_cantuse")
		return
	
	if hand.offhand_weapon.stamina_cost > 0:
		Global.player.stamina_component.modify_stamina(-hand.offhand_weapon.stamina_cost)
		
	if hand.offhand_weapon.mana_cost > 0:
		Global.player.mana_component.modify_mana(-hand.offhand_weapon.mana_cost)
	
	animation_tree.set("parameters/conditions/offhand", true)
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "activate")

func _on_offhand_activate_state_exited() -> void:
	bone_attach.get_child(0).deactivate()
	SignalBus.emit_signal("secondary_active",false)
	animation_tree.set("parameters/conditions/offhand", false)

func _on_offhand_activate_state_input(event: InputEvent) -> void:
	if event.is_action_released("attack_secondary") and hand.offhand_weapon.is_channeled:
		_start_channeled_deactivate()

func _on_offhand_activate_state_physics_processing(delta: float) -> void:
	if _has_exited:
		return

	if hand.offhand_weapon.constant_stamina_drain > 0:
		Global.player.stamina_component.modify_stamina(-hand.offhand_weapon.constant_stamina_drain * delta)
	
	if hand.offhand_weapon.constant_mana_drain:
		Global.player.mana_component.modify_mana(-hand.offhand_weapon.mana_cost * delta)
		
	if hand.offhand_weapon.mana_cost > 0 and Global.player.mana_component.current_mana <= 0:
		_exit_state("offhand_cantuse")
		return

	if Global.player.stamina_component.current_stamina <= 0:
		_exit_state("idle")
		return

	if hand.offhand_weapon.is_channeled:
		if not Input.is_action_pressed("attack_secondary") and not _is_finishing:
			_start_channeled_deactivate()
			return
		if not _is_finishing:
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
		_exit_state("idle")

func _start_channeled_deactivate() -> void:
	if _is_finishing:
		return
	_is_finishing = true
	_anim_started = false
	bone_attach.get_child(0).deactivate()
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "deactivate")
	if hand.offhand_weapon.is_channeled:
		_exit_state("idle")
		animation_tree.set("parameters/conditions/offhand", false)
		
func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
