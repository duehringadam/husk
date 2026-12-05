shader_type canvas_item;

uniform vec2 blur_dir = vec2(1.0, 1.0); // Bottom-right diagonal vector
uniform float blur_strength : hint_range(0.0, 0.05) = 0.0;
uniform int samples : hint_range(2, 16) = 8;

void fragment() {
	vec4 col = vec4(0.0);
	vec2 dir = normalize(blur_dir) * blur_strength;
	
	for (int i = 0; i < samples; i++) {
		float t = float(i) / float(samples - 1);
		col += texture(TEXTURE, UV + dir * t);
	}
	
	COLOR = (col / float(samples)) * COLOR;
}
