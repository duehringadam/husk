class_name DynamicHitReactionComponent
extends Node3D

@export var health_component: HealthComponent
@export var physical_bone_simulator: PhysicalBoneSimulator3D
@export var skeleton: Skeleton3D
@export var knocked_back_state: AtomicState
@export var knocked_down_state: AtomicState
@export_range(0.0, 1.0) var neighbor_impulse_falloff: float = 0.45

var _active_bones: Array[StringName] = []
var _physical_bone_map: Dictionary = {}
var _is_reacting: bool = false
var _hit_blend: float = 0.0
const ANCHOR_BONES: Array[StringName] = [&"pelvis", &"root", &"spine_01", &"spine_02"]

func _ready() -> void:
	for i in physical_bone_simulator.get_children():
		if i is PhysicalBone3D:
			_physical_bone_map[i.bone_name] = i
			i.tree_exiting.connect(_on_limb_severed.bind(i.bone_name))
	if !knocked_back_state.is_connected("state_entered", cancel_hit_reaction):
		knocked_back_state.connect("state_entered", cancel_hit_reaction)
	#if !knocked_down_state.is_connected("state_entered", cancel_hit_reaction):
		#knocked_down_state.connect("state_entered", cancel_hit_reaction)

func _on_limb_severed(bone_name: StringName):
	_physical_bone_map.erase(bone_name)
	_active_bones.erase(bone_name)

func _physics_process(delta: float) -> void:
	if not _is_reacting:
		return

	_apply_pose_matching_forces(delta)
	
	for bone_name: StringName in _active_bones:
		var bone = _physical_bone_map.get(bone_name)
		if is_instance_valid(bone):
			bone.linear_velocity = bone.linear_velocity.limit_length(6)
			bone.angular_velocity = bone.angular_velocity.limit_length(6)
			
	_hit_blend = move_toward(_hit_blend, 0.0, 3.0 * delta)
	physical_bone_simulator.influence = _hit_blend

	if _hit_blend <= 0.001:
		_hit_blend = 0
		for bone_name: StringName in _active_bones:
			var bone = _physical_bone_map.get(bone_name)
			if is_instance_valid(bone):
				bone.linear_velocity = Vector3.ZERO
				bone.angular_velocity = Vector3.ZERO
		_is_reacting = false
		_active_bones.clear()
		physical_bone_simulator.physical_bones_stop_simulation()
		physical_bone_simulator.active = true
		physical_bone_simulator.influence = 1.0
		

func hit_react(bone_name: StringName,hit_dir: Vector3, hit_position: Vector3 = Vector3.ZERO) -> void:
	if health_component.current_health <= 0:
		return
	if physical_bone_simulator.is_simulating_physics() and not _is_reacting:
		return
	if not _physical_bone_map.has(bone_name):
		return
	if _is_reacting: return
	
	var hit_group: Dictionary = _get_bone_and_neighbors(bone_name)

	if not _is_reacting:
		_active_bones.assign(hit_group.keys())
		physical_bone_simulator.active = true
		physical_bone_simulator.physical_bones_start_simulation(_active_bones)
	else:
		var needs_restart: bool = false
		for b in hit_group:
			if b not in _active_bones:
				_active_bones.append(b)
				needs_restart = true
		if needs_restart:
			physical_bone_simulator.physical_bones_start_simulation(_active_bones)

	_is_reacting = true
	_hit_blend = 1.0
	physical_bone_simulator.influence = 1.0
	
	for b_name: StringName in hit_group.keys():
		var depth: int = hit_group[b_name]
		var bone: PhysicalBone3D = _physical_bone_map[b_name]
		var falloff: float = pow(neighbor_impulse_falloff, depth)
		var offset: Vector3 = (hit_position - bone.global_position) if (depth == 0 and hit_position != Vector3.ZERO) else Vector3.ZERO
		bone.apply_impulse(-hit_dir.normalized() * 8 * falloff, offset)

func _get_bone_and_neighbors(target_name: StringName, max_depth: int = 2) -> Dictionary:
	var result: Dictionary = {} # StringName -> int (depth)
	var start_idx: int = skeleton.find_bone(target_name)
	if start_idx == -1:
		return result

	var visited: Dictionary = { start_idx: true }
	var queue: Array = [ [start_idx, 0] ]

	while queue.size() > 0:
		var current: Array = queue.pop_front()
		var bone_idx: int = current[0]
		var depth: int = current[1]

		var bone_name: StringName = skeleton.get_bone_name(bone_idx)
		if _physical_bone_map.has(bone_name) and bone_name not in ANCHOR_BONES:
			result[bone_name] = depth

		if depth >= max_depth:
			continue

		var parent_idx: int = skeleton.get_bone_parent(bone_idx)
		if parent_idx != -1 and not visited.has(parent_idx):
			visited[parent_idx] = true
			queue.append([parent_idx, depth + 1])

		for child_idx in skeleton.get_bone_children(bone_idx):
			if not visited.has(child_idx):
				visited[child_idx] = true
				queue.append([child_idx, depth + 1])

	return result

func _apply_pose_matching_forces(delta: float) -> void:
	for bone_name in _active_bones:
		if is_instance_valid(_physical_bone_map[bone_name]):
			var bone: PhysicalBone3D = _physical_bone_map[bone_name]
			var bone_idx: int = bone.get_bone_id()
			if bone_idx == -1:
				continue

			var target_global: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone_idx)
			var current_global: Transform3D = bone.global_transform

			var rot_diff: Quaternion = target_global.basis.get_rotation_quaternion() * current_global.basis.get_rotation_quaternion().inverse()
			if rot_diff.w < 0.0:
				rot_diff = -rot_diff

			var axis: Vector3 = rot_diff.get_axis()
			var angle: float = rot_diff.get_angle()

			if angle > 0.001:
				
				var stiffness: float = 150 * 0.25
				var damping: float = 1 * 0.4

				var torque: Vector3 = (axis * angle * stiffness) - (bone.angular_velocity * damping)
				
				var vel_delta: Vector3 = (torque * delta)
				bone.angular_velocity = (bone.angular_velocity + vel_delta)

func cancel_hit_reaction(stop_simulator: bool = true) -> void:
	_is_reacting = false
	_hit_blend = 0.0
	_active_bones.clear()
	if stop_simulator:
		physical_bone_simulator.influence = 0.0
		physical_bone_simulator.physical_bones_stop_simulation()
		physical_bone_simulator.active = false
