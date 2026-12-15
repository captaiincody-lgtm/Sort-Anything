shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D skyline : source_color, filter_nearest, repeat_disable;

// Quantize rain on the glass separately from the distant town.
void fragment() {
	vec2 pane = floor(UV * vec2(216.,288.)) / vec2(216.,288.);
	vec2 offset = normalize((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.)).xyz).xy;
	vec3 sky = texture(skyline, UV * 0.87 + 0.065 - offset * vec2(0.058,-0.047)).rgb;
	float rain = 0.0;
	for (int i=0; i<2; i++) {
		float d = float(i);
		vec2 p = vec2((pane.x+pane.y*.095)*(55.+d*40.),pane.y*(5.+d*2.)-TIME*(2.3+d*1.4));
		float n = fract(sin(dot(floor(p), vec2(41.46,19.72))) * 1534.2);
		vec2 q = fract(p);
		if(n>.68 && abs(q.x-n+.45)<.117 && q.y<.16) {
			rain += (1.-q.y*6.)*.21;
		}
	}
	ALBEDO = 1.3*sky + rain*vec3(.52,.72,.95);
}
