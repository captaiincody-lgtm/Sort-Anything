shader_type spatial;
// Unpainted garage drywall: taped seams every 1.22 m, a painted block band at the bottom,
// water streaks and handprints of grime. World-space so walls line up.
uniform vec3 board = vec3(0.45, 0.377, 0.294);
uniform vec3 band = vec3(0.077, 0.163, 0.155);
varying vec3 wpos;
varying vec3 wnrm;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment(){
	float u = abs(wnrm.x) > 0.5 ? wpos.z : wpos.x;
	bool ceiling = abs(wnrm.y) > 0.5;
	vec2 p = vec2(u, ceiling ? wpos.z : wpos.y);
	float grit = noise(p * 163.0);
	float stain = noise(p * vec2(11., 1.8)) * 0.5 + noise(p * 2.5) * 0.5;
	vec3 c = board * (0.68 + 0.32 * stain + 0.1 * grit);
	vec2 grid = abs(fract(p / vec2(1.22, 2.44) + 0.5) - 0.5);
	float seam = min(grid.x, grid.y);
	c *= 1.0 - 0.29 * (1.0 - smoothstep(.001, .004, seam));
	c += .048 * (1.0 - smoothstep(.006, .035, seam));
	if (!ceiling) {
		float y = p.y + (grit - 0.5) * .007;
		if (y < .92) {
			vec2 block = p / vec2(.41, .205);
			block.x += .5 * mod(floor(block.y), 2.0);
			vec2 edge = abs(fract(block) - .5);
			float mortar = smoothstep(.476, .494, max(edge.x, edge.y));
			c = band * (.78 + .25 * hash(floor(block)) + .21 * grit - mortar * .38);
		} else if (y < 1.02 || (y > 1.047 && y < 1.068)) {
			c = mix(vec3(.43,.16,.055), c, smoothstep(.7,.84,stain) * grit);
		}
		c *= .65 + .35 * smoothstep(0., 1.5, y);
		c *= 1.0 - .28 * smoothstep(.42, .82, stain) * noise(p * vec2(43., 1.));
	} else {
		c *= .47 + .12 * noise(p * vec2(1.9, 25.0));
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
