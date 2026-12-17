shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment() {
	ALBEDO=vec3(.006,.008,.039);
	ALPHA=.83*(1.-smoothstep(.09,.53,distance(UV,vec2(.5))));
}
