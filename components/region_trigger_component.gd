class_name RegionTrigger
extends Area3D

@export_file("*.tscn", "*.scn") var required_regions: Array[String] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		WorldStreamer.request_regions(required_regions)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		WorldStreamer.release_regions(required_regions)
