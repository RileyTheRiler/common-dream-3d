shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 reflected_teal : source_color = vec4(0.35, 0.48, 0.43, 1.0);
varying vec2 water_position;

void vertex() {
	water_position = VERTEX.xz;
}

void fragment() {
	vec2 water = water_position;
	float ripple = sin(water.y * 36.0 + sin(water.x * 2.8) * 1.4 - TIME * 1.15);
	float cross_wave = sin(water.y * 9.0 - water.x * 3.2 + TIME * 0.58);
	float broken_light = smoothstep(-0.10, 0.92, ripple + cross_wave * 0.55);
	float fade = 1.0 - smoothstep(0.04, 0.94, UV.y);
	float along_hull = mix(0.50, 1.0, smoothstep(-0.75, 0.60, sin(water.x * 3.4 + cross_wave)));
	ALBEDO = reflected_teal.rgb;
	ALPHA = fade * (0.065 + broken_light * 0.30 * along_hull);
}
