shader_type spatial;
render_mode cull_disabled;
uniform float focus = 0.;
void fragment(){
	vec3 c = COLOR.rgb;
	float gilt = smoothstep(.24,.63,c.r-c.b)*smoothstep(.13,.42,c.g);
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO = c*.62;
	ROUGHNESS = .76-.48*gilt;
	METALLIC = .46*gilt;
	EMISSION = c*(.21+.26*gilt+.2*focus)+focus*rim*vec3(.128,.057,.058);
}
