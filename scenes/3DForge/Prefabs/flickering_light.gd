extends Node3D

@export var light: OmniLight3D
@export var base_energy: float = 1.0
@export var flicker_speed: float = 8.0
@export var flicker_strength: float = 0.35

var time_passed: float = 0.0

func _ready() -> void:
	time_passed = randf() * 100.0

func _process(delta: float) -> void:
	time_passed += delta * flicker_speed
	
	var wave := sin(time_passed) * 0.5 + sin(time_passed * 2.3) * 0.3 + sin(time_passed * 5.7) * 0.2
	light.light_energy = clampf(base_energy + wave * flicker_strength, 0.25, 1.5)
