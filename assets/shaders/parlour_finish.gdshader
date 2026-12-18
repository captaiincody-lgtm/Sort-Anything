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
		// cream & blush stripes, gold pinstripe, little rose sprigs between
		float s = fract(u / .42);
		vec3 a = vec3(.98, .91, .86), b = vec3(.96, .80, .80);
		col = mix(a, b, step(.5, s));
		col = mix(col, vec3(.85, .62, .32), band(s - .5, .012) + band(s, .012));
		vec2 cell = vec2(fract(u / .42 - .25), fract(world.y / .5 + (step(.5, fract(u / .84)) * .5)));
		float d = length((cell - vec2(.5)) * vec2(.42, .5));
		col = mix(col, vec3(.86, .36, .47), 1.0 - smoothstep(.03, .04, d));
		col = mix(col, vec3(.40, .58, .42), (1.0 - smoothstep(.012, .02, length(cell - vec2(.5, .38)))) * .9);
	} else if (finish == 1) {
		vec2 p = vec2(fract(u / .7), world.y / 1.0);
		col = vec3(.56, .34, .22);
		float inset = step(.1, p.x) * step(p.x, .9) * step(.14, p.y) * step(p.y, .82);
		col = mix(col, vec3(.64, .41, .27), inset);
		col *= .9 + .1 * sin(world.y * 90.0 + u * 7.0);
		rough = .55;
	} else if (finish == 2) {
		float plank = floor(world.x / .19);
		float off = hash(vec2(plank, 1.0)) * 3.0;
		float seg = floor((world.z + off) / 1.6);
		float tone = hash(vec2(plank, seg));
		col = mix(vec3(.55, .33, .2), vec3(.72, .47, .29), tone);
		col *= .92 + .08 * sin(world.z * 40.0 + plank * 3.0 + sin(world.z * 7.0) * 2.0);
		col *= 1.0 - .55 * (band(fract(world.x / .19) - .0, .02) + band(fract((world.z + off) / 1.6), .006));
		rough = .5;
	} else if (finish == 3) {
		col = vec3(.97, .93, .86) * (.95 + .05 * band(fract(world.x / .9) - .5, .01));
	} else if (finish == 4) {
		vec2 p = local_uv * vec2(10.0, 6.0);
		float edge = min(min(local_uv.x, 1.0 - local_uv.x) * 10.0, min(local_uv.y, 1.0 - local_uv.y) * 6.0);
		float chk = mod(floor(p.x) + floor(p.y), 2.0);
		col = mix(vec3(.95, .9, .82), vec3(.12, .09, .12), chk);
		col = mix(vec3(.72, .2, .3), col, step(.45, edge));
		col = mix(col, vec3(.96, .78, .4), band(edge - .45, .04));
		rough = .95;
	} else if (finish == 5) {
		float r = length(local_uv - vec2(.5)) * 2.0;
		float ring = floor(r * 14.0);
		vec3 cols[4] = {vec3(.85, .55, .62), vec3(.62, .52, .76), vec3(.95, .86, .72), vec3(.55, .72, .62)};
		col = cols[int(mod(ring, 4.0))];
		col *= .85 + .15 * sin(atan(local_uv.y - .5, local_uv.x - .5) * 40.0 + ring * 2.0);
		rough = .95;
		if (r > 1.0) { discard; }
	} else if (finish == 6) {
		vec2 p = (local_uv - .5) * 2.0;
		float r = length(p);
		col = vec3(.62, .17, .25);
		col = mix(col, vec3(.95, .82, .6), band(r - .62, .03) + band(max(abs(p.x), abs(p.y)) - .9, .03));
		float petals = .32 + .08 * cos(atan(p.y, p.x) * 6.0);
		col = mix(col, vec3(.96, .6, .68), 1.0 - smoothstep(petals - .02, petals, r));
		col = mix(col, vec3(.98, .85, .45), 1.0 - smoothstep(.08, .1, r));
		rough = .95;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
}
