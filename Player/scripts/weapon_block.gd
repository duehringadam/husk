extends Node

@export var state_chart: StateChart
@export var weapon: Node3D
@export var animation_tree: AnimationTree

var _has_exited: bool = true

func _ready() -> void:
	SignalBus.connect("kick_active", on_kick)

func on_kick(value: bool) -> void:
	if value:
		_transition("kick")

func _on_block_state_entered() -> void:
	_has_exited = false
	
	state_chart.set_expression_property("can_transition", false)
	
	GamePiecesEventBus.slow_player_requested(2)
	animation_tree.set("parameters/conditions/end_block", false)
	animation_tree.set("parameters/conditions/attack", false)
	animation_tree.set("parameters/conditions/block", true)
	
	SignalBus.emit_signal("block_amount", 0)
	SignalBus.emit_signal("is_blocking", true)
	GamePiecesEventBus.request_sprint_lock(true)

func _on_block_state_exited() -> void:
	_has_exited = true
	animation_tree.set("parameters/conditions/end_block", true)
	animation_tree.set("parameters/conditions/block", false)
	
	GamePiecesEventBus.slow_player_requested(0)
	SignalBus.emit_signal("block_amount", 0)
	SignalBus.emit_signal("is_blocking", false)
	GamePiecesEventBus.request_sprint_lock(false)

func _on_block_state_physics_processing(_delta: float) -> void:
	if _has_exited:
		return

	if not Input.is_action_pressed("attack_secondary"):
		_transition("idle")
	elif Input.is_action_just_pressed("sprint"):
		_transition("idle")
	elif Global.player.stamina_component.current_stamina <= 0:
		_transition("idle")

func _transition(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)

func activate_block() -> void:
	pass
