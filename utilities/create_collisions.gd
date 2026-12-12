@tool
extends EditorScript

func _run() -> void:
	print("CombineCollisionsOnly: Starting...")
	var selection := EditorInterface.get_selection().get_selected_nodes()
	if selection.is_empty():
		print("CombineCollisionsOnly: ERROR - Select your modular root node or pieces first.")
		return

	var scene_root := EditorInterface.get_edited_scene_root()
	if scene_root == null:
		print("CombineCollisionsOnly: ERROR - No active scene open.")
		return

	var target_parent: Node = scene_root
	var base_transform: Transform3D = (scene_root as Node3D).global_transform if scene_root is Node3D else Transform3D.IDENTITY
	if selection.size() == 1 and selection[0] != scene_root and selection[0] is Node3D:
		target_parent = selection[0].get_parent()
		base_transform = (selection[0] as Node3D).global_transform

	var static_body := StaticBody3D.new()
	static_body.name = "CombinedStaticCollision"
	static_body.collision_layer = 0
	static_body.set_collision_layer_value(2, true)
	static_body.collision_mask = 0

	target_parent.add_child(static_body)
	static_body.owner = scene_root
	static_body.global_transform = base_transform

	var root_inv_xform := static_body.global_transform.affine_inverse()
	var visited: Dictionary = {}
	var nodes_to_remove: Array[Node] = []
	var shape_count := 0

	for selected_node in selection:
		shape_count += _collect_collisions(selected_node, root_inv_xform, static_body, scene_root, visited, shape_count, nodes_to_remove)

	if shape_count == 0:
		print("CombineCollisionsOnly: No CollisionShape3D nodes found.")
		static_body.queue_free()
		return

	# Clean up the original StaticBody3D and CollisionShape3D nodes
	var removed_count := 0
	for old_node in nodes_to_remove:
		if is_instance_valid(old_node):
			old_node.free()
			removed_count += 1

	print("CombineCollisionsOnly: Done! Combined %d shape(s) into '%s' on Layer 2 and removed %d original node(s)." % [
		shape_count, static_body.name, removed_count
	])

func _collect_collisions(node: Node, root_inv_xform: Transform3D, static_body: StaticBody3D, scene_root: Node, visited: Dictionary, current_count: int, nodes_to_remove: Array[Node]) -> int:
	if visited.has(node.get_instance_id()):
		return 0
	visited[node.get_instance_id()] = true

	if node.name == "CombinedStaticCollision":
		return 0
	if node is Node3D and not node.visible:
		return 0

	var added := 0
	if node is CollisionShape3D:
		var cs := node as CollisionShape3D
		if not cs.disabled and cs.shape != null:
			var new_cs := CollisionShape3D.new()
			new_cs.name = "Col_%d" % (current_count + added)
			new_cs.shape = cs.shape
			static_body.add_child(new_cs)
			new_cs.owner = scene_root
			new_cs.transform = root_inv_xform * cs.global_transform
			added += 1
		
		# Queue the old CollisionShape3D for removal
		if not nodes_to_remove.has(cs):
			nodes_to_remove.append(cs)

	elif node is StaticBody3D:
		# Queue the old StaticBody3D for removal
		if not nodes_to_remove.has(node):
			nodes_to_remove.append(node)

	# Pass 'true' to peer inside nested modular sub-scenes (.tscn / .glb)
	for child in node.get_children(true):
		added += _collect_collisions(child, root_inv_xform, static_body, scene_root, visited, current_count + added, nodes_to_remove)

	return added
