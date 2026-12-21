shader_type spatial;
// Hardboard pegboard (2.4 x 1.3 m). With `outlines` on, the six tool zones show marker
// silhouettes where each tool hangs: Dad's shadow board, traced by Alice.
uniform int tools[6];
uniform float outlines = 0.0;
uniform vec2 board_size = vec2(2.4, 1.3);

float hole(vec2 p){ vec2 g = fract(p / 0.0254) - 0.5; return 1.0 - smoothstep(0.17, 0.24, length(g)); }
float capsule(vec2 p, vec2 a, vec2 b, float r){ vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - r; }

// Local metres from each hook. The claim decides which profile Alice traced.
float profile(vec2 p, int kind){
	p.x = abs(p.x);
	if (kind == 0) {
		float ends = min(length(p - vec2(0., .024)) - .025, length(p - vec2(0., .225)) - .023);
		return min(ends, capsule(p, vec2(0., .025), vec2(0., .22), .011));
	}
	if (kind == 1) {
		return min(capsule(p,vec2(0.,.017),vec2(0.,.092),.017),capsule(p,vec2(0.,.095),vec2(0.,.228),.005));
	}
	if (kind == 2) {
		return min(capsule(p,vec2(0.,.014),vec2(0.,.278),.014),max(p.x-.043,abs(p.y-.283)-.02));
	}
	if (kind == 3) {
		return min(capsule(p,vec2(.029,.01),vec2(.004,.126),.01),capsule(p,vec2(.004,.123),vec2(.002,.181),.008));
	}
	if (kind == 4) {
		return min(max(p.x-.037,abs(p.y-.04)-.04),max(abs(p.x-.026)-.009,abs(p.y-.096)-.025));
	}
	return min(max(p.x-.04,abs(p.y-.05)-.05),max(p.x-.036+.08*(p.y-.09),abs(p.y-.216)-.13));
}

void fragment(){
	vec2 p = UV * board_size;
	vec3 base = vec3(0.40, 0.25, 0.125) * (0.92 + 0.08 * fract(sin(dot(floor(p * 40.0), vec2(12.9, 78.2))) * 43758.5));
	float coverage = smoothstep(.006, .023, length(fwidth(p)));
	vec3 c = mix(base, vec3(0.045, 0.024, 0.019), mix(hole(p), .13, coverage) * 0.93);
	if (outlines > 0.5) {
		// zones: 2 columns x 3 rows, 12 slots each, tools hang vertically
		float zw = board_size.x * 0.5, zh = board_size.y / 3.0;
		vec2 z = floor(p / vec2(zw, zh));
		vec2 q = p - z * vec2(zw, zh);
		float slot = floor((q.x - 0.05) / 0.095);
		if (slot >= 0.0 && slot < 12.0) {
			float sx = 0.05 + slot * 0.095 + 0.0475;
			int kind = tools[clamp(int(z.x + 2.0*z.y), 0, 5)];
			float d = kind < 0 ? 1.0 : abs(profile(q - vec2(sx,.067), kind) - .002) - .0022;
			c = mix(c, vec3(0.05, 0.05, 0.06), (1.0 - smoothstep(0.0, 0.003, d)) * 0.9);
		}
		float frame_d = min(min(q.x, zw - q.x), min(q.y, zh - q.y));
		c = mix(c, vec3(0.92, 0.9, 0.82), (1.0 - smoothstep(0.006, 0.012, frame_d)) * 0.8);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
