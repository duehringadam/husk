class_name ItemWorldModel
extends Pickable

@export var item_to_loot: item
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D

var target_basis
var uid_string:String
var is_dropped: bool = false

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	assert(item_to_loot != null, "Item resource cannot be null!")
	if !self.is_in_group("throwable"):
		self.add_to_group("throwable")
	if !self.is_in_group("disable_collision_while_grabbed"):
		self.add_to_group("disable_collision_while_grabbed")
	if shattered_mesh:
		shattered_mesh_add = shattered_mesh.instantiate()
	if item_to_loot:
		item_to_loot.item_dropped_scene_path = get_scene_file_path()
	if !is_dropped:
		uid_string = item_to_loot.unique_id
		var global_item_stored = Global.non_respawnable_items.has(uid_string)
		if global_item_stored == true:
			self.queue_free()
	
func _on_sleeping_state_changed() -> void:
	if sleeping:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	else:
		reset_physics_interpolation()
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	if holding_input:
		hold_time = clampf(hold_time + delta, 0 , hold_duration)
	else:
		hold_time = 0
	if _is_grabbed:
		var ray_cast: RayCast3D = _interaction_controller.get_parent()
		var distance_to_player: float = ray_cast.global_position.distance_to(global_position)
		if distance_to_player > release_distance * _position_offset:
			_released(_interaction_controller)
	if linear_velocity.length() > 6:
		damage_component.monitorable = true
		damage_component.monitoring = true
	else:
		damage_component.monitorable = false
		damage_component.monitoring = false


func _integrate_forces(_state: PhysicsDirectBodyState3D) -> void:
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


func _input(event: InputEvent) -> void:
	if not _is_rotating or event is not InputEventMouseMotion: return
	var mouse_event: InputEventMouseMotion = event
	var offset: Basis = Basis()
	offset = offset.rotated(Vector3.RIGHT, deg_to_rad(mouse_event.relative.y))
	offset = offset.rotated(Vector3.UP, deg_to_rad(mouse_event.relative.x))
	
	_initial_basis = offset * _initial_basis


func _while_grabbed(controller: InteractionController) -> void:
	holding_input = true
	if hold_time < hold_duration: return
	if _interaction_controller != null: return
	# Again cool down to avoid player flying off
	if _delay_timer != null and _delay_timer.is_running(): return
	_interaction_controller = controller
	_interaction_controller.grab_object(self)
	apply_central_force(Vector3.ONE)
	_position_offset = 1.0
	var reference_node: Node3D = _interaction_controller.get_parent()
	_initial_basis = reference_node.global_transform.basis.inverse() * global_transform.basis
	_initial_position = reference_node.to_local(global_position)
	InteractionContainer.from(self).enable(interaction_context_when_grabbed)
	#set_transparency(self, 0.35)
	#$PickupSound.play()
	# Bring it closer to reference node but with a delay to avoid player flying off
	_delay_timer = create_tween()
	_delay_timer.tween_interval(.1)
	await _delay_timer.finished
	_initial_position *= 0.8


func _released(_c: InteractionController) -> void:
	holding_input = false
	if hold_time < hold_duration:
		loot_object()
	else:
		if _c != _interaction_controller: return
		if _interaction_controller == null: return
		if _delay_timer != null: 
			_delay_timer.kill()
		_delay_timer = create_tween()
		_delay_timer.tween_interval(0.3)
		_interaction_controller.release_grabbed()
		_interaction_controller = null
		InteractionContainer.from(self).enable()
		GamePiecesEventBus.request_camera_lock(false)
		#set_transparency(self, 0.0)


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


func set_transparency(object: Node, value: float) -> void:
	for child in object.get_children(true):
		if child is not MeshInstance3D: 
			set_transparency(child, value)
			continue
		var mesh: MeshInstance3D = child
		mesh.transparency = value

func _on_rigidbody_entered(body: Node) -> void:
	if throwable.linear_velocity.length() > 3 and body.collision_layer == 2:
		health_component.modify_health(-(throwable.linear_velocity.length()))

func break_object():
	if shattered_mesh:
		get_tree().current_scene.add_child(shattered_mesh_add)
		shattered_mesh_add.global_transform = self.global_transform
		shattered_mesh_add.break_mesh(throwable.linear_velocity, throwable_mesh.get_surface_override_material(0))
		AudioManager.play_sound(break_sound, self.global_position, 0)
		get_tree().create_timer(.05).timeout.connect(func(): self.queue_free())


func _on_health_component_died() -> void:
	break_object()

func loot_object():
	AudioManager.play_sound_non_positional(load("res://sfx/UI/husk pickup prototype 2.wav"),15)
	SignalBus.emit_signal("item_interact", item_to_loot)
	if !is_dropped:
		item_to_loot.update_unique_id()
		Global.non_respawnable_items[uid_string] = true
	collision_shape_3d.disabled = true
	var tween = get_tree().create_tween()
	tween.set_parallel()
	tween.tween_property(self, "global_position", Global.player.enemy_look_at.global_position, .25).set_trans(Tween.TRANS_CIRC)
	tween.tween_property(throwable_mesh, "transparency", 1, .25).set_trans(Tween.TRANS_CIRC)
	await tween.finished
	self.queue_free()

func equip_item():
	match item_to_loot.item_type:
			ItemEquippableType.ITEM_EQUIPPABLE_TYPES.WEAPON:
				if Global.player.mainhand.bone_attachment.get_child_count() <= 0:
					Global.player.mainhand.weapon = item_to_loot
			ItemEquippableType.ITEM_EQUIPPABLE_TYPES.OFFHAND:
				if Global.player.mainhand.bone_attachment.get_child_count() > 0:
					if !Global.player.mainhand.weapon.two_handed:
						Global.player.offhand.weapon = item_to_loot
				else:
					Global.player.offhand.weapon = item_to_loot
			ItemEquippableType.ITEM_EQUIPPABLE_TYPES.ARMOR:
				pass
			ItemEquippableType.ITEM_EQUIPPABLE_TYPES.JEWELRY:
				pass
