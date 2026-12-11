shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform bool ring_contact = false;
uniform float strength = 1.0;

void fragment() {
	vec2 offset = (UV - vec2(0.5)) * 2.0;
	float opacity;
	if (ring_contact) {
		float radius = length(offset);
		float contact = smoothstep(0.40, 0.68, radius)
			* (1.0 - smoothstep(0.71, 0.98, radius));
		float interior = 1.0 - smoothstep(0.42, 0.83, radius);
		opacity = contact * 0.23 + interior * 0.055;
	} else {
		float edge = length(max(abs(offset) - vec2(0.54), vec2(0.0)));
		opacity = (1.0 - smoothstep(0.06, 0.44, edge)) * 0.25;
	}
	ALBEDO = vec3(0.10, 0.075, 0.07);
	ALPHA = opacity * strength;
}
