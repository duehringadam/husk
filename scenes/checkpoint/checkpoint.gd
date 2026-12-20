class_name Checkpoint
extends StaticBody3D

@onready var checkpoint_respawn_point: Node3D = $checkpointRespawnPoint
@onready var overlaid_menu = $CheckpointScreen
@onready var rest: AudioStreamPlayer = $rest

var checkpoint_id: String = ""
var _interaction_controller: InteractionController = null

func _ready() -> void:
	var current_scene: Node = get_tree().current_scene
	var scene_file: String = current_scene.scene_file_path if current_scene else "global"
	var node_path: NodePath = current_scene.get_path_to(self) if current_scene else self.get_path()

	checkpoint_id = scene_file + "::" + str(node_path)

func _on_rest_on_complete(controller: InteractionController) -> void:
	if _interaction_controller != null: return
	_interaction_controller = controller
	get_viewport().set_input_as_handled()
	overlaid_menu.show_menu(checkpoint_id)
	rest.play()


func _on_checkpoint_screen_is_open(value: bool) -> void:
	if !value: _interaction_controller = null
