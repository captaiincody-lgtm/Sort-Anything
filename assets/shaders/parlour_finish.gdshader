shader_type spatial;
// Grandma White's parlour surfaces: 0 wallpaper, 1 wainscot, 2 floorboards, 3 ceiling,
// 4 checkered rug, 5 braided round rug, 6 rose hearth rug.
uniform int finish = 0;
varying vec3 world;
varying vec3 nrm;
varying vec2 local_uv;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_uv = UV;
}
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float band(float x, float w){ float b = clamp(fwidth(x) * .7, .001, .2); return 1.0 - smoothstep(w - b, w + b, abs(x)); }
void fragment(){
	vec3 col = vec3(1.0);
	float rough = .8;
	float u = nrm.x > nrm.z ? world.z : world.x;
	if (finish == 0) {
		// Blush silk, scalloped pinstripes and a staggered repeat of tiny rosebuds.
		vec2 uv = vec2(u / .46, world.y / .53);
		vec2 p = fract(uv + vec2(.5, .5 * mod(floor(uv.x + .5), 2.0))) - .5;
		float stripe = abs(p.x);
		col = mix(vec3(.79,.46,.41), vec3(.67,.32,.35), smoothstep(.30,.31,stripe));
		col = mix(col, vec3(.98,.66,.35), band(stripe - .324, .009) + band(stripe - .462 - .02*cos(p.y*25.133),.008));
		vec2 q = vec2(abs(p.x),p.y);
		float frame = abs(p.y) + q.x*1.32;
		col = mix(col, vec3(.99,.71,.52), .65 * band(frame-.343,.012));
		float bud = length(vec2(q.x-.042, p.y-.046));
		col = mix(col, vec3(.46,.055,.127), 1.0-smoothstep(.063,.073,bud));
		col = mix(col, vec3(.95,.34,.34), band(length(p-vec2(0,.052))-.05,.012));
		vec2 leaf = vec2(q.x-.076,p.y+.058);
		col = mix(col, vec3(.076,.255,.183), 1.0-smoothstep(.07,.087,abs(leaf.x+leaf.y)*.68+abs(leaf.y-leaf.x*.53)*1.63));
		col = mix(col, vec3(1.,.74,.36), band(q.x+abs(p.y+.188),.036));
	} else if (finish == 1) {
		vec2 p = abs(vec2(fract(u / .7),world.y)-.5)*vec2(.7,1.);
		float edge = min(.35-p.x,.47-p.y);
		col = mix(vec3(.11,.033,.058),vec3(.24,.074,.084),smoothstep(.069,.086,edge));
		col *= .92 + .08*sin(u*82. + 2.*cos(12.*world.y));
		col = mix(col,vec3(.48,.194,.082),band(edge-.048,.014)+band(edge-.093,.006));
		col = mix(col,vec3(.69,.31,.102),band(p.y-.418,.008));
		col = mix(col,vec3(.42,.126,.092),band(p.x*1.5+p.y-.17,.016));
		col = mix(col,vec3(.63,.241,.085),band(p.x*1.5+p.y,.061));
		rough = .72;
	} else if (finish == 2) {
		float plank = floor(world.x / .19);
		float off = hash(vec2(plank, 1.0)) * 3.0;
		float seg = floor((world.z + off) / 1.6);
		float tone = hash(vec2(plank, seg));
		col = mix(vec3(.235,.089,.067), vec3(.448,.187,.104), tone);
		col *= .92 + .08 * sin(world.x * 145.0 + plank * 3.0 + sin(world.z * 7.0) * 2.0);
		col *= 1.0 - .55 * (band(fract(world.x / .19) - .0, .02) + band(fract((world.z + off) / 1.6), .006));
		rough = .5;
	} else if (finish == 3) {
		col = vec3(.59, .336, .285) * (.95 + .05 * band(fract(world.x / .9) - .5, .01));
	} else if (finish == 4) {
		vec2 p = local_uv * vec2(10.0, 6.0);
		float edge = min(min(local_uv.x, 1.0 - local_uv.x) * 10.0, min(local_uv.y, 1.0 - local_uv.y) * 6.0);
		float chk = mod(floor(p.x) + floor(p.y), 2.0);
		col = mix(vec3(.95, .9, .82), vec3(.055, .021, .057), chk);
		col = mix(vec3(.56, .059, .13), col, step(.45, edge));
		col = mix(col, vec3(.96, .78, .4), band(edge - .45, .04));
		rough = .95;
	} else if (finish == 5) {
		float r = length(local_uv - vec2(.5)) * 2.0;
		float ring = floor(r * 14.0);
		vec3 cols[4] = {vec3(.71,.145,.21), vec3(.274,.068,.168), vec3(.93,.542,.29), vec3(.071,.29,.238)};
		col = cols[int(mod(ring, 4.0))];
		col *= .85 + .15 * sin(atan(local_uv.y - .5, local_uv.x - .5) * 40.0 + ring * 2.0);
		rough = .95;
		if (r > 1.0) { discard; }
	} else if (finish == 6) {
		vec2 p = (local_uv - .5) * 2.0;
		float r = length(p);
		col = vec3(.443, .047, .094);
		col = mix(col, vec3(.95, .82, .6), band(r - .62, .03) + band(max(abs(p.x), abs(p.y)) - .9, .03));
		float petals = .32 + .08 * cos(atan(p.y, p.x) * 6.0);
		col = mix(col, vec3(.96, .6, .68), 1.0 - smoothstep(petals - .02, petals, r));
		col = mix(col, vec3(.98, .85, .45), 1.0 - smoothstep(.08, .1, r));
		rough = .95;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
