shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

instance uniform vec3 ember_core : source_color = vec3(1.0, 0.95, 0.4);
instance uniform vec3 ember_mid : source_color = vec3(1.0, 0.55, 0.1);
instance uniform vec3 ember_edge : source_color = vec3(1.0, 0.25, 0.0);
instance uniform vec3 char_color : source_color = vec3(0.12, 0.08, 0.05);

instance uniform float progress : hint_range(0.0, 1.0) = 0.65;

instance uniform float wave_density : hint_range(1.0, 50.0) = 15.0;
instance uniform float wave_speed : hint_range(0.0, 10.0) = 3.0;
instance uniform float wave_amplitude : hint_range(0.0, 1.0) = 0.35;

instance uniform float ember_brightness : hint_range(0.0, 30.0) = 18.0;
instance uniform float noise_scale : hint_range(0.01, 12.0) = 0.2;
instance uniform float edge_sharpness : hint_range(0.01, 1.0) = 0.22;
instance uniform float char_opacity : hint_range(0.0, 1.0) = 0.85;
instance uniform float turbulence : hint_range(0.0, 2.0) = 1.1;
instance uniform float flicker_speed : hint_range(0.0, 15.0) = 8.5;

// --- NEW TIME CONTROL UNIFORMS ---
instance uniform float time_scale_noise_slow : hint_range(0.0, 5.0) = 1.0;
instance uniform float time_scale_noise_fast : hint_range(0.0, 5.0) = 1.0;
uniform float time_scale_turbulence : hint_range(0.0, 5.0) = 1.0;
uniform float time_scale_flicker    : hint_range(0.0, 5.0) = 1.0;

uniform sampler3D noise_texture : repeat_enable, filter_nearest_mipmap_anisotropic;
global uniform float FOV : hint_range(20, 120) = 75;
varying float local_y;

float get_noise(sampler3D tex, vec3 pos) {
    return texture(tex, pos).r * 2.0 - 1.0;
}

void vertex() {
	local_y = VERTEX.y;

	// Custom camera projection calculation
	float scale = 1.0 / tan(FOV * 0.5 * PI / -180.0);
	PROJECTION_MATRIX[0][0] = scale / (-VIEWPORT_SIZE.x / VIEWPORT_SIZE.y);
	PROJECTION_MATRIX[1][1] = scale;
}

void fragment() {
    vec3 pos = vec3(UV * noise_scale, 0.0);
    
    // Controlled by separate noise time scales
    float t_slow = TIME * time_scale_noise_slow;
    float t_fast = TIME * time_scale_noise_fast;
    
    float n1 = get_noise(noise_texture, pos * 1.1);
    float n2 = get_noise(noise_texture, pos * 2.4 + vec3(t_slow * 0.4, t_slow * 0.35, 0.0));
    float n3 = get_noise(noise_texture, pos * 4.7 + vec3(t_fast * 0.7, t_fast * 0.6, t_fast * 0.3));
    
    float combined = n1 * 0.5 + n2 * 0.35 + n3 * 0.15;
    
    // Controlled by turbulence time scale
    float t_turb = TIME * time_scale_turbulence;
    float turb = get_noise(noise_texture, pos * 7.8 + vec3(t_turb * 1.1, t_turb * 0.9, t_turb * 1.3)) * turbulence * 0.18;
    combined += turb;
    
    combined = (combined + 1.0) * 0.5;
    
    vec2 wave_uv = UV + (combined * 0.15);
    
    // Wave speed already has its own existing uniform multiplier (wave_speed)
    float w1 = sin((wave_uv.x + wave_uv.y) * wave_density - TIME * wave_speed);
    float w2 = sin((wave_uv.x - wave_uv.y) * wave_density + TIME * (wave_speed * 0.8));
    
    float wave_pattern = (w1 + w2) * 0.5;
    wave_pattern = pow((wave_pattern + 1.0) * 0.5, 2.0);
    
    float local_burn = clamp(progress + (wave_pattern * wave_amplitude) - (wave_amplitude * 0.5), 0.0, 1.0);

    float threshold = 1.0 - local_burn;
    float burn_front = smoothstep(threshold - 0.15, threshold + edge_sharpness, combined);
    
    float fire_t = clamp((combined - threshold) / (edge_sharpness + 0.1), 0.0, 1.0);
    vec3 fire_color = mix(ember_edge, ember_mid, smoothstep(0.0, 0.45, fire_t));
    fire_color = mix(fire_color, ember_core, smoothstep(0.35, 1.0, fire_t));
    
    vec3 final_color = mix(char_color, fire_color * 1.4, burn_front);
    
    EMISSION = fire_color * burn_front * ember_brightness;
    
    // Controlled by flicker time scale (modifies the final flicker rate)
    float t_flicker = TIME * time_scale_flicker;
    float flicker_noise = get_noise(noise_texture, vec3(UV * noise_scale * 5.2, t_flicker * flicker_speed * 0.08));
    float edge_flicker = smoothstep(0.0, 0.8, burn_front) * (0.6 + 0.4 * flicker_noise);
    
    float alpha = mix(char_opacity, 0.96, edge_flicker);
    
    ALBEDO = final_color;
    ALPHA = alpha;
	DEPTH = 1.0 - (1.0 - FRAGCOORD.z) * 0.7;
}
