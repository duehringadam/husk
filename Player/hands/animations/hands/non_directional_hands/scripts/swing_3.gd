extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

@export var attack_3_animation_resource: Resource

@onready var input_buffer: Timer = $"../inputBuffer"
@onready var end_timer: Timer = $"../endTimer"

var weapon
var check_buffer: bool = false
var block_pressed: bool = false
var _has_exited: bool = true
var attack_pressed: bool = false

func _ready() -> void:
	SignalBus.connect("kick_active", on_kick)

func on_kick(value: bool) -> void:
	if value:
		_transition("kick")

func _on_swing_3_state_entered() -> void:
	_has_exited = false
	check_buffer = false
	block_pressed = false
	
	input_buffer.stop()
	end_timer.stop()
	
	animation_tree.set("parameters/conditions/light_attack", true)
	animation_tree.set("parameters/attackBlendTree/Transition/transition_request", "attack_3")
	
	var anim_length: float = animation_tree.get_animation(attack_3_animation_resource.animation).length
	
	var current_pos = animation_tree.get("parameters/attackBlendTree/Transition/current_position")
	var current_state = animation_tree.get("parameters/attackBlendTree/Transition/current_state")
	
	var elapsed: float = 0.0
	if current_state == "attack_3" and current_pos != null and current_pos < anim_length:
		elapsed = max(0.0, current_pos)
	
	var time_left: float = max(0.05, anim_length - elapsed)
	
	end_timer.wait_time = time_left
	input_buffer.wait_time = min(hand.mainhand_weapon.charge_time, time_left * 0.8)
	end_timer.start()
	input_buffer.start()
	
	Global.player.stamina_component.modify_stamina(-hand.mainhand_weapon.stamina_cost)
	SignalBus.emit_signal("primary_active", true)


func _on_swing_3_state_exited() -> void:
	_has_exited = true
	animation_tree.set("parameters/conditions/light_attack", false)
	check_buffer = false
	block_pressed = false
	input_buffer.stop()
	end_timer.stop()

func _on_swing_3_state_input(event: InputEvent) -> void:
	if _has_exited or not check_buffer:
		return
	if event.is_action_pressed("attack_secondary") && check_buffer:
			block_pressed = true


func _on_swing_3_state_physics_processing(delta: float) -> void:
	if _has_exited:
		return
	if check_buffer && end_timer.time_left > 0.0 && Global.player.stamina_component.current_stamina != 0:
		if block_pressed && hand.offhand_weapon:
			_transition("offhand")
		elif block_pressed && !hand.offhand_weapon:
			_transition("block")


func _on_end_timer_timeout() -> void:
	if _has_exited:
		return
	_transition("idle")

func _transition(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	check_buffer = false
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)

func _on_input_buffer_timeout() -> void:
	if _has_exited:
		return
	check_buffer = true
