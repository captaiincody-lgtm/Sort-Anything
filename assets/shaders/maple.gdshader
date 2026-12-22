shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sway = 0.;
void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	float gust = sin(TIME*1.4+p.z*.39);
	float ripple = sin(TIME*3.1+dot(p,vec3(2.53,.95,2.1)));
	VERTEX.y += sway * (.28*gust+.132*ripple) * (.57 - VERTEX.z);
}
void fragment(){
	vec3 c = pow(max(COLOR.rgb,vec3(0.)), vec3(1.64));
	ALBEDO = c;
	NORMAL = normalize(mix(FRONT_FACING? NORMAL : -NORMAL,VIEW,.27));
	ROUGHNESS = .86;
	BACKLIGHT = c*.52;
	EMISSION = c*.052;
}
