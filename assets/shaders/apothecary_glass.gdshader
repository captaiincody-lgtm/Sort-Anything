shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Tall window reflections and light caught in the blown rim. No screen copy per bottle.
void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.0-clamp(dot(n,VIEW),0.,1.);
	float rim = smoothstep(.36,.86,edge);
	float reflection = 1.-smoothstep(.013,.055,abs(n.x+.47));
	reflection *= smoothstep(-.38,-.15,n.y)*(1.-smoothstep(.48,.7,n.y));
	float stripe = (1.-smoothstep(.009,.028,abs(n.x-.68)))*smoothstep(-.37,.03,n.y);
	float heel = smoothstep(.4,.58,-n.y);
	float gleam = max(reflection*.46,stripe*.52);
	ALBEDO = mix(vec3(.29,.55,.8),vec3(.79,.96,1.),max(rim,gleam));
	ALBEDO += vec3(.18,.1,.08)*heel;
	ALPHA = clamp(.044+edge*.09+rim*.37+gleam+.09*heel,.035,.92);
}
