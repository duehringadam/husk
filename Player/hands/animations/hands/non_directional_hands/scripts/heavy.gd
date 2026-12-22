extends Node

@export var state_chart: StateChart
@export var bone_attach: BoneAttachment3D
@export var animation_tree: AnimationTree
@export var animation_player: AnimationPlayer
@export var hand: Node3D
@export var heavy_attack_animation_resource: Resource

@onready var end_timer: Timer = $"../endTimer"

var weapon
var _has_exited: bool = false


func _on_heavy_swing_state_entered() -> void:
	_has_exited = false
	end_timer.stop()
	var anim_length = animation_tree.get_animation(heavy_attack_animation_resource.animation).length
	var current_pos = animation_tree.get("parameters/heavyAttackBlendTree/output/current_position")
	var time_left: float = anim_length - (current_pos if current_pos != null else 0.0)
	
	if time_left <= 0.0:
		_on_end_timer_timeout()
	else:
		end_timer.wait_time = time_left
		end_timer.start()
	
	Global.player.stamina_component.modify_stamina(-(hand.mainhand_weapon.stamina_cost * 1.25))
	end_timer.start()
	SignalBus.emit_signal("primary_active", true)


func _on_heavy_swing_state_exited() -> void:
	_has_exited = true
	animation_tree.set("parameters/conditions/attack", false)
	end_timer.stop()


func _on_heavy_swing_state_input(event: InputEvent) -> void:
	pass # Replace with function body.


func _on_heavy_swing_state_physics_processing(delta: float) -> void:
	pass # Replace with function body.


func _on_end_timer_timeout() -> void:
	if _has_exited:
		return
	var playback = animation_tree["parameters/playback"]
	playback.travel("idle")
	_exit_state("idle")


func _exit_state(event_name: String) -> void:
	if _has_exited:
		return
	_has_exited = true
	state_chart.set_expression_property("can_transition", true)
	state_chart.send_event(event_name)
	state_chart.set_expression_property("can_transition", false)
