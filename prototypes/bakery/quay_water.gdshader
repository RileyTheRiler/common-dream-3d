shader_type spatial;
render_mode unshaded;

uniform vec4 deep_water : source_color = vec4(0.094, 0.176, 0.208, 1.0);
uniform vec4 bruised_plum : source_color = vec4(0.282, 0.208, 0.298, 1.0);
uniform vec4 sodium_gold : source_color = vec4(0.847, 0.678, 0.322, 1.0);
uniform vec2 reflection_origin = vec2(2.35, 1.25);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 water = world_position.xz;
	vec2 reflection = water - reflection_origin;
	float ripple = sin(water.y * 20.0 + sin(water.x * 2.8) * 1.4 - TIME * 1.3);
	float cross_wave = sin(water.y * 7.5 - water.x * 2.6 + TIME * 0.64);
	float drift = 0.15 * cross_wave + 0.06 * ripple;
	float length_fade = smoothstep(0.0, 0.4, reflection.y) * exp(-max(reflection.y, 0.0) * 0.24);
	float width = 0.20 + max(reflection.y, 0.0) * 0.08;
	float core = 1.0 - smoothstep(0.0, width, abs(reflection.x + drift));
	float spill = 1.0 - smoothstep(0.0, width * 3.8, abs(reflection.x + drift));
	float broken_light = smoothstep(-0.35, 0.86, ripple + cross_wave * 0.4);
	float reflection_light = (core * broken_light * 0.92 + spill * 0.16) * length_fade;
	vec3 base = mix(deep_water.rgb, bruised_plum.rgb, 0.36 + cross_wave * 0.12);
	ALBEDO = mix(base + ripple * 0.006, sodium_gold.rgb, reflection_light);
}
