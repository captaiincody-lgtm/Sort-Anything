shader_type spatial;
render_mode cull_disabled;
// Arcade Prize Vault surfaces, all procedural (world-space so pieces tile seamlessly).
// finish 0: cosmic arcade carpet   1: riveted vault-steel walls   2: starry ceiling   3: maple toss lane
uniform int finish = 0;
varying vec3 wpos;
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float sd_tri(vec2 p, float r){ const float k = 1.7320508; p.x = abs(p.x) - r; p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0; p.x -= clamp(p.x, -2.0 * r, 0.0); return -length(p) * sign(p.y); }
mat2 rot(float a){ float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

vec3 carpet(vec2 p){
	vec3 base = vec3(0.055, 0.035, 0.12);
	vec3 pal[5] = vec3[5](vec3(1.0, 0.25, 0.62), vec3(0.2, 0.85, 1.0), vec3(1.0, 0.85, 0.2), vec3(0.62, 0.38, 1.0), vec3(0.5, 1.0, 0.35));
	vec3 col = base;
	for (int layer = 0; layer < 2; layer++){
		float sc = layer == 0 ? 1.6 : 3.1;
		vec2 q = p * sc + float(layer) * 17.3;
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5;
		float h = hash(cell + float(layer) * 4.1);
		float h2 = hash(cell.yx + 9.2);
		vec2 o = (vec2(hash(cell + 1.3), hash(cell + 7.7)) - 0.5) * 0.4;
		vec2 g = rot(h2 * 6.283) * (f - o);
		vec3 c = pal[int(h * 5.0) % 5];
		float d = 1.0;
		if (h < 0.3) d = abs(length(g) - 0.18) - 0.035;                       // rings
		else if (h < 0.55) d = abs(sd_tri(g, 0.16)) - 0.03;                    // triangles
		else if (h < 0.8) d = abs(g.y - 0.08 * sin(g.x * 22.0)) - 0.03 + step(0.3, abs(g.x)); // squiggles
		else if (h < 0.92) d = length(g) - 0.06;                               // dots
		col = mix(col, c * 0.9, (1.0 - smoothstep(0.0, 0.02, d)) * (layer == 0 ? 1.0 : 0.7));
	}
	// fibre noise
	col *= 0.88 + 0.12 * hash(floor(p * 140.0));
	return col;
}

vec3 vault_wall(vec3 w){
	vec2 p = vec2(w.x + w.z, w.y);
	vec3 plum = vec3(0.16, 0.1, 0.26);
	vec3 steel = vec3(0.42, 0.44, 0.52);
	vec2 cell = vec2(mod(p.x, 1.6), mod(p.y - 1.1, 1.4));
	float frame = step(cell.x, 0.06) + step(1.54, cell.x) + step(cell.y, 0.06) + step(1.34, cell.y);
	vec3 col = mix(plum, plum * 1.25, smoothstep(0.0, 1.4, cell.y));
	col = mix(col, steel * 0.7, clamp(frame, 0.0, 1.0));
	vec2 rv = vec2(mod(p.x, 0.4), mod(p.y - 1.1, 1.4));
	float rivet = 1.0 - smoothstep(0.018, 0.026, length(rv - vec2(0.2, 0.03)));
	col = mix(col, steel * 1.2, rivet * step(1.1, w.y));
	// wainscot under 1.1 m: diagonal neon stripes on dark
	if (w.y < 1.1){
		float s = fract((p.x + w.y) * 2.2);
		col = mix(vec3(0.07, 0.04, 0.13), vec3(0.32, 0.12, 0.5), step(0.8, s));
		col = mix(col, vec3(1.0, 0.85, 0.25), step(1.06, w.y) * step(w.y, 1.1));
	}
	return col;
}

vec3 ceiling(vec2 p){
	vec3 col = vec3(0.04, 0.03, 0.08);
	vec2 cell = floor(p * 3.0);
	float h = hash(cell);
	float d = length(fract(p * 3.0) - 0.5 - (vec2(hash(cell + 2.1), hash(cell + 5.3)) - 0.5) * 0.6);
	col += vec3(0.9, 0.85, 1.0) * step(0.9, h) * (1.0 - smoothstep(0.0, 0.04, d));
	return col;
}

vec3 lane(vec2 p){
	float board = floor(p.x * 9.0);
	vec3 maple = vec3(0.86, 0.62, 0.36) * (0.9 + 0.1 * hash(vec2(board, 3.0)));
	maple *= 0.95 + 0.05 * sin(p.y * 40.0 + hash(vec2(board, 1.0)) * 20.0);
	float seam = step(0.96, fract(p.x * 9.0));
	vec3 col = mix(maple, maple * 0.6, seam);
	// arrows pointing at the board
	vec2 a = vec2(mod(p.x + 0.5, 1.0) - 0.5, mod(p.y, 2.0) - 1.0);
	float arrow = step(abs(a.x) * 1.4 + a.y, 0.12) * step(-0.12, a.y) * step(abs(a.x), 0.16);
	col = mix(col, vec3(1.0, 0.3, 0.62), arrow);
	return col;
}

void fragment(){
	vec3 c;
	float rough = 0.9;
	if (finish == 0) c = carpet(wpos.xz);
	else if (finish == 1) { c = vault_wall(wpos); rough = 0.6; }
	else if (finish == 2) c = ceiling(wpos.xz);
	else { c = lane(wpos.xz); rough = 0.25; }
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = finish == 1 ? 0.25 : 0.0;
	EMISSION = finish == 0 ? c * 0.18 : (finish == 2 ? c * 0.6 : vec3(0.0));
}
