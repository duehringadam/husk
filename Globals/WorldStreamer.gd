extends Node

signal startup_regions_ready

@export var unload_delay_seconds: float = 3.0

var _chunk_centers: Dictionary = {}
var _instantiation_queue: Array[String] = []
var _is_instantiating: bool = false

var _active_regions_container: Node3D
var _startup_regions: Array[String] = []
var _startup_complete: bool = false

# Maps region_path (String) -> int
var _region_ref_counts: Dictionary = {}
# Maps region_path (String) -> Node3D
var _loaded_regions: Dictionary = {}
# Array of region_paths currently loading via ResourceLoader
var _loading_queue: Array[String] = []
# Maps region_path (String) -> float
var _pending_unloads: Dictionary = {}

func _ready() -> void:
	set_process(false)

## Called by MainWorld._ready() to bind the scene container and load initial islands
func initialize_world(container: Node3D, startup_regions: Array[String] = []) -> void:
	clear_world()
	_active_regions_container = container
	_startup_regions = startup_regions
	_startup_complete = false
	set_process(true)

	# Automatically clean up if MainWorld exits the tree (e.g. back to Main Menu)
	_active_regions_container.tree_exiting.connect(clear_world, CONNECT_ONE_SHOT)

	if _startup_regions.is_empty():
		_startup_complete = true
		call_deferred("emit_signal", "startup_regions_ready")
	else:
		request_regions(_startup_regions)

## Resets all active tracking when leaving MainWorld
func clear_world() -> void:
	set_process(false)
	_chunk_centers.clear() # <-- Clear it here too!
	_region_ref_counts.clear()
	_loading_queue.clear()
	_instantiation_queue.clear()
	_pending_unloads.clear()
	_startup_regions.clear()
	_startup_complete = false
	_is_instantiating = false
	_loaded_regions.clear()
	_active_regions_container = null

func _process(delta: float) -> void:
	if not is_instance_valid(_active_regions_container):
		clear_world()
		return
	_poll_threaded_loads()
	_process_instantiation_queue()
	_process_pending_unloads(delta)

func request_regions(region_paths: Array[String]) -> void:
	if not is_instance_valid(_active_regions_container):
		push_warning("WorldStreamer: request_regions called before initialize_world().")
		return

	for path in region_paths:
		if _pending_unloads.has(path):
			_pending_unloads.erase(path)

		_region_ref_counts[path] = _region_ref_counts.get(path, 0) + 1

		if not _loaded_regions.has(path) and not _loading_queue.has(path) and not _instantiation_queue.has(path):
			if ResourceLoader.load_threaded_request(path, "", true) == OK:
				_loading_queue.append(path)
			else:
				push_error("WorldStreamer: Failed to request load for %s" % path)

func release_regions(region_paths: Array[String]) -> void:
	for path in region_paths:
		if not _region_ref_counts.has(path):
			continue

		_region_ref_counts[path] -= 1
		if _region_ref_counts[path] <= 0:
			_region_ref_counts.erase(path)
			_pending_unloads[path] = unload_delay_seconds

func _poll_threaded_loads() -> void:
	for i in range(_loading_queue.size() - 1, -1, -1):
		var path := _loading_queue[i]
		var status := ResourceLoader.load_threaded_get_status(path)

		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_loading_queue.remove_at(i)
			if _region_ref_counts.get(path, 0) > 0 and not _instantiation_queue.has(path):
				_instantiation_queue.append(path)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_queue.remove_at(i)
			push_error("WorldStreamer: Threaded load failed for %s" % path)

func _process_instantiation_queue() -> void:
	if _is_instantiating or _instantiation_queue.is_empty():
		return

	var path: String = _instantiation_queue.pop_front()
	# Skip if player already left the trigger while it was queued
	if _region_ref_counts.get(path, 0) <= 0:
		return

	_is_instantiating = true
	var packed_scene: PackedScene = ResourceLoader.load_threaded_get(path)
	if packed_scene != null:
		await _instantiate_region_staggered(path, packed_scene)
	_is_instantiating = false
	

