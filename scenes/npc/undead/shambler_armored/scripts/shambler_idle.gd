extends Node

@export var source_npc: npc
@export var animation_tree: AnimationTree
@export var state_chart: StateChart

func _on_idle_state_entered() -> void:
	source_npc.activate_mainhand_weapon(false)
	source_npc.navigation_agent.set_velocity(Vector3.ZERO)
	animation_tree.active = true
	animation_tree.set("parameters/conditions/idle", true)
	animation_tree.set("parameters/conditions/walk", false)
	if source_npc.can_roam:
		state_chart.send_event("move")
	


func _on_idle_state_exited() -> void:
	pass # Replace with function body.


func _on_idle_state_physics_processing(delta: float) -> void:
	if source_npc.target != null:
		state_chart.send_event("chase")


func _on_vision_area_max_aggro(aggro_amount: float, aggro_position: Node3D) -> void:
	if aggro_amount >= 1.0:
		source_npc.target = aggro_position
		state_chart.send_event("chase")


func _on_approach_detector_rapid_approach_detected() -> void:
	source_npc.target = Global.player
	state_chart.send_event("chase")
