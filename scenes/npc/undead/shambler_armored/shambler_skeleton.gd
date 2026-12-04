extends Skeleton3D

@onready var ik_hand_r: PhysicalBone3D = $PhysicalBoneSimulator3D/PhysicalBone3D
@onready var hand_r: PhysicalBone3D = $"PhysicalBoneSimulator3D/Physical Bone hand_r"
@onready var skeleton: Skeleton3D = $"."
var bone_idx

func _ready() -> void:
	bone_idx = skeleton.find_bone("hand_r")

func _physics_process(delta: float) -> void:
	if is_instance_valid(hand_r):
		ik_hand_r.global_transform = hand_r.global_transform
	else:
		var target_world_transform: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone_idx)
		ik_hand_r.global_transform = target_world_transform
