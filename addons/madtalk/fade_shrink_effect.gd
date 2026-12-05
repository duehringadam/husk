@tool
extends RichTextEffect
class_name RichTextFadeShrink

var bbcode = "fade_shrink"
var target_label: RichTextLabel
var _appear_times: Dictionary = {}

func reset() -> void:
	_appear_times.clear()

func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var fade_duration: float = float(char_fx.env.get("fade_duration", 0.15))
	var shrink_duration: float = float(char_fx.env.get("shrink_duration", 0.35))
	var start_scale: float = float(char_fx.env.get("start_scale", 2.5))
	var stretch_amount: float = float(char_fx.env.get("stretch", 0.35))
	var slide_offset: Vector2 = Vector2(
		float(char_fx.env.get("offset_x", 14.0)),
		float(char_fx.env.get("offset_y", 14.0))
	)
	
	# Determine if the typewriter has reached this glyph (works in both shaping modes)
	var is_revealed := char_fx.visible
	if is_instance_valid(target_label) and target_label.visible_ratio < 1.0:
		var total_chars := target_label.get_total_character_count()
		var current_cutoff := int(floor(target_label.visible_ratio * total_chars))
		is_revealed = char_fx.range.x < current_cutoff
	
	if not is_revealed:
		_appear_times.erase(char_fx.relative_index)
		char_fx.color.a = 0.0
		return true
	
	if not _appear_times.has(char_fx.relative_index):
		_appear_times[char_fx.relative_index] = char_fx.elapsed_time
	
	var time_active: float = char_fx.elapsed_time - _appear_times[char_fx.relative_index]
	
	# 1. Independent Fade Progress
	var fade_progress: float = clamp(time_active / max(fade_duration, 0.001), 0.0, 1.0)
	char_fx.color.a *= fade_progress
	
	# 2. Independent Shrink, Slide, and Stretch Progress
	var shrink_progress: float = clamp(time_active / max(shrink_duration, 0.001), 0.0, 1.0)
	var eased_shrink: float = 1.0 - pow(1.0 - shrink_progress, 3.0)
	var velocity: float = 1.0 - eased_shrink
	
	var current_scale: float = lerp(start_scale, 1.0, eased_shrink)
	char_fx.transform = char_fx.transform.scaled_local(Vector2(current_scale, current_scale))
	
	var shear: float = stretch_amount * velocity
	var motion_stretch := Transform2D(
		Vector2(1.0 + shear, shear),
		Vector2(shear, 1.0 + shear),
		Vector2.ZERO
	)
	char_fx.transform *= motion_stretch
	char_fx.offset += slide_offset * velocity
	
	return true
