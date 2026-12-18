shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
void fragment() {
	vec3 c = COLOR.rgb;
	float brass = smoothstep(0.13,0.63,c.r-c.b);
	float light = smoothstep(.48,.86,c.g)*smoothstep(.38,.87,c.b);
	float drift = sin(TIME*.84+VERTEX.x*.51+VERTEX.y*.9);
	ALBEDO = .56*c;
	ROUGHNESS = .54-.22*brass;
	METALLIC = .37*brass;
	EMISSION = c*(.34+brass*.13+light*(.66+.104*drift));
}
