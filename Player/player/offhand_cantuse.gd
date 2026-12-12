extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

func _on_offhand_cantuse_state_entered() -> void:
	bone_attach.get_child(0).deactivate()
	animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "cant_use")
	var anim_length = animation_tree.get("parameters/offhandActivateBlendTree/output/current_length")
	var anim_current_pos = animation_tree.get("parameters/offhandActivateBlendTree/output/current_position")
	
	var time_left = anim_length - anim_current_pos
	await get_tree().create_timer(time_left).timeout
	state_chart.send_event("idle")


func _on_offhand_cantuse_state_exited() -> void:
	pass # Replace with function body.


func _on_offhand_cantuse_state_physics_processing(delta: float) -> void:
	pass # Replace with function body.
