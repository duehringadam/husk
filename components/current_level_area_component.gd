extends Area3D

@export var default_spawn_node: Marker3D
@export var level_name: String

@onready var area_enter_sound: AudioStreamPlayer = $areaEnterSound
@onready var new_area_control: Control = $Control
@onready var new_area_label: RichTextLabel = $Control/Label

func _on_body_entered(body: Node3D) -> void:
	if body is Player && body.current_area_default_spawn != default_spawn_node.global_position:
		body.current_area_default_spawn = default_spawn_node.global_position
		new_area_label.text = "[u]" + level_name + "[/u]"
		area_enter_sound.play()
		var tween = get_tree().create_tween()
		tween.tween_property(new_area_control, "modulate:a", 1.0, 1.0)
		await get_tree().create_timer(5).timeout
		tween = get_tree().create_tween()
		tween.tween_property(new_area_control, "modulate:a", 0.0, 1.0)
