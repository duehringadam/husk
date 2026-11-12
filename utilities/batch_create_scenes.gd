@tool
extends EditorScript

# Change this to your desired output directory
const SAVE_FOLDER = "res://scenes/nature/rocks/large/prefabs/"

func _run() -> void:
	var selection = EditorInterface.get_selection()
	var selected_nodes = selection.get_selected_nodes()
	
	if selected_nodes.is_empty():
		print("No nodes selected.")
		return
	
	# Ensure the target directory exists
	if not DirAccess.dir_exists_absolute(SAVE_FOLDER):
		DirAccess.make_dir_recursive_absolute(SAVE_FOLDER)
	
	for node in selected_nodes:
		# Skip children if their parent is also selected to avoid duplicates
		if _has_selected_ancestor(node, selected_nodes):
			continue
			
		# Duplicate the node so we don't alter ownership in the current scene
		var node_copy = node.duplicate()
		_set_owner_recursive(node_copy, node_copy)
		
		var packed_scene = PackedScene.new()
		var result = packed_scene.pack(node_copy)
		
		if result == OK:
			var file_path = SAVE_FOLDER.path_join(node.name + ".tscn")
			var save_err = ResourceSaver.save(packed_scene, file_path)
			if save_err == OK:
				print("Saved: ", file_path)
			else:
				push_error("Failed to save scene: " + file_path)
		else:
			push_error("Failed to pack node: " + node.name)
			
		node_copy.queue_free()
		
	# Refresh the FileSystem dock to show the new .tscn files
	EditorInterface.get_resource_filesystem().scan()

func _set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		# Do not overwrite owners of nodes inside already-instanced sub-scenes
		if child.scene_file_path.is_empty():
			child.owner = new_owner
			_set_owner_recursive(child, new_owner)

func _has_selected_ancestor(node: Node, selected_list: Array[Node]) -> bool:
	var parent = node.get_parent()
	while parent != null:
		if parent in selected_list:
			return true
		parent = parent.get_parent()
	return false
