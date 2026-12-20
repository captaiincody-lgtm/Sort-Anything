shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
// A brief radial burst around the rim. The center stays clear for the next throw.
uniform vec4 tint : source_color = vec4(1.);
uniform float progress = 0.;
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y, p.x) * 1.90986;
	float t = progress;
	float sector = floor(a);
	float offset = .08 * sin(sector*4.57);
	vec2 ray = abs(vec2(fract(a)-.5, r-(.49+.38*t+offset)));
	float sparkle = 1.-smoothstep(.045,.065, min(ray.x+ray.y*.42,ray.x*.24+ray.y*1.8));
	float pulse = 1.-smoothstep(.003,.017,abs(r-.44-.39*t));
	ALBEDO = mix(tint.rgb,vec3(1.,.89,.57),.58)*2.;
	ALPHA = max(pulse*.69,sparkle)*(1.-smoothstep(.15,1.,t));
}
