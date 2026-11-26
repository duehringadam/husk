extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

func _on_kick_state_entered() -> void:
	animation_tree.set("parameters/conditions/kick", true)
	var anim_length = animation_tree.get("parameters/kickBlendTree/output/current_length")
	
	var time_left = anim_length
	
	await get_tree().create_timer(time_left).timeout
	animation_tree.set("parameters/conditions/kick", false)
	state_chart.send_event("idle")


func _on_kick_state_exited() -> void:
	pass


func _on_kick_state_physics_processing(delta: float) -> void:
	pass # Replace with function body.
