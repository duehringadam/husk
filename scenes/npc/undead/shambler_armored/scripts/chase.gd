extends Node

@export var attack_range: float = 2.5
@export var lose_sight_range: float = 15.0

@export var run_range: float = 10.0
@export var walk_range: float = 5.0
@export var source_npc: npc
@export var animation_tree: AnimationTree
@export var state_chart: StateChart

var target
var nav_agent: NavigationAgent3D
var tree_root: AnimationNodeStateMachine

func _on_chase_state_entered() -> void:
	source_npc.activate_mainhand_weapon(false)
	if source_npc.has_shield:
		animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"] = Vector2(0.0,-1.0)
	
	target = source_npc.target
	nav_agent = source_npc.navigation_agent
	animation_tree.set("parameters/conditions/idle", false)
	animation_tree.set("parameters/conditions/walk", true)
	attack_range = source_npc.main_weapon.main_weapon_range


func _on_chase_state_exited() -> void:
	animation_tree.set("parameters/conditions/run", false)


func _on_chase_state_physics_processing(delta: float) -> void:
	if not target or not is_instance_valid(target):
		state_chart.send_event("idle")
		return
	
	if !source_npc.right_arm:
		state_chart.send_event("back_away")

	animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].y = lerpf(animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].y, 1.0, delta * 10)
	animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].x = lerpf(animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].x, 0.0, delta * 10)
	if source_npc.has_shield:
		animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].y = lerpf(animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].y, 1.0, delta * 10)
		animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].x = lerpf(animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].x, 0.0, delta * 10)

	var dist_to_target: float = source_npc.global_position.distance_to(target.global_position)
	if dist_to_target >= run_range:
		animation_tree.set("parameters/conditions/run", true)
		animation_tree.set("parameters/conditions/walk", false)
	elif dist_to_target <= walk_range:
		animation_tree.set("parameters/conditions/run", false)
		animation_tree.set("parameters/conditions/walk", true)


	var nav_map: RID = source_npc.get_world_3d().get_navigation_map()
	var target_pos: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, target.global_position)
	source_npc.navigation_agent.set_target_position(target_pos)
	var is_inside_navmesh: bool = target_pos.distance_to(target.global_position) < 1.0


	var next_path_pos: Vector3 = source_npc.navigation_agent.get_next_path_position()
	var move_dir: Vector3 = next_path_pos - source_npc.global_position
	move_dir.y = 0.0

	if move_dir.length_squared() > 0.0001:
		move_dir = move_dir.normalized()
		source_npc.direction = move_dir
		source_npc.rotation.y = lerp_angle(source_npc.rotation.y, atan2(move_dir.x, move_dir.z), 10.0 * delta)
	else:
		move_dir = Vector3.ZERO
		source_npc.direction = Vector3.ZERO

	var rm_pos: Vector3 = animation_tree.get_root_motion_position()
	var chase_speed: float = Vector2(rm_pos.x, rm_pos.z).length() / delta

	source_npc.navigation_agent.set_velocity(move_dir * chase_speed)

	if !is_inside_navmesh:
		state_chart.send_event("back_away")
	else:
		source_npc.navigation_agent.set_target_position(target_pos)
	
	if !source_npc.navigation_agent.is_target_reachable():
		state_chart.send_event("back_away")
	
	if source_npc.global_position.distance_to(target.global_position) <= attack_range && source_npc.right_arm:
		state_chart.send_event("attack")
		
	elif source_npc.global_position.distance_to(target.global_position) > attack_range && !source_npc.right_arm:
		state_chart.send_event("back_away")
		
	if source_npc.global_position.distance_to(target.global_position) >= lose_sight_range:
		state_chart.send_event("idle")
