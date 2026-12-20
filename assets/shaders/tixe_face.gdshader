shader_type spatial;
render_mode unshaded, cull_disabled;
// TIX-E's CRT face: two pixel eyes that blink, look about and turn into happy arcs; scanlines.
uniform float blink = 0.0;
uniform float happy = 0.0;
uniform vec2 look = vec2(0.0);
uniform vec3 phosphor : source_color = vec3(0.45, 1.0, 0.6);

float box(vec2 p, vec2 b, float r){ vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

void fragment(){
	vec2 uv = UV * vec2(1.0, 0.75) - vec2(0.5, 0.375);
	uv = floor(uv * 48.0) / 48.0; // chunky pixels
	float e = 1.0;
	for (int i = 0; i < 2; i++){
		vec2 c = vec2(i == 0 ? -0.15 : 0.15, 0.03) + look * 0.05;
		vec2 p = uv - c;
		float d_open = box(p, vec2(0.055, 0.085 * (1.0 - blink) + 0.006), 0.03);
		float d_happy = abs(length(p + vec2(0.0, 0.06)) - 0.075) - 0.018;
		d_happy = p.y < -0.03 ? 1.0 : d_happy;
		e = min(e, mix(d_open, d_happy, happy));
	}
	float mouth = box(uv - vec2(0.0, -0.13), vec2(0.06 + happy * 0.03, 0.01 + happy * 0.008), 0.01);
	float ink = step(min(e, mouth), 0.0);
	float scan = 0.78 + 0.22 * step(0.5, fract(UV.y * 90.0));
	float vign = 1.0 - smoothstep(0.35, 0.62, length((UV - 0.5) * vec2(1.0, 0.8)));
	vec3 bg = vec3(0.03, 0.08, 0.06) * vign;
	vec3 col = mix(bg, phosphor * 1.6, ink) * scan;
	ALBEDO = col;
	EMISSION = col * 1.2;
}
