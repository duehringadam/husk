extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

var _has_exited: bool = false
var _elapsed_time: float = 0.0

func _on_kick_state_entered() -> void:
	_has_exited = false
	_elapsed_time = 0.0
	if not animation_tree.active:
		_exit_state.call_deferred("idle")
		return
	animation_tree.set("parameters/conditions/kick", true)

func _on_kick_state_exited() -> void:
	_has_exited = true
	animation_tree.set("parameters/conditions/kick", false)

func _on_kick_state_physics_processing(delta: float) -> void:
	if _has_exited:
		return

	_elapsed_time += delta

	var anim_length = animation_tree.get("parameters/kickBlendTree/output/current_length")
	var anim_current_pos = animation_tree.get("parameters/kickBlendTree/output/current_position")

	if anim_length == null or anim_length <= 0.0:
		if _elapsed_time >= 0.5:
			_exit_state("idle")
		return

	if _elapsed_time > delta and (anim_current_pos >= anim_length - delta or _elapsed_time >= anim_length):
		_exit_state("idle")


func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