func _instantiate_region_staggered(path: String, packed_scene: PackedScene) -> void:
	var total_t0 := Time.get_ticks_usec()
	var state: SceneState = packed_scene.get_state()
	var root: Node = null

	# Register the path immediately as null so cancellation checks still work while off-tree
	_loaded_regions[path] = null

	var BUDGET_USEC: int = 1500 if _startup_complete else 12000 # 3.0 ms per frame (was 100 usec = 0.1 ms)
	var frame_t0 := Time.get_ticks_usec()
	var frame_index := 0
	var nodes_in_frame := 0

	for i in range(state.get_node_count()):
		if i > 0 and (Time.get_ticks_usec() - frame_t0) >= BUDGET_USEC:
			var frame_t1 := Time.get_ticks_usec()
			print("Frame %d (%d nodes) took: %.2f ms" % [frame_index, nodes_in_frame, (frame_t1 - frame_t0) / 1000.0])
			frame_index += 1
			nodes_in_frame = 0

			await get_tree().process_frame
			frame_t0 = Time.get_ticks_usec()

			# Check if the region load was canceled while unpacking off-tree
			if not _loaded_regions.has(path):
				if is_instance_valid(root):
					root.queue_free()
				return

		var node_path: NodePath = state.get_node_path(i)
		var node: Node = null
		var is_existing_child := false

		var inst_t0 := Time.get_ticks_usec()
		if root != null and root.has_node(node_path):
			node = root.get_node(node_path)
			is_existing_child = true
		else:
			var sub_scene: PackedScene = state.get_node_instance(i)
			if sub_scene:
				node = sub_scene.instantiate()
			else:
				node = ClassDB.instantiate(state.get_node_type(i))
			node.name = state.get_node_name(i)

		for p in range(state.get_node_property_count(i)):
			var prop_name: StringName = state.get_node_property_name(i, p)
			var prop_value: Variant = state.get_node_property_value(i, p)
			node.set(prop_name, prop_value)

		for group in state.get_node_groups(i):
			if not node.is_in_group(group):
				node.add_to_group(group)
		var inst_t1 := Time.get_ticks_usec()

		var add_t0 := Time.get_ticks_usec()
		if i == 0:
			# Keep root detached from the live SceneTree while unpacking
			root = node
		elif not is_existing_child:
			var parent_path := str(node_path).get_base_dir()
			var parent := root if parent_path == "." or parent_path == "" else root.get_node(parent_path)
			parent.add_child(node)
		var add_t1 := Time.get_ticks_usec()

		nodes_in_frame += 1

		var inst_ms := (inst_t1 - inst_t0) / 1000.0
		var add_ms := (add_t1 - add_t0) / 1000.0
		if inst_ms > 1.0 or add_ms > 1.0:
			print("   -> [%s] instantiate: %.2f ms | add_child (off-tree): %.2f ms" % [node.name, inst_ms, add_ms])

	if nodes_in_frame > 0:
		var final_frame_t1 := Time.get_ticks_usec()
		print("Frame %d (%d nodes) took: %.2f ms" % [frame_index, nodes_in_frame, (final_frame_t1 - frame_t0) / 1000.0])

	for c in range(state.get_connection_count()):
		var source := root.get_node_or_null(state.get_connection_source(c))
		var target := root.get_node_or_null(state.get_connection_target(c))
		if source and target:
			var sig: StringName = state.get_connection_signal(c)
			var callable := Callable(target, state.get_connection_method(c))
			if not source.is_connected(sig, callable):
				source.connect(sig, callable, state.get_connection_flags(c))

	# Attach the fully built region to the live SceneTree all at once
	var tree_add_t0 := Time.get_ticks_usec()
	_active_regions_container.add_child(root)
	_loaded_regions[path] = root
	var tree_add_ms := (Time.get_ticks_usec() - tree_add_t0) / 1000.0

	var total_t1 := Time.get_ticks_usec()
	print("Total chunked instantiation for [%s] (%d entries across %d frames, final add_child: %.2f ms) took: %.2f ms" % [
		path.get_file(),
		state.get_node_count(),
		frame_index + 1,
		tree_add_ms,
		(total_t1 - total_t0) / 1000.0
	])

	_check_startup_complete()

func _instantiate_region(path: String, packed_scene: PackedScene) -> void:
	if not is_instance_valid(_active_regions_container):
		return

	var instance := packed_scene.instantiate()

	# Detach top-level child groups before adding to the live SceneTree
	var staged_children: Array[Node] = []
	for child in instance.get_children():
		instance.remove_child(child)
		staged_children.append(child)

	# Add the lightweight root node first
	_active_regions_container.add_child(instance)
	_loaded_regions[path] = instance

	# Re-attach one major group (Architecture, Props, Enemies, etc.) per frame
	for child in staged_children:
		if not is_instance_valid(instance) or not _loaded_regions.has(path):
			child.queue_free()
			return
		instance.add_child(child)
		await get_tree().process_frame

	_check_startup_complete()

func _check_startup_complete() -> void:
	if _startup_complete:
		return
	for path in _startup_regions:
		if not _loaded_regions.has(path):
			return
	_startup_complete = true
	startup_regions_ready.emit()

func _process_pending_unloads(delta: float) -> void:
	var to_unload: Array[String] = []
	for path in _pending_unloads:
		_pending_unloads[path] -= delta
		if _pending_unloads[path] <= 0.0:
			to_unload.append(path)

	for path in to_unload:
		_pending_unloads.erase(path)
		if _loaded_regions.has(path):
			_loaded_regions[path].queue_free()
			_loaded_regions.erase(path)
