extends Camera3D

@export var target_camera: Camera3D
@export var randomStrength: float = 0.05
@export var shakeFade: float = 5.0
@export var hurtbox: hurtbox_component
var rng = RandomNumberGenerator.new()
var shake_strength: float = 0.0
var offset

var isLooking: bool = false
var look_target: Node3D
###################
# lerps screenshake by randomstrength and fade amount
###################
	
	
func _ready() -> void:
	if !hurtbox.is_connected("damage_taken", _on_hurtbox_component_damage_taken):
		hurtbox.connect("damage_taken", _on_hurtbox_component_damage_taken)

func _physics_process(delta: float) -> void:
	self.rotation_degrees = target_camera.rotation_degrees
	self.fov = target_camera.fov
	if PlayerConfig.get_config("GameSettings", "CameraShake", true):
		if shake_strength > 0:
			shake_strength = lerpf(shake_strength,0,shakeFade * delta)
			offset = randomOffset()
			h_offset = offset.x
			v_offset = offset.y

###################
# this is called when you want to apply screen shake to camera
###################
func apply_shake(_shake_strength: float = 0.05):
	shake_strength = _shake_strength
	
###################
# random offset to shake camera by
###################
func randomOffset():
	return Vector2(rng.randf_range(-shake_strength,shake_strength),rng.randf_range(-shake_strength,shake_strength))


func _on_hurtbox_component_damage_taken(actual: float, source: DamageComponent, hit_dir: Vector3) -> void:
	if actual >0:
		apply_shake()
