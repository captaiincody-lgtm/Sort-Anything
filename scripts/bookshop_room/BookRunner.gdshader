shader_type spatial;
uniform vec3 cloth : source_color;
varying vec2 floor_pos;

void vertex(){
	floor_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment(){
	vec2 local = vec2(abs(floor_pos.x)-9.38, floor_pos.y);
	vec2 inset = vec2(1.04,8.8) - abs(local);
	float d = min(inset.x,inset.y);
	float along = inset.x < inset.y ? local.y : local.x;
	float braid = abs(fract(along * 3.0)-.5)*.085;
	float edge = min(abs(d-.088)-.018, abs(d-.168-braid)-.009);
	float aa = max(.001,.65*fwidth(edge));
	float thread = 1.-smoothstep(-aa,aa,edge);
	ALBEDO = mix(cloth*(.96+.04*cos(local.y*75.)),vec3(.86,.50,.134),thread);
	ROUGHNESS = .88;
}
