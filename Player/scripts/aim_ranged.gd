extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

var _has_exited: bool = true
var _pending_event: String = ""

func _on_aim_ranged_state_entered() -> void:
	_has_exited = false
	_pending_event = ""
	
	state_chart.set_expression_property("can_transition", false)
	animation_tree.set("parameters/conditions/aim", true)
	animation_tree["parameters/rangedBlendTree/Transition/transition_request"] = "aim"

func _on_aim_ranged_state_exited() -> void:
	_has_exited = true
	_pending_event = ""
	animation_tree.set("parameters/conditions/aim", false)

func _on_aim_ranged_state_input(event: InputEvent) -> void:
	# Ignore further inputs once a cancel ("idle") or release ("shoot") is already queued
	if _has_exited or _pending_event != "":
		return
		
	if event.is_action_pressed("attack_secondary"):
		_pending_event = "idle"
	elif event.is_action_released("attack_primary"):
		_pending_event = "shoot"

func _on_aim_ranged_state_physics_processing(delta: float) -> void:
	if _has_exited:
		return

	# Safety check: if the player tapped and released attack_primary before state_input ran
	if _pending_event == "" and not Input.is_action_pressed("attack_primary"):
		_pending_event = "shoot"

	if _pending_event == "":
		return

	# Query the Transition node directly so current_length/current_position aren't null
	var anim_length = animation_tree.get("parameters/rangedBlendTree/Transition/current_length")
	var anim_current_pos = animation_tree.get("parameters/rangedBlendTree/Transition/current_position")

	if anim_length == null or anim_length <= 0.0:
		return

	if anim_current_pos >= anim_length - delta:
		if _pending_event == "idle":
			animation_tree.set("parameters/conditions/idle", true)
			if bone_attach.get_child_count() > 0:
				bone_attach.get_child(0).deactivate()
		_exit_state(_pending_event)

func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
