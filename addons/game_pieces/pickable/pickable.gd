class_name Pickable
extends RigidBody3D

@export var pull_force: float = 15
@export var throw_power: float = 10
@export var interaction_context_when_grabbed: int = 1
@export var change_distance_interaction: Interaction
@export var release_distance: float = 4.0
@export_range(0,1.0) var hold_duration: float = 0.3
var press_to_grab: bool = false

@export var throwable_mesh: MeshInstance3D
@export var throwable: RigidBody3D
@export var damage_component: DamageComponent
@export var shattered_mesh: PackedScene
@export var break_sound: AudioStream
@export var health_component: HealthComponent
@export var hurtbox: hurtbox_component
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var _interaction_controller: InteractionController = null
var _is_grabbed: bool:
	get(): return _interaction_controller != null
var _initial_basis: Basis
var _position_offset: float = 1.0
var _initial_position: Vector3 = Vector3.ZERO
var _min_offset: float = 0.65
var _max_offset: float = 1.65
var _is_rotating: bool = false
var _delay_timer: Tween = null
var hold_time: float
var holding_input = false
var shattered_mesh_add
var is_thrown: bool = false
var telekinesis_grabbed: bool = false
const MAX_DAMAGE_SCALE_VELOCITY: float = 30
const MIN_DAMAGE_SCALE_VELOCITY: float = 10
var _grab_button_released: bool = false
var _current_colliders := {}

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	
	if shattered_mesh:
		shattered_mesh_add = shattered_mesh.instantiate()
	if hurtbox:
		if !hurtbox.is_connected("damage_taken", _on_hurtbox_component_damage_taken):
			hurtbox.connect("damage_taken", _on_hurtbox_component_damage_taken)
	if !self.is_in_group("throwable"):
		self.add_to_group("throwable")
	if !self.is_in_group("disable_collision_while_grabbed"):
		self.add_to_group("disable_collision_while_grabbed")

func _on_sleeping_state_changed() -> void:
	if sleeping:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	else:
		reset_physics_interpolation()
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	if _is_grabbed:
		var ray_cast: RayCast3D = _interaction_controller.get_parent()
		var distance_to_player: float = ray_cast.global_position.distance_to(global_position)
		if distance_to_player > release_distance * _position_offset:
			_released(_interaction_controller)
	if linear_velocity.length() >= 5 && !is_thrown:
		damage_component.monitorable = true
		damage_component.monitoring = true
		for i in damage_component.damage_types:
			damage_component.damage_types[i] = clampf(linear_velocity.length()/MAX_DAMAGE_SCALE_VELOCITY, MIN_DAMAGE_SCALE_VELOCITY, MAX_DAMAGE_SCALE_VELOCITY)
			damage_component.stance_damage_value = clampf(linear_velocity.length()/MAX_DAMAGE_SCALE_VELOCITY, 0.0, 1.0)
	if linear_velocity.length() < 5 && !is_thrown:
		damage_component.monitorable = false
		damage_component.monitoring = false
	if linear_velocity.length() < 3 && is_thrown:
		damage_component.monitorable = false
		damage_component.monitoring = false
		
func _integrate_forces(_state: PhysicsDirectBodyState3D) -> void:
	var seen := {}

	for i in _state.get_contact_count():
		var collider := _state.get_contact_collider_object(i)
		seen[collider] = true

		if not _current_colliders.has(collider):
			var global_pos := _state.get_contact_collider_position(i)
			var local_normal := _state.get_contact_local_normal(i)
			var impulse := _state.get_contact_impulse(i)

			var global_normal := local_normal * -1

			_collision_started(collider, global_pos, global_normal, impulse)

	_current_colliders = seen
	
	if not _is_grabbed: return
	
	var reference_node: Node3D = _interaction_controller.get_parent()
	
	# Calculate linear velocity
	var hand_position: Vector3 = reference_node.to_global(_initial_position * _position_offset)
	var move_distance: float = global_position.distance_to(hand_position)
	var velocity: Vector3 = global_position.direction_to(hand_position) * (pull_force / mass) * move_distance
	linear_velocity = velocity

	
	# Calculate angular velocity
	var target_basis: Basis = reference_node.global_transform.basis * _initial_basis #Basis.looking_at(target_rotation, reference_node.global_basis.y)
	# Get rotational difference as quaternion
	var quaternion_current: Quaternion = global_transform.basis.get_rotation_quaternion()
	var quaternion_target: Quaternion = target_basis.get_rotation_quaternion()
	var quaternion_diff: Quaternion = quaternion_target * quaternion_current.inverse()
	if quaternion_diff.dot(Quaternion.IDENTITY) < 0:
		quaternion_diff = -quaternion_diff  # ensure shortest path
	
	# Convert to axis-angle
	var angle: float = quaternion_diff.get_angle()
	if angle > 0.001 and angle < PI:
		var axis: Vector3 = quaternion_diff.get_axis()
		angular_velocity = axis * (angle  * (pull_force / (mass * 100))) / 0.01
	else:
		angular_velocity = Vector3.ZERO


func _collision_started(collider: Node3D, position: Vector3, normal: Vector3, impulse: Vector3):
	if collider == null: return
	ImpactMgr.spawn(self, position, normal, impulse)
	ImpactMgr.spawn(collider, position, normal, impulse)

func _input(event: InputEvent) -> void:
	if not _is_rotating or event is not InputEventMouseMotion: return
	var mouse_event: InputEventMouseMotion = event
	var offset: Basis = Basis()
	offset = offset.rotated(Vector3.RIGHT, deg_to_rad(mouse_event.relative.y))
	offset = offset.rotated(Vector3.UP, deg_to_rad(mouse_event.relative.x))
	
	_initial_basis = offset * _initial_basis


