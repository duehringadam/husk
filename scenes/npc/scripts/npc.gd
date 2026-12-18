class_name npc
extends CharacterBody3D

signal target_changed(target: Node3D)

@export_category("Name")
@export var npc_name: String
@export var currency_dropped: int

@export_category("Dialogue")
@export var sheet_id: String

@export_category("Misc")
@export var health_override: float

@export_category("Shop Inventory")
@export var npc_inventory: Array[item]
@export var npc_shop: Shop

@export_category("Components")
@export var physical_bone_simulator: PhysicalBoneSimulator3D
@export var animation_tree: AnimationTree
@export var hurtbox: hurtbox_component
@export var health_component: HealthComponent
@export var mesh: MeshInstance3D
@export var stance_component: StanceComponent

@export_category("Behavior")
@export var SPEED: float = 1
@export_range(0.0,1.0) var aggro := 0.0
@export var target: Node3D: set = _update_target
@export var state_chart: StateChart
@export var navigation_agent: NavigationAgent3D
@export var look_at_modifier: LookAtModifier3D
@export var head_look_at: Node3D

var left_arm := true
var right_arm := true
var leg_attached := true : set = leg_lost
var head_attached := true : set = head_lost

var direction = Vector3()
var is_leader: bool = false
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	direction = navigation_agent.get_next_path_position() - global_transform.origin
	direction = direction.normalized()
	velocity = velocity.lerp(direction * SPEED, delta * 10)
	
	if !is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity")
	_push_rigid_bodies()
	move_and_slide()

func _apply_movement(horizontal_vel: Vector3, delta: float) -> void:
	velocity.x = horizontal_vel.x
	velocity.z = horizontal_vel.z

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()
	_push_rigid_bodies()

func _push_rigid_bodies()-> void:
	if get_slide_collision_count() <= 0: return
	for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_collider() is RigidBody3D:
				var push_dir = -c.get_normal()
				var velocity_diff = self.velocity.dot(push_dir) - c.get_collider().linear_velocity.dot(push_dir)
				velocity_diff = max(0.0, velocity_diff)
				var approx_mass = 80.0
				var mass_ratio = min(1., approx_mass/c.get_collider().mass)
				var push_force = mass_ratio *  5
				c.get_collider().apply_impulse(push_dir * velocity_diff * push_force, c.get_position() - c.get_collider().global_position)
		
func leg_lost(value: bool)-> void:
	if !value:
		fall()
		
func head_lost(value: bool)-> void:
	if !value:
		_on_health_component_died()
	
func fall()-> void:
	pass

func _on_health_component_died() -> void:
	SignalBus.emit_signal("enemy_currency_dropped", currency_dropped)

func _on_stance_component_stance_broken() -> void:
	pass
	
func _update_target(value: Node3D):
	target = value
	if target is Player:
		target_changed.emit(target.head)
	

func _npc_shop_open(custom_id: Variant, custom_data: Variant):
	if npc_shop == null: return
	if custom_id == "npc_open_shop" && custom_data[0] == sheet_id:
		npc_shop.open_shop()
