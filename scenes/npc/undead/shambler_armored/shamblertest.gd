extends CharacterBody3D

var SPEED: float = 0.0
var direction = Vector3()
var random_patrol_range = -20

@onready var anim_player: AnimationPlayer = $"w(3)/AnimationPlayer"
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

func _ready() -> void:
	await get_tree().process_frame
	var random_vector3 = Vector3(global_position.x - random_patrol_range,global_position.y - random_patrol_range, global_position.z - random_patrol_range)
	var random_pos = NavigationServer3D.map_get_closest_point(get_tree().current_scene.get_world_3d().get_navigation_map(),random_vector3)
	navigation_agent.set_target_position(random_pos)

func _physics_process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z),10*delta)
	direction = navigation_agent.get_next_path_position() - global_transform.origin
	direction = direction.normalized()
	
	SPEED = (anim_player.get_root_motion_position() / delta).length()
	velocity = SPEED * direction
	if !is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity")
	move_and_slide()
