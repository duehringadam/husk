@tool
extends EditorScript

const LIGHTMAP_TEXEL_SIZE: float = 0.4

func _run() -> void:
	print("MergeModularChunk: Starting...")
	var selection := EditorInterface.get_selection().get_selected_nodes()
	if selection.is_empty():
		print("MergeModularChunk: ERROR - Nothing selected in the Scene dock!")
		return

	var scene_root := EditorInterface.get_edited_scene_root()
	if scene_root == null:
		print("MergeModularChunk: ERROR - No active scene open in the editor.")
		return

	# If 1 node is selected and it isn't the scene root, attach sibling; otherwise attach under scene_root
	var target_parent: Node = scene_root
	var base_transform :Transform3D = scene_root.global_transform
	if selection.size() == 1 and selection[0] != scene_root and selection[0] is Node3D:
		target_parent = selection[0].get_parent()
		base_transform = selection[0].global_transform

	var merged_root := Node3D.new()
	merged_root.name = (selection[0].name + "_Merged") if selection.size() == 1 else "ModularChunk_Merged"
	target_parent.add_child(merged_root)
	merged_root.owner = scene_root
	merged_root.global_transform = base_transform

	var material_buckets: Dictionary = {}
	var collision_entries: Array[Dictionary] = []
	var visited: Dictionary = {}

	for selected_node in selection:
		_collect_recursive(selected_node, merged_root.global_transform.affine_inverse(), material_buckets, collision_entries, visited)

	print("MergeModularChunk: Scanned %d node(s). Found %d unique material(s) and %d collision shape(s)." % [
		visited.size(), material_buckets.size(), collision_entries.size()
	])

	if material_buckets.is_empty() and collision_entries.is_empty():
		print("MergeModularChunk: Nothing found to merge—removing empty output node.")
		merged_root.queue_free()
		return

	# 1. Build one combined MeshInstance3D per unique Material
	
	const MAX_VERTS_PER_CHUNK: int = 50000
	var save_dir := "res://scenes/demo scenes/hub/merged_mesh/"
	DirAccess.make_dir_recursive_absolute(save_dir)

	var mesh_count := 0
	for mat in material_buckets:
		var entries: Array = material_buckets[mat]
		var mat_name: String = mat.resource_name if (mat != null and not mat.resource_name.is_empty()) else ("Mat_%d" % mesh_count)
		var base_clean_name := "MergedMesh_" + mat_name.validate_node_name()

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var current_verts := 0
		var sub_chunk := 0

		for entry in entries:
			var entry_mesh: Mesh = entry["mesh"]
			var surf_idx: int = entry["surface"]
			var entry_vert_count : int = entry_mesh.surface_get_arrays(surf_idx)[Mesh.ARRAY_VERTEX].size()

			# Flush current SurfaceTool if adding this piece exceeds MAX_VERTS_PER_CHUNK
			if current_verts > 0 and (current_verts + entry_vert_count) > MAX_VERTS_PER_CHUNK:
				_finalize_and_save_mesh(st, mat, base_clean_name, sub_chunk, save_dir, merged_root, scene_root)
				sub_chunk += 1
				mesh_count += 1
				st = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				current_verts = 0

			st.append_from(entry_mesh, surf_idx, entry["xform"])
			current_verts += entry_vert_count

		if current_verts > 0:
			_finalize_and_save_mesh(st, mat, base_clean_name, sub_chunk, save_dir, merged_root, scene_root)
			mesh_count += 1

	# 2. Build ONE StaticBody3D on Layer 2 holding all collected CollisionShape3D shapes
	if not collision_entries.is_empty():
		var static_body := StaticBody3D.new()
		static_body.name = "MergedStaticCollision"
		static_body.collision_layer = 0
		static_body.set_collision_layer_value(2, true)
		static_body.collision_mask = 0

		merged_root.add_child(static_body)
		static_body.owner = scene_root

		for i in range(collision_entries.size()):
			var col_entry: Dictionary = collision_entries[i]
			var col_shape := CollisionShape3D.new()
			col_shape.name = "Col_%d" % i
			col_shape.shape = col_entry["shape"]
			static_body.add_child(col_shape)
			col_shape.owner = scene_root
			col_shape.transform = col_entry["xform"]

	print("MergeModularChunk: Done! Created '%s' with %d merged mesh(es) and %d collider(s)." % [
		merged_root.name, mesh_count, collision_entries.size()
	])

func _collect_recursive(node: Node, root_inv_xform: Transform3D, material_buckets: Dictionary, collision_entries: Array[Dictionary], visited: Dictionary) -> void:
	if visited.has(node.get_instance_id()):
		return
	visited[node.get_instance_id()] = true

	if node.name.ends_with("_Merged"):
		return

	if node is Node3D and not node.visible:
		return

	if node is MeshInstance3D and node.mesh != null:
		var mi := node as MeshInstance3D
		var local_xform := root_inv_xform * mi.global_transform
		for surf_idx in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(surf_idx)
			if not material_buckets.has(mat):
				material_buckets[mat] = []
			material_buckets[mat].append({
				"mesh": mi.mesh,
				"surface": surf_idx,
				"xform": local_xform
			})

	elif node is CollisionShape3D and not node.disabled and node.shape != null:
		var cs := node as CollisionShape3D
		var local_xform := root_inv_xform * cs.global_transform
		collision_entries.append({
			"shape": cs.shape,
			"xform": local_xform
		})

	for child in node.get_children(true):
		_collect_recursive(child, root_inv_xform, material_buckets, collision_entries, visited)



func _finalize_and_save_mesh(st: SurfaceTool, mat: Material, base_name: String, sub_idx: int, save_dir: String, parent: Node3D, scene_root: Node) -> void:
	st.index() # Weld vertices into an index buffer (cuts vertex buffer size by ~60%!)
	var combined_mesh := st.commit()
	if combined_mesh == null:
		return

	combined_mesh.lightmap_unwrap(Transform3D.IDENTITY, LIGHTMAP_TEXEL_SIZE)

	var chunk_name := "%s_%d" % [base_name, sub_idx]
	var mesh_path := "%s%s_%s.res" % [save_dir, parent.name, chunk_name]
	ResourceSaver.save(combined_mesh, mesh_path)
	combined_mesh = ResourceLoader.load(mesh_path)

	var mi := MeshInstance3D.new()
	mi.name = chunk_name
	mi.mesh = combined_mesh
	if mat != null:
		mi.material_override = mat
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC

	parent.add_child(mi)
	mi.owner = scene_root
