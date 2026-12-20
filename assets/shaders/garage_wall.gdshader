shader_type spatial;
// Unpainted garage drywall: taped seams every 1.22 m, a painted block band at the bottom,
// water streaks and handprints of grime. World-space so walls line up.
uniform vec3 board = vec3(0.6, 0.58, 0.53);
uniform vec3 band = vec3(0.42, 0.41, 0.39);
varying vec3 wpos;
varying vec3 wnrm;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment(){
	float u = abs(wnrm.x) > 0.5 ? wpos.z : wpos.x;
	if (abs(wnrm.y) > 0.5) u = wpos.x + wpos.z * 0.37;
	vec2 p = vec2(u, wpos.y);
	vec3 c = board * (0.92 + 0.08 * noise(p * 3.0));
	float seam = 1.0 - smoothstep(0.02, 0.06, abs(fract(u / 1.22) - 0.5) * 1.22 - 0.55);
	c = mix(c, board * 1.08, smoothstep(0.55, 0.61, abs(fract(u / 1.22) - 0.5) * 2.0) * 0.6);
	float streak = smoothstep(0.62, 0.9, noise(vec2(u * 6.0, 0.0))) * smoothstep(2.6, 0.9, wpos.y) * noise(p * vec2(4.0, 0.6));
	c *= 1.0 - streak * 0.35;
	float grime = smoothstep(1.4, 0.0, wpos.y) * (0.4 + 0.6 * noise(p * 1.7));
	c *= 1.0 - grime * 0.35;
	if (wpos.y < 0.9 && abs(wnrm.y) < 0.5) c = band * (0.9 + 0.1 * noise(p * 9.0)) * (1.0 - grime * 0.3);
	c *= 1.0 - (1.0 - smoothstep(0.86, 0.9, wpos.y)) * smoothstep(0.84, 0.86, wpos.y) * 0.4;
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
