shader_type spatial;
render_mode cull_back;
// Outside the house at night, all procedural and world-space so pieces line up.
// kind 0: lap siding  1: lawn  2: concrete  3: roof shingles  4: asphalt street
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p){ return noise(p) * 0.5 + noise(p * 2.1) * 0.3 + noise(p * 4.7) * 0.2; }

void vertex(){
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment(){
	vec3 c;
	float rough = 0.85;
	vec2 along = abs(wnrm.x) > 0.5 ? wpos.zy : wpos.xy;
	if (kind == 0) {
		float board = fract(wpos.y / 0.2);
		float lip = smoothstep(0.0, 0.08, board) * (0.82 + 0.18 * board);
		c = vec3(0.411, 0.493, 0.558) * lip * (0.92 + 0.08 * fbm(along * vec2(0.6, 8.0)));
	} else if (kind == 1) {
		vec2 p = wpos.xz;
		float g = fbm(p * 1.4) * 0.6 + noise(p * 31.0) * 0.4;
		c = mix(vec3(0.055, 0.104, 0.049), vec3(0.17, 0.246, 0.088), g);
		c = mix(c, vec3(0.28, 0.27, 0.16), smoothstep(0.7, 0.9, fbm(p * 0.35)) * 0.5);
		rough = 0.95;
	} else if (kind == 2) {
		vec2 p = wpos.xz;
		float slab = step(0.97, fract(p.y / 1.5)) + step(0.985, fract(p.x / 1.7));
		c = vec3(0.46, 0.45, 0.43) * (0.86 + 0.14 * fbm(p * 3.0)) * (1.0 - min(slab, 1.0) * 0.35);
		c *= 1.0 - smoothstep(0.55, 0.8, fbm(p * 0.6 + 3.0)) * 0.25;
		if (p.y < -6.0) {
			// Patchy damp concrete, wheel tracks and contact shade under the parked hatchback.
			float wet = smoothstep(.45,.68,fbm(p*1.06) + noise(p*27.)*.08);
			float tracks = 1.-smoothstep(.086,.17,abs(abs(p.x-10.1)-.8));
			c *= .85 - wet*.22 - tracks*.08;
			vec2 q = max(abs(p-vec2(10.1,-16.6))-vec2(.66,1.64),vec2(0.));
			c *= .38+.62*smoothstep(0.,.5,length(q));
			rough = mix(.78,.27,wet);
		}
	} else if (kind == 3) {
		vec2 p = vec2(wpos.x + wpos.z, wpos.y * 3.2);
		float row = floor(p.y * 2.2);
		float tab = step(0.06, fract(p.x * 2.5 + row * 0.5));
		c = vec3(0.18, 0.16, 0.19) * (0.75 + 0.25 * hash(vec2(floor(p.x * 2.5 + row * 0.5), row))) * (0.7 + 0.3 * tab);
	} else {
		vec2 p = wpos.xz;
		c = vec3(0.12, 0.12, 0.13) * (0.8 + 0.2 * noise(p * 23.0));
		float dash = step(0.5, fract(p.x / 3.0)) * (1.0 - smoothstep(0.05, 0.08, abs(p.y + 3.0)));
		c = mix(c, vec3(0.75, 0.68, 0.36), dash);
	}
	ALBEDO = c * tint;
	ROUGHNESS = rough;
}
