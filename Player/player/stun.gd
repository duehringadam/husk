extends Node

@export var state_chart: StateChart
@export var hands: Marker3D
@export var animation_tree: AnimationTree
@export var left_bone_attach: BoneAttachment3D
@export var right_bone_attach: BoneAttachment3D
@onready var stun_sfx: AudioStreamPlayer3D = $"../../../../../stunSFX"
@onready var stun_timer: Timer = $"../stunTimer"

var _has_exited: bool = true

func _on_stun_state_entered() -> void:
	_has_exited = false
	stun_timer.stop()
	
	state_chart.set_expression_property("can_transition", false)
	animation_tree.set("parameters/conditions/stagger", true)
	
	if left_bone_attach.get_child_count() > 0:
		left_bone_attach.get_child(0).deactivate()
	if right_bone_attach.get_child_count() > 0:
		right_bone_attach.get_child(0).activate(false)
		
	SignalBus.emit_signal("is_blocking", false)
	stun_sfx.pitch_scale = randf_range(0.8, 1.2)
	stun_sfx.play()
	stun_timer.start()
	
	if hands.offhand_weapon == null:
		if hands.bone_attachment.get_child_count() > 0:
			var _weapon = hands.bone_attachment.get_child(0)
		animation_tree.set("parameters/mainhandBlockBlendTree/Transition/transition_request", "stun")
	else:
		if hands.left_bone_attachment.get_child_count() > 0:
			var _weapon = hands.left_bone_attachment.get_child(0)
		animation_tree.set("parameters/offhandActivateBlendTree/Transition/transition_request", "stun")

func _on_stun_state_exited() -> void:
	_has_exited = true
	stun_timer.stop()
	animation_tree.set("parameters/conditions/stagger", false)
	GamePiecesEventBus.slow_player_requested(0)
	Global.player.can_move = true

func _on_stun_state_physics_processing(_delta: float) -> void:
	if _has_exited:
		return
	GamePiecesEventBus.slow_player_requested(10)

func _on_stun_timer_timeout() -> void:
	if _has_exited:
		return
	_exit_state("idle")

func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
