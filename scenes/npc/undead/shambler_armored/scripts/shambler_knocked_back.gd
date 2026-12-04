extends Node

@export var source_npc: CharacterBody3D
@export var animation_tree: AnimationTree
@export var state_chart: StateChart
@export var pin_check_ray: RayCast3D
@onready var ledge_check: ShapeCast3D = %ledgeCheck
@onready var ledge_check_parent: Node3D = %ledgeCheckParent

var knockback_source
var force_direction: Vector2
var kb_amount
var kb_source
func _ready() -> void:
	animation_tree["parameters/playback"].connect("state_finished", _anim_finished)

func _on_knocked_back_state_entered() -> void:
	source_npc.navigation_agent.avoidance_enabled = false
	source_npc.physical_bone_simulator.influence = 0.0
	animation_tree.set("parameters/conditions/stagger", true)
	kb_source = state_chart.get_expression_property("knockback_source")
	if kb_source:
		force_direction = Vector2(kb_source.global_position.z - ledge_check_parent.global_position.z, kb_source.global_position.x - ledge_check_parent.global_position.x)
		ledge_check_parent.rotation.y = force_direction.angle()
	
	if ledge_check.is_colliding():
		for i in ledge_check.get_collision_count():
			var collider = ledge_check.get_collider(i)
			if !is_instance_valid(collider): return
			if collider.owner.is_in_group("traps"):
				if kb_source:
					knockback_source = kb_source
					var kb :Vector3 = kb_source.global_position - source_npc.global_position
					var kb_dir = kb.normalized()
					kb_dir.y = 0
					kb_amount = -kb_dir
					state_chart.set_expression_property("knockback_dir", kb_amount)
					animation_tree.set("parameters/conditions/stagger", false)
					state_chart.send_event("knocked_down")
	else:
		if kb_source:
					var kb :Vector3 = kb_source.global_position - source_npc.global_position
					var kb_dir = kb.normalized()
					kb_dir.y = 0
					kb_amount = -kb_dir 
					state_chart.set_expression_property("knockback_dir", kb_amount)
					animation_tree.set("parameters/conditions/stagger", false)
					state_chart.send_event("knocked_down")
	
	if kb_source:
		var kb :Vector3 = kb_source.global_position - source_npc.global_position
		var kb_dir = kb.normalized()
		kb_dir.y = 0
		kb_amount = -kb_dir
		state_chart.set_expression_property("knockback_dir", kb_amount)
		knockback_source = kb_source
	else:
		var kb :Vector3 = kb_source.global_position - source_npc.global_position
		var kb_dir = kb.normalized()
		kb_dir.y = 0
		kb_amount = -kb_dir
		state_chart.set_expression_property("knockback_dir", kb_amount)
		knockback_source = kb_source


func _on_knocked_back_state_exited() -> void:
	source_npc.physical_bone_simulator.active = true
	source_npc.physical_bone_simulator.influence = 1.0


func _on_knocked_back_state_physics_processing(delta: float) -> void:
	var rm_pos: Vector3 = animation_tree.get_root_motion_position()
	var rm_distance: float = Vector2(rm_pos.x, rm_pos.z).length()
	
	if rm_distance <= 0.0001:
		source_npc.navigation_agent.set_velocity(Vector3.ZERO)
		return
	
	var nav_map: RID = source_npc.get_world_3d().get_navigation_map()
	var current_location: Vector3 = source_npc.global_position
	var retreat_pos: Vector3 = NavigationServer3D.map_get_closest_point(
		nav_map,
		current_location + (kb_amount * rm_distance)
	)
	
	source_npc.navigation_agent.set_target_position(retreat_pos)
	var desired_location: Vector3 = source_npc.navigation_agent.get_next_path_position()

	var dir: Vector3 = desired_location - current_location
	dir.y = 0.0
	var new_velocity: Vector3 = Vector3.ZERO
	if dir.length_squared() > 0.00001:
		new_velocity = dir.normalized() * (rm_distance / delta)

	new_velocity.y = 0.0
	source_npc.navigation_agent.set_velocity(new_velocity)

	if ledge_check.is_colliding():
		for i in ledge_check.get_collision_count():
			var collider = ledge_check.get_collider(i)
			if collider.owner.is_in_group("traps"):
				var kb :Vector3 = kb_source.global_position - source_npc.global_position
				var kb_dir = kb.normalized()
				kb_dir.y = 0
				kb_amount = -kb_dir
				state_chart.set_expression_property("knockback_dir", kb_amount)
				state_chart.send_event("knocked_down")
				
	else:
		state_chart.send_event("knocked_down")
		
		
func _anim_finished(state: StringName):
	if state == "KnockedBack" or state == "idleKnockedBack":
		animation_tree.set("parameters/conditions/stagger", false)
		state_chart.send_event("resume")
