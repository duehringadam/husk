extends Node
@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D

@export var attack_2_animation_resource: Resource

@onready var input_buffer: Timer = $"../inputBuffer"
@onready var end_timer: Timer = $"../endTimer"


var weapon
var attack_pressed: bool = false
var check_buffer: bool = false
var block_pressed: bool = false
var _has_exited: bool = false
var current_attack_state: String

func _ready() -> void:
	SignalBus.connect("kick_active", on_kick)

func on_kick(value: bool) -> void:
	if value:
		_transition("kick")

func _on_swing_2_state_entered() -> void:
	input_buffer.stop()
	end_timer.stop()
	
	state_chart.set_expression_property("can_transition", false)
	
	check_buffer = false
	attack_pressed = false
	block_pressed = false
	
	animation_tree.set("parameters/conditions/light_attack", true)
	animation_tree["parameters/attackBlendTree/Transition/transition_request"] = "attack_2"
	
	var anim_length = animation_tree.get_animation(attack_2_animation_resource.animation).length
	end_timer.wait_time = clampf(anim_length, 1.0,3.0)
	input_buffer.wait_time = hand.mainhand_weapon.charge_time
	current_attack_state = animation_tree["parameters/attackBlendTree/Transition/current_state"]
	
	input_buffer.start()
	end_timer.start()
	
	Global.player.stamina_component.modify_stamina(-hand.mainhand_weapon.stamina_cost)

func _on_swing_2_state_exited() -> void:
	animation_tree.set("parameters/conditions/light_attack", false)
	check_buffer = false
	block_pressed = false
	attack_pressed = false
	input_buffer.stop()
	end_timer.stop()

func _on_swing_2_state_input(event: InputEvent) -> void:
	if not check_buffer:
		return
	if event.is_action_pressed("attack_primary") && check_buffer:
			attack_pressed = true
	if event.is_action_pressed("attack_secondary") && check_buffer:
			block_pressed = true

func _on_swing_2_state_physics_processing(_delta: float) -> void:
	if check_buffer && end_timer.time_left > 0.0 && Global.player.stamina_component.current_stamina != 0:
		if attack_pressed:
			_transition("swing_3")
		if block_pressed && hand.offhand_weapon:
			_transition("offhand")
		elif block_pressed && !hand.offhand_weapon:
			_transition("block")

func _on_input_buffer_timeout() -> void:
	if _has_exited:
		return
	check_buffer = true

func _on_end_timer_timeout() -> void:
	if _has_exited:
		return
	_transition("idle")

func _transition(event_name: String) -> void:
	check_buffer = false
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
