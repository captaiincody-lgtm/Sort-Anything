shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying float height;
uniform float surface=7.82;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	height=center.y;
}
void fragment(){
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.2);
	float glint=pow(max(dot(NORMAL,normalize(vec3(-.43,.61,.63))),0.),21.);
	ALBEDO=mix(vec3(.056,.46,.73),vec3(.66,1.,1.),edge+.77*glint);
	ALPHA=clamp(.055+.89*edge+.96*glint,0.,1.)*(1.-smoothstep(surface-.11,surface,height));
}
