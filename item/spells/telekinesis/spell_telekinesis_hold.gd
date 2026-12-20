extends Node

@export var spell_telekinesis: Node3D
@export var state_chart: StateChart
@onready var spell_hold_sound: AudioStreamPlayer3D = $"../../../../spell_hold_sound"

var timer = Timer.new()

func _ready() -> void:
	timer.wait_time = .25
	timer.one_shot = true
	add_child(timer)

func _on_holding_state_entered() -> void:
	SignalBus.emit_signal("telekinesis_hold")
	timer.start()
	Global.player.camera.apply_shake()
	spell_hold_sound.playing = true


func _on_holding_state_exited() -> void:
	spell_hold_sound.playing = false

func _on_holding_state_physics_processing(delta: float) -> void:
	if spell_telekinesis.grabbed_object != null:
		spell_telekinesis.grabbed_object.telekinesis_grab(Global.player._interaction_controller)
		if not Input.is_action_pressed("attack_secondary") && spell_telekinesis.grabbed_object != null:
			state_chart.send_event("throw")
		if Input.is_action_just_pressed("interact"):
			state_chart.send_event("fail")
	else:
		state_chart.send_event("fail")
	if !is_instance_valid(spell_telekinesis.grabbed_object):
		state_chart.send_event("fail")
