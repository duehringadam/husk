extends Node

@export var source_npc: npc
@export var animation_tree: AnimationTree
@export var state_chart: StateChart
@export var attack_range: float = 2.5
@export var attack_cooldown_time: float = 5.0
@onready var attack_cooldown: Timer = %attackCooldown

var attack_tracking: bool = false
var attack_counter: int = 1

func _ready() -> void:
	animation_tree["parameters/playback"].connect("state_finished", _anim_finished)

func _on_attack_state_entered() -> void:
	source_npc.activate_mainhand_weapon(false)
	#print("ENTER:" + str(attack_cooldown.time_left))
	#if attack_cooldown.time_left > 0:
		#state_chart.send_event("back_away")
	#elif attack_cooldown.time_left <= 0:
		#attack_cooldown.wait_time = attack_cooldown_time
		#attack_cooldown.start()
		
	if !source_npc.right_arm: state_chart.send_event("idle")
	if source_npc.has_shield:
		source_npc.is_blocking = false
	attack_counter = 1
	source_npc.target = Global.player
	if source_npc.look_at_modifier:
		source_npc.look_at_modifier.target_node = Global.player.head.get_path()
	animation_tree.set("parameters/conditions/idle", false)
	animation_tree.set("parameters/conditions/walk", false)
	attack_range = source_npc.main_weapon.main_weapon_range
	
	if randf() > 0.4:
		animation_tree.set("parameters/conditions/attack", true)
	else:
		animation_tree.set("parameters/conditions/combo_attack", true)
	
func _on_attack_state_exited() -> void:
	attack_counter = 1
	animation_tree.set("parameters/conditions/combo_attack", false)
	animation_tree.set("parameters/conditions/attack", false)
	source_npc.activate_mainhand_weapon(false)

func _on_attack_state_physics_processing(delta: float) -> void:
	if not source_npc.target:
		return
		
	var look_dir: Vector3 = Global.player.global_position - source_npc.global_position
	look_dir.y = 0.0

	if attack_tracking and look_dir.length_squared() > 0.0001:
		var target_angle: float = atan2(look_dir.x, look_dir.z)
		source_npc.rotation.y = lerp_angle(source_npc.rotation.y, target_angle, 10.0 * delta)

	
	var rm_pos: Vector3 = animation_tree.get_root_motion_position()
	var attack_speed: float = Vector2(rm_pos.x, rm_pos.z).length() / delta

	if attack_speed <= 0.0001:
		source_npc.navigation_agent.set_velocity(Vector3.ZERO)
		return

	var forward_dir: Vector3 = look_dir.normalized() if look_dir.length_squared() > 0.0001 else Vector3.ZERO
	var nav_map: RID = source_npc.get_world_3d().get_navigation_map()
	var lunge_target: Vector3 = NavigationServer3D.map_get_closest_point(
		nav_map,
		source_npc.global_position + (forward_dir * 2.0)
	)

	source_npc.navigation_agent.set_target_position(lunge_target)
	var desired_location: Vector3 = source_npc.navigation_agent.get_next_path_position()
	var move_dir: Vector3 = desired_location - source_npc.global_position
	move_dir.y = 0.0

	var new_velocity: Vector3 = move_dir.normalized() * attack_speed if move_dir.length_squared() > 0.0001 else Vector3.ZERO
	source_npc.navigation_agent.set_velocity(new_velocity)

func _anim_finished(state: StringName):
	if state == "attack3":
		state_chart.send_event("back_away")

func check_distance_for_next_attack():
	attack_counter += 1
	var animation_tree_playback: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
	var tree_root: AnimationNodeStateMachine = animation_tree.tree_root
	if source_npc.global_position.distance_to(Global.player.global_position) < attack_range:
		if tree_root.has_node("attack" + str(attack_counter)):
			if source_npc.global_position.distance_to(Global.player.global_position) < attack_range:
				animation_tree_playback.travel("attack" + str(attack_counter))
			else:
				animation_tree.set("parameters/conditions/combo_attack", false)
				animation_tree.set("parameters/conditions/attack", false)
				state_chart.send_event("back_away")
		else:
			return
	else:
		animation_tree.set("parameters/conditions/combo_attack", false)
		animation_tree.set("parameters/conditions/attack", false)
		state_chart.send_event("idle")

func set_attack_value(value: bool):
	animation_tree.set("parameters/conditions/attack", value)

func update_attack_tracking(value: bool, speed = 4):
	attack_tracking = value
