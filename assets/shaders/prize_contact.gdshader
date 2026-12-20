shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 p = UV*2.-1.;
	float edge = max(0.,1.-dot(p,p));
	ALBEDO = vec3(.004,.001,.014);
	ALPHA = edge*edge*.74;
}
