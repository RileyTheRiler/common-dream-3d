shader_type canvas_item;
// Common Dream: first dream shader (Phase 2 look test).
// Full-screen pass over the 3D view. The middle of the frame stays readable;
// toward the edges the picture softens, drifts like heat haze and fades into
// a colour, the way a remembered room loses its corners.
// Painterly smoothing is a small 4-sector Kuwahara filter.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float paint_radius : hint_range(0.0, 4.0) = 2.0;   // pixels; 0 = off
uniform float wobble : hint_range(0.0, 0.02) = 0.004;      // uv units at the edge
uniform float breathe : hint_range(0.0, 0.02) = 0.004;     // slow zoom in and out
uniform float edge_blur : hint_range(0.0, 6.0) = 3.0;      // mip level at the corners
uniform float edge_start : hint_range(0.0, 1.0) = 0.32;
uniform float edge_end : hint_range(0.0, 1.5) = 0.85;
uniform float vignette : hint_range(0.0, 1.0) = 0.45;
uniform vec4 vignette_color : source_color = vec4(0.03, 0.05, 0.07, 1.0);
uniform float bloom : hint_range(0.0, 1.0) = 0.25;
uniform float chroma : hint_range(0.0, 0.01) = 0.0025;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_mix : hint_range(0.0, 1.0) = 0.0;
uniform float lift : hint_range(0.0, 0.3) = 0.0;
uniform float grain : hint_range(0.0, 0.2) = 0.03;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 kuwahara(vec2 uv, vec2 px, float r) {
	int ir = int(r);
	vec3 best = texture(screen_tex, uv).rgb;
	float best_var = 1e9;
	for (int s = 0; s < 4; s++) {
		vec2 dir = vec2(s % 2 == 0 ? -1.0 : 1.0, s < 2 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0);
		vec3 sum2 = vec3(0.0);
		float n = 0.0;
		for (int x = 0; x <= ir; x++) {
			for (int y = 0; y <= ir; y++) {
				vec3 c = texture(screen_tex, uv + vec2(float(x), float(y)) * dir * px).rgb;
				sum += c;
				sum2 += c * c;
				n += 1.0;
			}
		}
		vec3 mean = sum / n;
		vec3 v = sum2 / n - mean * mean;
		float var = v.r + v.g + v.b;
		if (var < best_var) {
			best_var = var;
			best = mean;
		}
	}
	return best;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float t = TIME;
	float aspect = px.y / px.x;
	vec2 c = (uv - 0.5) * vec2(aspect, 1.0);
	float d = length(c);
	float e = smoothstep(edge_start, edge_end, d) * strength;

	// Slow breathing toward the centre, haze drift at the edges.
	uv = 0.5 + (uv - 0.5) * (1.0 - breathe * strength * (0.5 + 0.5 * sin(t * 0.55)));
	uv += e * wobble * vec2(sin(uv.y * 17.0 + t * 0.9), cos(uv.x * 13.0 - t * 0.7));

	vec3 col = paint_radius > 0.5 ? kuwahara(uv, px, paint_radius * strength + 0.5) : texture(screen_tex, uv).rgb;

	// Colour fringe and softness grow toward the corners.
	vec2 off = (uv - 0.5) * chroma * e * 4.0;
	vec3 fringe = vec3(texture(screen_tex, uv + off).r, col.g, texture(screen_tex, uv - off).b);
	col = mix(col, fringe, e);
	vec3 soft = textureLod(screen_tex, uv, edge_blur * e).rgb;
	col = mix(col, soft, clamp(e * 1.2, 0.0, 1.0));

	// Soft halo around bright things.
	vec3 halo = textureLod(screen_tex, uv, 4.5).rgb;
	col += max(halo - 0.35, vec3(0.0)) * bloom * strength;

	// Grade.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, mix(1.0, saturation, strength));
	col = mix(col, col * tint.rgb * 1.6, tint_mix * strength);
	col = col * (1.0 - lift * strength) + lift * strength;
	col = mix(col, vignette_color.rgb, clamp(e * vignette * 1.4, 0.0, 1.0));
	col += (hash(floor(FRAGCOORD.xy) + fract(t) * 91.0) - 0.5) * grain * strength;

	COLOR = vec4(col, 1.0);
}
