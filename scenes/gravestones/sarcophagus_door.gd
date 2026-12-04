extends Porticullis

func interact(controller: InteractionController) -> void:
	var node3D: Node3D = controller.get_parent()
	var interact_pos: Vector3 = node3D.global_position
	
	if is_closed:
		return open(interact_pos)
	else:
		return close()

func open(interact_pos: Vector3 = Vector3.BACK) -> void:
	if !locked:
		open_sfx.play()
		disable_collision_shapes = true
		_swing()
	#else:
		#doorlocked.play()

func _swing() -> void:
	if swing_tween:
		swing_tween.kill()
	swing_tween = create_tween()
	swing_tween.finished.connect(_on_tween_finished)
	
	swing_tween.tween_property(self, "position:x", position.x - 5.0, 8)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
