shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment(){
	vec2 d = abs(UV * 2.0 - 1.0);
	float radius = mix(length(d), max(d.x,d.y), .32);
	ALBEDO = vec3(.015,.01,.008);
	ALPHA = .45 * (1.0 - smoothstep(.25, 1.0, radius));
}
