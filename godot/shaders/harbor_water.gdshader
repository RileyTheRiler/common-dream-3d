shader_type spatial;
render_mode world_vertex_coords;
uniform vec3 water_color : source_color = vec3(0.065, 0.205, 0.225);
uniform float light_x = 4.8;
uniform float dawn = 0.0;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
	VERTEX.y += 0.038*sin(pos.z*2.6 + TIME) + 0.022*sin(pos.x*3.7 + pos.z*1.9 - TIME*1.3);
}
void fragment() {
	float eddy = sin(pos.x*9.4 + sin(pos.z*11.2 + TIME)) + sin(pos.z*31.0 + pos.x*3.0 - TIME*0.8);
	float chop = sin(eddy*1.1 + pos.z*18. + 1.8*sin(pos.x*4.1 + TIME) + TIME*1.7);
	float swell = sin(pos.z*6. + sin(pos.x*1.7 + TIME) - TIME);
	float glint = pow(max(0., chop*0.5 + swell*0.5), 3.);
	float stripe = exp(-abs(pos.x-light_x + 0.38*swell + 0.2*chop)*1.5);
	float distant = exp(-abs(pos.x-8.3+0.35*chop)*2.3);
	ALBEDO = water_color * (0.8 + 0.12*chop + 0.17*swell);
	EMISSION = water_color*(0.12 + dawn*0.32 + glint*0.62) + vec3(1.,0.45,0.12)*(stripe + distant*0.48)*(0.03+glint*0.58);
	ROUGHNESS = 0.69;
}
