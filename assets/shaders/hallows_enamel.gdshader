shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec3 c = COLOR.rgb;
	float lit = smoothstep(.63,.82,c.g)*smoothstep(.7,.86,max(c.r,c.b));
	ALBEDO = c;
	ROUGHNESS = .64;
	EMISSION = c*(.16 + lit*1.28);
}
