shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform bool running = false;
void fragment(){
	vec2 grid=fract(UV*vec2(71.,46.))-.5;
	float mask=smoothstep(.21,.38,length(grid));
	float streak=smoothstep(.26,.28,UV.x+.4*UV.y)*(1.-smoothstep(.38,.412,UV.x+.4*UV.y));
	ALBEDO=vec3(.013,.014,.031)+streak*.065+vec3(.16,.047,.006)*(running?1.:0.);
	ALPHA=(running?.22:.67)+.15*mask;
}
