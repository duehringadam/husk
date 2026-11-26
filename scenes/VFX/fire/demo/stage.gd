extends Node3D
## Dark stage with a grid floor, glow and an orbit camera. Used by the gallery and the capture tool.

var camera := Camera3D.new()
var yaw := 0.6
var pitch := 0.28
var distance := 4.0
var target := Vector3(0.0, 0.8, 0.0)


func _init() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.7)
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.12
	add_child(sun)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(160.0, 160.0)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://demo/grid.gdshader")
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.material_override = floor_mat
	add_child(ground)

	# Backdrop shell: a plain background colour comes out lighter on Compatibility with glow on.
	var shell := SphereMesh.new()
	shell.radius = 60.0
	shell.height = 120.0
	shell.flip_faces = true
	var shell_mat := StandardMaterial3D.new()
	shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell_mat.albedo_color = Color(0.035, 0.04, 0.055)
	var backdrop := MeshInstance3D.new()
	backdrop.mesh = shell
	backdrop.material_override = shell_mat
	add_child(backdrop)

	camera.fov = 50.0
	add_child(camera)
	update_camera()


func frame(dist: float, height: float) -> void:
	distance = dist
	target = Vector3(0.0, height, 0.0)
	update_camera()


func update_camera() -> void:
	pitch = clampf(pitch, -0.2, 1.4)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.look_at_from_position(target + offset, target)
