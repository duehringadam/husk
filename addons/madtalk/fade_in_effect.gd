@tool
class_name FadeInEffect
extends RichTextEffect

# Usage: [fadein speed=15.0 span=1.0]Hello world![/fadein]
var bbcode := "fadein"

func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var speed: float = char_fx.env.get("speed", 15.0)
	var span: float = max(char_fx.env.get("span", 1.0), 0.001)
	
	var progress := char_fx.elapsed_time * speed - float(char_fx.relative_index)
	char_fx.color.a = clamp(progress / span, 0.0, 1.0)
	return true
