extends Node3D

@export_file("*.tscn") var starting_islands: Array[String] = []

@onready var active_regions: Node3D = %ActiveRegions
@onready var player: CharacterBody3D = $Player

func _ready() -> void:
	player.set_physics_process(false)
	WorldStreamer.startup_regions_ready.connect(_on_startup_ready, CONNECT_ONE_SHOT)
	WorldStreamer.initialize_world(active_regions, starting_islands)


func _on_startup_ready() -> void:
	player.set_physics_process(true)
