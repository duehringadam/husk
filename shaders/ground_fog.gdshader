shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// Assign a seamless 2D NoiseTexture2D (256x256)
uniform sampler2D noise_tex : filter_nearest, repeat_enable;

group_uniforms fog;
uniform float density : hint_range(0.0, 2.0) = 0.35;
uniform float noise_scale : hint_range(0.1, 4.0) = 1.0;
uniform vec2 drift_speed = vec2(0.03, 0.015);
// Softens intersection with floors, walls, and the player
uniform float soft_fade_distance : hint_range(0.05, 5.0) = 1.2;
// Fades out particles as the camera walks directly into them
uniform float camera_fade_distance : hint_range(0.1, 5.0) = 1.0;

group_uniforms look;
uniform vec4 fog_color : source_color = vec4(0.45, 0.53, 0.64, 1.0);
uniform float brightness : hint_range(0.0, 3.0) = 1.0;

varying float v_seed;

void vertex() {
	// Grab per-particle random value from ParticleProcessMaterial (custom.z is random 0..1)
	v_seed = INSTANCE_CUSTOM.z;

	// Standard Godot Y-Billboard / Full Particle Billboard matrix
	mat4 mat_world = mat4(
		normalize(INV_VIEW_MATRIX[0]),
		normalize(INV_VIEW_MATRIX[1]),
		normalize(INV_VIEW_MATRIX[2]),
		MODEL_MATRIX[3]
	);

	// Preserve particle rotation (INSTANCE_CUSTOM.x) and scale from ParticleProcessMaterial
	float rot = INSTANCE_CUSTOM.x;
	float c = cos(rot);
	float s = sin(rot);
	mat_world = mat_world * mat4(
		vec4(c, -s, 0.0, 0.0),
		vec4(s,  c, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);

	// Re-apply particle scale
	mat_world[0] *= length(MODEL_MATRIX[0].xyz);
	mat_world[1] *= length(MODEL_MATRIX[1].xyz);
	mat_world[2] *= length(MODEL_MATRIX[2].xyz);

	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	// 1. Radial circular fade (replaces square plane edge fade)
	float dist_from_center = length(UV - vec2(0.5)) * 2.0;
	float radial_mask = smoothstep(1.0, 0.15, dist_from_center);

	// Early exit outside the circle
	if (radial_mask <= 0.001) {
		discard;
	}

	// 2. Local UV noise offset by each particle's unique random seed
	vec2 seed_offset = vec2(v_seed * 13.7, v_seed * 29.3);
	vec2 uv1 = UV * noise_scale + seed_offset + drift_speed * TIME;
	vec2 uv2 = UV * (noise_scale * 1.6) - seed_offset - (drift_speed * 0.7) * TIME;
	float n = (texture(noise_tex, uv1).r + texture(noise_tex, uv2).r) * 0.5;

	// 3. Depth buffer proximity fade (soft particles against floor/walls)
	float raw_depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw_depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
#endif
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	float scene_depth = -view_pos.z;
	float fragment_depth = -VERTEX.z;
	float proximity_fade = clamp((scene_depth - fragment_depth) / soft_fade_distance, 0.0, 1.0);

	// 4. Near-camera fade (prevents screen-filling popping when walking through fog)
	float camera_fade = clamp((fragment_depth - 0.2) / camera_fade_distance, 0.0, 1.0);

	// 5. Multiply by COLOR.a so ParticleProcessMaterial alpha curves/fades still work
	float alpha = smoothstep(0.2, 0.85, n) * density * radial_mask * proximity_fade * camera_fade * COLOR.a;

	ALBEDO = fog_color.rgb * COLOR.rgb * brightness;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
