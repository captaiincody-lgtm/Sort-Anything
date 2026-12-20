shader_type spatial;
// Hardboard pegboard (2.4 x 1.3 m). With `outlines` on, the six tool zones show marker
// silhouettes where each tool hangs: Dad's shadow board, traced by Alice.
uniform float outlines = 0.0;
uniform vec2 board_size = vec2(2.4, 1.3);

float hole(vec2 p){ vec2 g = fract(p / 0.0254) - 0.5; return 1.0 - smoothstep(0.17, 0.24, length(g)); }
float capsule(vec2 p, vec2 a, vec2 b, float r){ vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - r; }

void fragment(){
	vec2 p = UV * board_size;
	vec3 base = vec3(0.55, 0.40, 0.25) * (0.92 + 0.08 * fract(sin(dot(floor(p * 40.0), vec2(12.9, 78.2))) * 43758.5));
	vec3 c = mix(base, vec3(0.08, 0.06, 0.05), hole(p) * 0.85);
	if (outlines > 0.5) {
		// zones: 2 columns x 3 rows, 12 slots each, tools hang vertically
		float zw = board_size.x * 0.5, zh = board_size.y / 3.0;
		vec2 z = floor(p / vec2(zw, zh));
		vec2 q = p - z * vec2(zw, zh);
		float slot = floor((q.x - 0.05) / 0.095);
		if (slot >= 0.0 && slot < 12.0) {
			float sx = 0.05 + slot * 0.095 + 0.0475;
			float d = abs(capsule(q, vec2(sx, 0.08), vec2(sx, zh - 0.08), 0.03)) - 0.004;
			c = mix(c, vec3(0.05, 0.05, 0.06), (1.0 - smoothstep(0.0, 0.003, d)) * 0.9);
		}
		float frame_d = min(min(q.x, zw - q.x), min(q.y, zh - q.y));
		c = mix(c, vec3(0.92, 0.9, 0.82), (1.0 - smoothstep(0.006, 0.012, frame_d)) * 0.8);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
