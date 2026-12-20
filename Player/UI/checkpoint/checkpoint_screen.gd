extends Control

signal is_open(value: bool)

func _on_level_up_pressed() -> void:
	pass # Replace with function body.

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_exit_pressed()
	if event.is_action_pressed("inventory"):
		_on_exit_pressed()

func _on_exit_pressed() -> void:
	get_viewport().set_input_as_handled()
	self.hide()
	is_open.emit(false)
	self.process_mode = Node.PROCESS_MODE_DISABLED
	GamePiecesEventBus.emit_signal("camera_lock_requested", false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Global.player.can_attack = true
	Global.player.can_move = true
	Global.player.can_jump = true
	

func show_menu(checkpoint_id: String):
	get_viewport().set_process_unhandled_input(true)
	self.show()
	is_open.emit(true)
	process_mode = Node.PROCESS_MODE_INHERIT
	GamePiecesEventBus.emit_signal("camera_lock_requested", true)
	SignalBus.emit_signal("player_full_restore")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Global.player.can_attack = false
	Global.player.can_move = false
	Global.player.can_jump = false
	SaveConfig.set_config("Location", "Saved Checkpoint", checkpoint_id)
	SaveConfig.set_config("Player_stats", "Saved Stats", Global.player.player_stats)
	SaveConfig.set_config("Enemy_list", "Saved Enemies", "lorem ipsum")
