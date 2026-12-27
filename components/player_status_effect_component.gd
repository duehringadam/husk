extends status_effect_component

@export var decay_time: float = 5.0
signal statuses_increased(statuses: Dictionary[int,float])


func _ready() -> void:
	if hurtbox != null:
		if !hurtbox.is_connected("apply_statuses", _on_status_increment):
			hurtbox.connect("apply_statuses", _on_status_increment)
	if health_component != null:
		if !health_component.is_connected("died", _on_death):
			health_component.connect("died", _on_death)
	resistance_timer = Timer.new()
	add_child(resistance_timer)
	add_child(decay_timer)
	decay_timer.one_shot = true
	decay_timer.wait_time = 5.0
	resistance_timer.one_shot = true
	resistance_timer.timeout.connect(func(): times_applied = 1)
	decay_timer.timeout.connect(status_decay)

func _on_status_increment(status_type: Global.STATUS_TYPE, application_amount: float):
	if !available_statuses.keys().has(status_type):
		return
	if statuses.has(status_type):
		return
	else:
		if available_statuses[status_type] < 1:
			available_statuses[status_type] += (application_amount/times_applied)
			if is_instance_valid(resistance_timer):
				resistance_timer.wait_time = 10 * times_applied
				resistance_timer.start()
			else:
				resistance_timer = Timer.new()
				add_child(resistance_timer)
				
			if is_instance_valid(decay_timer):
				decay_timer.start()
			else:
				add_child(decay_timer)
			if decay_tween:
				decay_tween.kill()
			statuses_increased.emit(available_statuses)
			if available_statuses[status_type] >= 1.0:
				if !statuses.keys().has(status_type):
					statuses[status_type] = check_status_type(status_type)
					_apply_statuses(statuses.values())
					times_applied += 1

func _apply_statuses(effects: Array[status_effect]):
	if effects.size() == 0:
		return
	status_activated.emit(effects)
	if effects.size() > 0:
		for i: status_effect in effects:
			if i.damage_component_scene != null:
				child_damage_component = i.damage_component_scene.instantiate()
				add_child(child_damage_component)
				if i.effect_type == Global.STATUS_TYPE.BLEEDING:
					child_damage_component.owner = self.owner
			var material_overlay = mesh_to_affect.material_overlay
			mesh_to_affect["instance_shader_parameters/ember_core"] = i.ember_core
			mesh_to_affect["instance_shader_parameters/ember_mid"] = i.ember_mid
			mesh_to_affect["instance_shader_parameters/ember_edge"] = i.ember_edge
			mesh_to_affect["instance_shader_parameters/char_color"] = i.char_color
			mesh_to_affect["instance_shader_parameters/progress"] = i.progress
			mesh_to_affect["instance_shader_parameters/wave_density"] = i.wave_density
			mesh_to_affect["instance_shader_parameters/wave_speed"] = i.wave_speed
			mesh_to_affect["instance_shader_parameters/wave_amplitude"] = i.wave_amplitude
			mesh_to_affect["instance_shader_parameters/ember_brightness"] = i.ember_brightness
			mesh_to_affect["instance_shader_parameters/noise_scale"] = i.noise_scale
			mesh_to_affect["instance_shader_parameters/edge_sharpness"] = i.edge_sharpness
			mesh_to_affect["instance_shader_parameters/char_opacity"] = i.char_opacity
			mesh_to_affect["instance_shader_parameters/turbulence"] = i.turbulence
			mesh_to_affect["instance_shader_parameters/flicker_speed"] = i.flicker_speed
			mesh_to_affect["instance_shader_parameters/time_scale_noise_slow"] = i.time_scale_noise_slow
			mesh_to_affect["instance_shader_parameters/time_scale_noise_fast"] = i.time_scale_noise_fast
			material_overlay["shader_parameter/time_scale_turbulence"] = i.time_scale_turbulence
			material_overlay["shader_parameter/time_scale_flicker"] = i.time_scale_flicker


func check_status_type(status: Global.STATUS_TYPE) -> status_effect:
	match status:
		Global.STATUS_TYPE.BURNING:
			get_tree().create_timer(burning_preload.duration).timeout.connect(remove_status.bind(burning_preload))
			return burning_preload
		Global.STATUS_TYPE.BLEEDING:
			get_tree().create_timer(bleeding_preload.duration).timeout.connect(remove_status.bind(bleeding_preload))
			reduce_resistances(.15, bleeding_preload.duration)
			return bleeding_preload
		Global.STATUS_TYPE.POISONED:
			get_tree().create_timer(poisoned_preload.duration).timeout.connect(remove_status.bind(poisoned_preload))
			return poisoned_preload
		Global.STATUS_TYPE.SLEEP:
			get_tree().create_timer(sleep_preload.duration).timeout.connect(remove_status.bind(sleep_preload))
			return sleep_preload
		_:
			return burning_preload

func status_decay():
	if decay_tween:
		decay_tween.kill()

	decay_tween = create_tween()
	decay_tween.set_parallel()
	
	for i in available_statuses:
		if statuses.has(i): break
		var start_value = available_statuses[i]
		
		decay_tween.tween_method(
			func(v: float)->void:
				statuses_increased.emit(available_statuses)
				available_statuses[i] = v,
			start_value,
			0.0,
			decay_time
		)

func remove_status(effect: status_effect):
	if statuses.has(effect.effect_type):
		status_removed.emit(effect)
		statuses.erase(effect.effect_type)
		if is_instance_valid(child_damage_component):
			child_damage_component.queue_free()
		available_statuses[effect.effect_type] = 0
		if mesh_to_affect:
			mesh_to_affect["instance_shader_parameters/progress"] = 0
			mesh_to_affect["instance_shader_parameters/wave_density"] = 0
			mesh_to_affect["instance_shader_parameters/wave_speed"] = 0
			mesh_to_affect["instance_shader_parameters/wave_amplitude"] = 0
			mesh_to_affect["instance_shader_parameters/ember_brightness"] = 0
			mesh_to_affect["instance_shader_parameters/noise_scale"] = 0
			mesh_to_affect["instance_shader_parameters/edge_sharpness"] = 0
			mesh_to_affect["instance_shader_parameters/char_opacity"] = 0
			mesh_to_affect["instance_shader_parameters/turbulence"] = 0
			mesh_to_affect["instance_shader_parameters/flicker_speed"] = 0
			mesh_to_affect["instance_shader_parameters/time_scale_noise_slow"] = 0
			mesh_to_affect["instance_shader_parameters/time_scale_noise_fast"] = 0

func _on_death():
	for i in statuses.values():
		remove_status(i)
	for i in get_children():
		if is_instance_valid(i) && i is DamageComponent:
			i.queue_free()
		
func reduce_resistances(amount: float, duration: float):
	var stored_resists: Dictionary = hurtbox.damage_resistances.duplicate()
	for i in hurtbox.damage_resistances:
		hurtbox.damage_resistances[i] *= (1.0 - amount)
	await get_tree().create_timer(duration).timeout
	for i in stored_resists:
		hurtbox.damage_resistances[i] = stored_resists[i]
