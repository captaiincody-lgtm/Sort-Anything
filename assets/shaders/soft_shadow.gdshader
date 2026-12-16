shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment(){
	vec2 p=abs(2.*UV-1.);
	ALBEDO=vec3(.009,.003,.014);
	ALPHA=.64*(1.-smoothstep(.183,1.,length(p*p)));
}
