shader_type spatial;
varying vec3 local;
varying vec3 tint;
uniform vec3 span;
void vertex() {
	local = VERTEX/span;
	tint = COLOR.rgb;
}
void fragment() {
	bool spine = local.z > .49;
	float paper = 1.-smoothstep(.34,.40,abs(local.y));
	if(spine){paper = 0.;}
	vec3 dye = tint;
	if(spine && abs(abs(local.x)-.34)<.034){dye=vec3(.83,.49,.12);}
	ALBEDO = mix(dye,vec3(.79,.63,.44),paper);
	ROUGHNESS = .76;
}
