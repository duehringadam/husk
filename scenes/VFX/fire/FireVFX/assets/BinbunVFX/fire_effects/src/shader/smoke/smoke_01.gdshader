shader_type spatial;

render_mode blend_mix, unshaded, shadows_disabled, depth_draw_never;

uniform sampler2D noise_texture_1 : filter_nearest, repeat_enable;
uniform sampler2D noise_texture_2 : filter_nearest, repeat_enable;
uniform vec2 mask_from = vec2(0.5);
uniform float mask_scale = 0.4;
uniform float edge_softness = 1.0;

void vertex() {
	mat4 modified_model_view = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = modified_model_view * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	// Match the flame's viewmodel depth compression so smoke draws cleanly on top of walls
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float ndc_z = POSITION.z / POSITION.w;
	ndc_z = -1.0 + (ndc_z + 1.0) * 0.7;
	POSITION.z = ndc_z * POSITION.w;
#else
	POSITION.z = POSITION.w - (POSITION.w - POSITION.z) * 0.7;
#endif
}

void fragment() {
	// 1. Compute radial mask first and discard transparent corners before sampling textures
	float mask = smoothstep(1.0 - mask_scale, 1.0, 1.0 - distance(mask_from, UV));
	if (mask <= 0.001) {
		discard;
	}

	// 2. Sample noise with cheap linear filtering
	float warp_noise = texture(noise_texture_2, UV + vec2(0.0, -TIME * 0.2)).r;
	vec2 uv_offset = vec2(COLOR.r * 2.0);
	float noise = texture(noise_texture_1, mix(UV * 0.3, UV * 0.25, warp_noise) + uv_offset).r;

	float masked_noise = mask * noise;
	float final_alpha = smoothstep(0.1, edge_softness, masked_noise) * COLOR.a * 0.4;

	ALBEDO = mix(vec3(0.4), vec3(0.1), COLOR.a);
	ALPHA = final_alpha;
}
