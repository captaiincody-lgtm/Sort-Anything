shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 accent : source_color;
uniform vec3 complexion : source_color;
uniform vec3 locks : source_color;
uniform vec3 eyes : source_color;
void fragment(){
	vec3 c = COLOR.rgb;
	if (COLOR.a < .4) c = accent * clamp(c.b/.34,.23,1.);
	else if (COLOR.a < .58) c = eyes * (c.g/.59);
	else if (COLOR.a < .75) c *= complexion/vec3(1.,.53,.30);
	else if (COLOR.a < .93) c = locks * (c.r/.26);
	ALBEDO = c*.56;
	ROUGHNESS = .89;
	EMISSION = c*(.55 + smoothstep(.8,.98,c.g)*.24);
}
