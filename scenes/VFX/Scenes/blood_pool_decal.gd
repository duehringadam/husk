extends Decal

func _ready() -> void:
	rotation_degrees.y = randf_range(0,360)
	var tween = get_tree().create_tween()
	tween.tween_property(self, "modulate:a", 0,60).set_ease(Tween.EASE_OUT)
	await tween.finished
	self.queue_free()
