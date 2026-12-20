shader_type spatial;
render_mode unshaded, cull_disabled;
// Attract-mode loops for the vault's arcade cabinets (all original, all procedural).
// game 0: star shooter  1: dot maze  2: brick breaker  3: neon racer  4: high-score board backdrop
uniform int game = 0;
uniform float seed = 0.0;
uniform float clock = 0.0;

float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float rect(vec2 p, vec2 c, vec2 s){ vec2 d = abs(p - c) - s; return step(max(d.x, d.y), 0.0); }

void fragment(){
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec2 px = floor(uv * vec2(96.0, 60.0)) / vec2(96.0, 60.0);
	float t = clock + seed;
	vec3 col = vec3(0.01, 0.0, 0.04);
	if (game == 0){
		vec2 sp = px + vec2(0.0, t * 0.15);
		col += vec3(0.8) * step(0.985, h(floor(sp * vec2(96.0, 60.0))));
		float sx = 0.5 + 0.3 * sin(t * 1.3);
		col = mix(col, vec3(0.3, 1.0, 0.9), rect(px, vec2(sx, 0.12), vec2(0.055, 0.032)));
		col = mix(col,vec3(.9,.99,1.),rect(px,vec2(sx,.157),vec2(.018,.052)));
		col = mix(col,vec3(1.,.32,.07),rect(px,vec2(sx,.059),vec2(.015,.024+.015*sin(t*19.))));
		col = mix(col, vec3(1.0, 1.0, 0.5), rect(px, vec2(sx, fract(t * 0.9) * 0.9 + 0.15), vec2(0.006, 0.02)));
		for (int i = 0; i < 6; i++){
			vec2 c = vec2(0.15 + float(i) * 0.14 + 0.05 * sin(t), 0.78 + 0.04 * sin(t * 2.0 + float(i)));
			col = mix(col, vec3(1.0, 0.3, 0.7), rect(px, c, vec2(0.04, 0.044)));
			vec2 d=abs(px-c);
			if(d.x<.023 && d.y<.017) col=vec3(.04,.025,.11);
			if(d.x<.015 && d.y>.038 && d.y<.066) col=vec3(1.,.69,.18);
		}
	} else if (game == 1){
		vec2 g = fract(px * vec2(12.0, 8.0));
		vec2 cell = floor(px * vec2(12.0, 8.0));
		float wall = step(.6,h(cell)) * step(.6, abs(cell.y-3.));
		col = mix(col, vec3(0.15, 0.25, 1.0), wall * (.45+.4*step(.36,max(abs(g.x),abs(g.y)))));
		col = mix(col, vec3(1.0, 0.85, 0.6), (1.0 - wall) * step(length(g - 0.5), 0.09));
		vec2 hero = vec2(fract(t * 0.12), 0.44);
		col = mix(col, vec3(1.0, 0.9, 0.1), step(length((px - hero) * vec2(1.6, 1.0)), 0.05));
		vec2 ghost = vec2(fract(t * 0.12 - 0.15), 0.44);
		col = mix(col, vec3(1.0, 0.3, 0.6), step(length((px - ghost) * vec2(1.6, 1.0)), 0.045));
	} else if (game == 2){
		for (int r = 0; r < 5; r++){
			float y = 0.88 - float(r) * 0.06;
			float row = step(abs(px.y - y), 0.022);
			float gap = step(0.08, fract(px.x * 10.0));
			vec3 bc = vec3(0.5 + 0.5 * sin(float(r) * 1.3), 0.5 + 0.5 * sin(float(r) * 1.3 + 2.0), 0.5 + 0.5 * sin(float(r) * 1.3 + 4.0));
			col = mix(col, bc, row * gap * step(0.25, h(vec2(floor(px.x * 10.0), float(r)))));
		}
		vec2 ball = vec2(abs(fract(t * 0.31) * 2.0 - 1.0), abs(fract(t * 0.47) * 2.0 - 1.0) * 0.6 + 0.12);
		col = mix(col, vec3(1.0), rect(px, ball, vec2(0.012, 0.018)));
		col = mix(col, vec3(0.3, 1.0, 0.9), rect(px, vec2(ball.x, 0.06), vec2(0.08, 0.012)));
	} else if (game == 3){
		float horizon = 0.55;
		if (px.y > horizon){
			col = mix(vec3(0.9, 0.3, 0.6), vec3(0.15, 0.05, 0.35), (px.y - horizon) / (1.0 - horizon));
			col = mix(col, vec3(1.0, 0.8, 0.3), step(length((px - vec2(0.5, 0.62)) * vec2(1.6, 1.0)), 0.1) * step(0.0, sin(px.y * 120.0)));
		} else {
			float z = 1.0 / max(horizon - px.y, 0.01);
			float road = step(abs(px.x - 0.5), (horizon - px.y) * 0.9);
			col = mix(vec3(0.05, 0.0, 0.12), vec3(0.12, 0.02, 0.2), road);
			col = mix(col, vec3(1.0, 0.2, 0.7), step(0.95, fract(z * 0.25 + t * 2.0)) * (1.0 - road));
			col = mix(col, vec3(0.3, 1.0, 1.0), road * step(abs(px.x - 0.5), 0.005) * step(0.5, fract(z * 0.5 + t * 3.0)));
			float car = abs(px.x-.5-.13*sin(t));
			if(car<.118 && px.y>.068 && px.y<.14) col=vec3(.84,.026,.175);
			if(car<.076 && px.y>.14 && px.y<.195) col=vec3(.098,.47,.85);
			if(car>.069 && car<.106 && px.y>.103 && px.y<.129) col=vec3(1.,.69,.166);
			if(car>.073 && car<.108 && px.y>.031 && px.y<.068) col=vec3(.012,.006,.023);
		}
	} else {
		col = vec3(0.02, 0.01, 0.06);
		col = mix(col, vec3(0.6, 0.2, 1.0), (1.0 - rect(px, vec2(0.5), vec2(0.47, 0.44))) * 0.8);
		col += vec3(0.15, 0.05, 0.3) * step(0.98, h(floor(px * vec2(96.0, 60.0)) + floor(t * 2.0)));
	}
	float scan = 0.82 + 0.18 * step(0.5, fract(UV.y * 120.0));
	vec2 v = UV - 0.5;
	col *= scan * (1.0 - dot(v, v) * 1.2);
	ALBEDO = col;
	EMISSION = col * 1.4;
}
