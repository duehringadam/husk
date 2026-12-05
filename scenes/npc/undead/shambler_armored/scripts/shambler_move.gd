extends Node

@export var source_npc: npc
@export var animation_tree: AnimationTree
@export var state_chart: StateChart

var is_patrolling := false
var target_pos
var timer

func _ready() -> void:
	timer = Timer.new()
	add_child(timer)
	timer.one_shot = true
	timer.wait_time = 7
	timer.timeout.connect(end_patrol)

func _on_move_state_entered() -> void:
	is_patrolling = false
	animation_tree.set("parameters/conditions/idle", false)
	animation_tree.set("parameters/conditions/walk", true)
	timer.start()

func _on_move_state_exited() -> void:
	pass # Replace with function body.


func _on_move_state_physics_processing(delta: float) -> void:
	if not is_patrolling:
		var random_offset: Vector3 = Vector3(
			randf_range(-10.0, 10.0),
			0.0,
			randf_range(-10.0, 10.0)
		)
		var nav_map: RID = source_npc.get_world_3d().get_navigation_map()
		var random_pos: Vector3 = NavigationServer3D.map_get_closest_point(
			nav_map,
			source_npc.global_position + random_offset
		)
		
		source_npc.navigation_agent.set_target_position(random_pos)
		target_pos = random_pos
		is_patrolling = true
		return 

	if not source_npc.navigation_agent.is_target_reachable():
		is_patrolling = false
		source_npc.navigation_agent.set_velocity(Vector3.ZERO)
		timer.stop()
		state_chart.send_event("idle")
		return

	if source_npc.global_position.distance_to(target_pos) <= 1.0 or source_npc.navigation_agent.is_navigation_finished():
		is_patrolling = false
		source_npc.navigation_agent.set_velocity(Vector3.ZERO)
		timer.stop()
		state_chart.send_event("idle")
		return

	animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].y = lerpf(
		animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].y, 1.0, delta * 10.0
	)
	animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].x = lerpf(
		animation_tree["parameters/walkBlendTree/walkBlend/blend_position"].x, 0.0, delta * 10.0
	)
	if source_npc.has_shield:
		animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].y = lerpf(
			animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].y, 1.0, delta * 10.0
		)
		animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].x = lerpf(
			animation_tree["parameters/walkBlendTree/shieldWalkBlend/blend_position"].x, 0.0, delta * 10.0
		)

	if source_npc.global_position.distance_to(target_pos) > 5.0 and source_npc.aggro >= 1.0:
		animation_tree.set("parameters/conditions/run", true)
		animation_tree.set("parameters/conditions/walk", false)
	else:
		animation_tree.set("parameters/conditions/run", false)
		animation_tree.set("parameters/conditions/walk", true)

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
	var patrol_speed: float = Vector2(rm_pos.x, rm_pos.z).length() / delta

	source_npc.navigation_agent.set_velocity(move_dir * patrol_speed)


func end_patrol():
	if !source_npc.navigation_agent.is_navigation_finished():
		is_patrolling = false
		timer.stop()
		state_chart.send_event("idle")

func _on_vision_area_max_aggro(aggro_amount: float, aggro_position: Node3D) -> void:
	if aggro_amount >= 1.0:
		source_npc.target = aggro_position
		state_chart.send_event("chase")
