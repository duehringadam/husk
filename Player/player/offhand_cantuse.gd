extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

var _has_exited: bool = true
var _anim_started: bool = false
var _elapsed_time: float = 0.0

func _on_offhand_cantuse_state_entered() -> void:
	_has_exited = false
	_anim_started = false
	_elapsed_time = 0.0
	
	state_chart.set_expression_property("can_transition", false)
	
	if bone_attach.get_child_count() > 0:
		bone_attach.get_child(0).deactivate()
		
	animation_tree.set("parameters/conditions/offhand", true)
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "cant_use")

func _on_offhand_cantuse_state_exited() -> void:
	_has_exited = true
	animation_tree.set("parameters/conditions/offhand", false)

func _on_offhand_cantuse_state_input(_event: InputEvent) -> void:
	pass

func _on_offhand_cantuse_state_physics_processing(delta: float) -> void:
	if _has_exited:
		return

	_elapsed_time += delta

	# Wait until Transition actually switches to "cant_use"
	var current_state = animation_tree.get("parameters/offhandActivateBlendTree/Transition/current_state")
	if current_state != "cant_use":
		if _elapsed_time >= 1.0:
			_exit_state("idle")
		return

	var anim_length = animation_tree.get("parameters/offhandActivateBlendTree/Transition/current_length")
	var anim_current_pos = animation_tree.get("parameters/offhandActivateBlendTree/Transition/current_position")

	if anim_length == null or anim_length <= 0.0:
		if _elapsed_time >= 1.0:
			_exit_state("idle")
		return

	if not _anim_started:
		if anim_current_pos < anim_length * 0.5:
			_anim_started = true
		return

	if anim_current_pos >= anim_length - delta:
		_exit_state("idle")

func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