func _while_grabbed(controller: InteractionController) -> void:
	if _interaction_controller != null: 
		if press_to_grab and _grab_button_released and !telekinesis_grabbed: _released(controller)
		return
	# Again cool down to avoid player flying off
	damage_component.collision_mask = 12
	if _delay_timer != null and _delay_timer.is_running(): return
	_interaction_controller = controller
	_interaction_controller.grab_object(self)
	apply_central_force(Vector3.ONE)
	_position_offset = 1.0
	var reference_node: Node3D = _interaction_controller.get_parent()
	_initial_basis = reference_node.global_transform.basis.inverse() * global_transform.basis
	_initial_position = reference_node.to_local(global_position)
	InteractionContainer.from(self).enable(interaction_context_when_grabbed)
	
	$PickupSound.play()
	# Bring it closer to reference node but with a delay to avoid player flying off
	_delay_timer = create_tween()
	_delay_timer.tween_interval(.1)
	await _delay_timer.finished
	_initial_position *= 0.8

func telekinesis_grab(controller: InteractionController):
	if _interaction_controller != null: 
		if press_to_grab and _grab_button_released: _released(controller)
		return
	# Again cool down to avoid player flying off
	if _delay_timer != null and _delay_timer.is_running(): return
	telekinesis_grabbed = true
	damage_component.collision_mask = 12
	_interaction_controller = controller
	_interaction_controller.grab_object(self)
	apply_central_force(Vector3.ONE)
	_position_offset = 1.0
	var reference_node: Node3D = _interaction_controller.get_parent()
	_initial_basis = reference_node.global_transform.basis.inverse() * global_transform.basis
	_initial_position = reference_node.to_local(global_position)
	InteractionContainer.from(self).enable(interaction_context_when_grabbed)
	set_transparency(self,.65)
	$PickupSound.play()
	# Bring it closer to reference node but with a delay to avoid player flying off
	_delay_timer = create_tween()
	_delay_timer.tween_interval(.1)
	await _delay_timer.finished
	_initial_position *= 0.8

func _released(_c: InteractionController) -> void:
	if _c != _interaction_controller: return
	if _interaction_controller == null: return
	if press_to_grab and not _grab_button_released: 
		_grab_button_released = true
		return
	_grab_button_released = false
	if _delay_timer != null: 
		_delay_timer.kill()
	if !is_thrown:
		telekinesis_grabbed = false
	damage_component.collision_mask = 13
	$PickupSound.stop()
	_delay_timer = create_tween()
	_delay_timer.tween_interval(0.3)
	_interaction_controller.release_grabbed()
	_interaction_controller = null
	InteractionContainer.from(self).enable()
	GamePiecesEventBus.request_camera_lock(false)
	set_transparency(self, 0.0)


func _on_change_distance(controller: InteractionController) -> void:
	if controller != _interaction_controller: return
	_position_offset += change_distance_interaction.control.value() * 0.1
	_position_offset = clampf(_position_offset, _min_offset, _max_offset)


func _while_rotating(controller: InteractionController) -> void:
	if controller != _interaction_controller: return
	_is_rotating = true
	GamePiecesEventBus.request_camera_lock(true)


func _stopped_rotating(controller: InteractionController) -> void:
	if controller != _interaction_controller: return
	_is_rotating = false
	GamePiecesEventBus.request_camera_lock(false)


func _on_throw(controller: InteractionController) -> void:
	if controller != _interaction_controller: return
	is_thrown = true
	if telekinesis_grabbed:
		damage_component.source = Global.player
	damage_component.monitorable = true
	damage_component.monitoring = true
	damage_component.stance_damage_value = 1.0
	_released(controller)
	InteractionContainer.from(self).disable() # Disable interactions while throwing
	var reference_node: Node3D = controller.get_parent()
	var hand_position: Vector3 = reference_node.to_global(_initial_position * _position_offset)
	var direction: Vector3 = reference_node.global_position.direction_to(hand_position)
	apply_impulse(direction * throw_power)
	await get_tree().process_frame
	InteractionContainer.from(self).enable()


func set_transparency(object: Node, value: float) -> void:
	throwable_mesh.transparency = value


func _on_rigidbody_entered(body: Node) -> void:
	if throwable.linear_velocity.length() > 3 and body.collision_layer == 2:
		if health_component:
			health_component.modify_health(-(throwable.linear_velocity.length()))
	if telekinesis_grabbed && is_thrown:
		if health_component:
			health_component.died.emit()

func break_object():
	if shattered_mesh:
		get_tree().current_scene.add_child(shattered_mesh_add)
		shattered_mesh_add.global_transform = self.global_transform
		shattered_mesh_add.break_mesh(throwable.linear_velocity, throwable_mesh.get_surface_override_material(0))
		AudioManager.play_sound(break_sound, self.global_position, 0)
		get_tree().create_timer(.05).timeout.connect(func(): _is_rotating = false; GamePiecesEventBus.request_camera_lock(false); self.queue_free())


func _on_health_component_died() -> void:
	break_object()


func _on_hurtbox_component_damage_taken(actual: float, source: DamageComponent, hit_dir: Vector3) -> void:
	pass
	#apply_central_impulse((self.global_position- source.global_position) * mass * 5)


func _on_status_effect_component_status_activated(effects: Array[status_effect]) -> void:
	for i in effects:
		if i.effect_type == Global.STATUS_TYPE.BURNING:
			await get_tree().create_timer(5).timeout
			_on_health_component_died()
