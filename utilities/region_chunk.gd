@tool
extends EditorScript

## Size of each spatial grid cell in meters (e.g., 40m x 40m)
const CELL_SIZE: float = 10.0
## Maximum vertices per merged MeshInstance3D chunk before splitting into a sub-mesh
const MAX_VERTS_PER_MESH: int = 50000
## Lightmap UV2 texel density (set to 0.0 to skip lightmap unwrapping)
const LIGHTMAP_TEXEL_SIZE: float = 0.4
## Base output folder where chunked folders will be created
const OUTPUT_BASE_DIR: String = "res://scenes/streamed regions/"

func _run() -> void:
	print("AutoChunkRegion: Starting...")
	var selection := EditorInterface.get_selection().get_selected_nodes()
	if selection.is_empty():
		print("AutoChunkRegion: ERROR - Select your region root node (or modular parent) first.")
		return

	var scene_root := EditorInterface.get_edited_scene_root()
	if scene_root == null:
		print("AutoChunkRegion: ERROR - No active scene open.")
		return

	var region_name: String = (selection[0].name if selection.size() == 1 else scene_root.name).validate_node_name().to_lower()
	var region_dir := "%s%s/" % [OUTPUT_BASE_DIR, region_name]
	var mesh_dir := region_dir + "meshes/"
	DirAccess.make_dir_recursive_absolute(mesh_dir)

	# 1. Traverse selected nodes (including inside nested .tscn/.glb sub-scenes)
	var cells: Dictionary = {} # Vector2i -> { "mats": Dictionary, "cols": Array }
	var visited: Dictionary = {}

	for node in selection:
		_collect_into_grid(node, cells, visited)

	print("AutoChunkRegion: Scanned %d node(s) across %d spatial grid cell(s)." % [visited.size(), cells.size()])
	if cells.is_empty():
		print("AutoChunkRegion: Nothing found to chunk.")
		return

	var manifest := RegionManifest.new()
	var chunk_paths := PackedStringArray()
	var chunk_centers := PackedVector3Array()

	# 2. Build one binary .scn per spatial grid cell
	for cell_coord: Vector2i in cells:
		var cell_data: Dictionary = cells[cell_coord]
		var mat_buckets: Dictionary = cell_data["mats"]
		var col_entries: Array = cell_data["cols"]

		var cell_root := Node3D.new()
		cell_root.name = "%s_cell_%d_%d" % [region_name, cell_coord.x, cell_coord.y]

		var cell_aabb := AABB()
		var has_aabb := false
		var mesh_counter := 0

		# Merge meshes by Material inside this spatial cell
		for mat in mat_buckets:
			var entries: Array = mat_buckets[mat]
			var mat_label: String = mat.resource_name if (mat != null and not mat.resource_name.is_empty()) else ("Mat_%d" % mesh_counter)
			var base_mesh_name := "Mesh_" + mat_label.validate_node_name()

			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var current_verts := 0
			var sub_idx := 0

			for entry in entries:
				var m: Mesh = entry["mesh"]
				var s_idx: int = entry["surface"]
				var v_count: int = (m.surface_get_arrays(s_idx)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()

				if current_verts > 0 and (current_verts + v_count) > MAX_VERTS_PER_MESH:
					var mi := _save_cell_mesh(st, mat, cell_root.name, base_mesh_name, sub_idx, mesh_dir, cell_root)
					if mi != null:
						var world_aabb := mi.global_transform * mi.get_aabb()
						cell_aabb = world_aabb if not has_aabb else cell_aabb.merge(world_aabb)
						has_aabb = true
					sub_idx += 1
					mesh_counter += 1
					st = SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					current_verts = 0

				st.append_from(m, s_idx, entry["xform"])
				current_verts += v_count

			if current_verts > 0:
				var mi := _save_cell_mesh(st, mat, cell_root.name, base_mesh_name, sub_idx, mesh_dir, cell_root)
				if mi != null:
					var world_aabb := mi.global_transform * mi.get_aabb()
					cell_aabb = world_aabb if not has_aabb else cell_aabb.merge(world_aabb)
					has_aabb = true
				mesh_counter += 1

		# Combine cell colliders into ONE StaticBody3D on Layer 2
		if not col_entries.is_empty():
			var sb := StaticBody3D.new()
			sb.name = "CellStaticCollision"
			sb.collision_layer = 0
			sb.set_collision_layer_value(2, true)
			sb.collision_mask = 0
			cell_root.add_child(sb)
			sb.owner = cell_root

			for i in range(col_entries.size()):
				var c_entry: Dictionary = col_entries[i]
				var cs := CollisionShape3D.new()
				cs.name = "Col_%d" % i
				cs.shape = c_entry["shape"]
				sb.add_child(cs)
				cs.owner = cell_root
				cs.transform = c_entry["xform"]

		# Compute accurate world center for camera-distance sorting
		var center := cell_aabb.get_center() if has_aabb else Vector3(
			(cell_coord.x + 0.5) * CELL_SIZE,
			0.0,
			(cell_coord.y + 0.5) * CELL_SIZE
		)

		var packed_cell := PackedScene.new()
		if packed_cell.pack(cell_root) == OK:
			var scn_path := "%s%s.scn" % [region_dir, cell_root.name]
			ResourceSaver.save(packed_cell, scn_path)
			chunk_paths.append(scn_path)
			chunk_centers.append(center)

		cell_root.free()

	# 3. Save the single RegionManifest.tres file
	manifest.chunk_paths = chunk_paths
	manifest.chunk_centers = chunk_centers
	var manifest_path := "%s%s_manifest.tres" % [region_dir, region_name]
	ResourceSaver.save(manifest, manifest_path)

	EditorInterface.get_resource_filesystem().scan()
	print("AutoChunkRegion: Done! Generated %d chunk(s) and saved manifest to '%s'." % [
		chunk_paths.size(), manifest_path
	])

func _collect_into_grid(node: Node, cells: Dictionary, visited: Dictionary) -> void:
	if visited.has(node.get_instance_id()):
		return
	visited[node.get_instance_id()] = true

	if node is Node3D and not node.visible:
		return

	if node is MeshInstance3D and node.mesh != null:
		var mi := node as MeshInstance3D
		var pos := mi.global_position
		var cell_coord := Vector2i(floori(pos.x / CELL_SIZE), floori(pos.z / CELL_SIZE))
		var cell := _get_or_create_cell(cells, cell_coord)

		for s_idx in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s_idx)
			if not cell["mats"].has(mat):
				cell["mats"][mat] = []
			cell["mats"][mat].append({
				"mesh": mi.mesh,
				"surface": s_idx,
				"xform": mi.global_transform
			})

	elif node is CollisionShape3D and not node.disabled and node.shape != null:
		var cs := node as CollisionShape3D
		var pos := cs.global_position
		var cell_coord := Vector2i(floori(pos.x / CELL_SIZE), floori(pos.z / CELL_SIZE))
		var cell := _get_or_create_cell(cells, cell_coord)
		cell["cols"].append({
			"shape": cs.shape,
			"xform": cs.global_transform
		})

	for child in node.get_children(true):
		_collect_into_grid(child, cells, visited)

func _get_or_create_cell(cells: Dictionary, coord: Vector2i) -> Dictionary:
	if not cells.has(coord):
		cells[coord] = { "mats": {}, "cols": [] }
	return cells[coord]

func _save_cell_mesh(st: SurfaceTool, mat: Material, cell_name: String, base_name: String, sub_idx: int, mesh_dir: String, cell_root: Node3D) -> MeshInstance3D:
	st.index()
	var combined_mesh := st.commit()
	if combined_mesh == null:
		return null

	if LIGHTMAP_TEXEL_SIZE > 0.0:
		combined_mesh.lightmap_unwrap(Transform3D.IDENTITY, LIGHTMAP_TEXEL_SIZE)

	var chunk_mesh_name := "%s_%d" % [base_name, sub_idx]
	var res_path := "%s%s_%s.res" % [mesh_dir, cell_name, chunk_mesh_name]
	ResourceSaver.save(combined_mesh, res_path)
	combined_mesh = ResourceLoader.load(res_path)

	var mi := MeshInstance3D.new()
	mi.name = chunk_mesh_name
	mi.mesh = combined_mesh
	if mat != null:
		mi.material_override = mat
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC

	cell_root.add_child(mi)
	mi.owner = cell_root
	return mi
