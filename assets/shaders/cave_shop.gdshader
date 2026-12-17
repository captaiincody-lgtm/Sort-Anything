shader_type spatial;
render_mode cull_disabled, specular_disabled;
void fragment(){
	vec3 c = COLOR.rgb;
	float glow = smoothstep(.60,.805,c.g)*smoothstep(.66,.84,max(c.r,c.b));
	ALBEDO = c*.75;
	ROUGHNESS = .74;
	EMISSION = c*(.231+glow*(.565+.073*sin(TIME*3.)));
}
