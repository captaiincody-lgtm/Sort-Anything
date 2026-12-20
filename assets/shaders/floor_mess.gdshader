shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// An oil stain or a drift of sawdust on the garage floor. `clean` 0 -> 1 fades it away.
uniform int kind = 0;           // 0 oil, 1 dust
uniform float clean = 0.0;
uniform float seed = 0.0;
uniform float highlight = 0.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float n = noise(UV * 5.0) * 0.6 + noise(UV * 13.0) * 0.4;
	float r = length(p) + (n - 0.5) * 0.55;
	float body = 1.0 - smoothstep(0.55, 0.85, r);
	float a;
	vec3 c;
	if (kind == 0) {
		c = mix(vec3(0.04, 0.035, 0.03), vec3(0.12, 0.1, 0.09), noise(UV * 30.0));
		float ring = smoothstep(0.45, 0.7, r) * body;
		c += vec3(0.05, 0.03, 0.06) * ring;  // a faint rainbow edge
		a = body * 0.82;
		METALLIC = 0.0;
		ROUGHNESS = 0.25;
	} else {
		c = mix(vec3(0.62, 0.5, 0.33), vec3(0.78, 0.66, 0.46), noise(UV * 40.0));
		a = body * smoothstep(0.2, 0.7, noise(UV * 22.0) + 0.3);
		ROUGHNESS = 1.0;
	}
	ALBEDO = c;
	ALPHA = a * (1.0 - clean);
	EMISSION = vec3(1.0, 0.8, 0.4) * highlight * 0.25 * body;
}
