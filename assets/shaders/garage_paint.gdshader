shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Dad's garage and the story props: vertex-painted Blender pieces (art_pipeline/garage.py).
// Real-world, not toy-bright: lower saturation, world-space grime that collects low and in creases.
// MultiMesh items pass a highlight in INSTANCE_CUSTOM.r (0..1) for the work-light sweep.
uniform float grime = 0.35;
uniform float gloss = 0.25;
uniform float metal_bias = 1.0;
uniform vec3 highlight_tint = vec3(1.0, 0.82, 0.42);
varying vec3 wpos;
varying float highlight;

float hash(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex(){
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	highlight = INSTANCE_CUSTOM.r;
}

void fragment(){
	vec3 c = COLOR.rgb;
	float n = noise(wpos * 6.0) * 0.6 + noise(wpos * 23.0) * 0.4;
	float low = 1.0 - smoothstep(0.0, 1.1, wpos.y);
	float dirt = clamp((n - 0.35) * 1.6 + low * 0.35, 0.0, 1.0) * grime;
	vec3 soot = vec3(0.16, 0.13, 0.10);
	// steel/chrome reads as metal: bright, unsaturated
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float steel = smoothstep(0.25, 0.55, c.g) * (1.0 - smoothstep(0.05, 0.16, sat)) * metal_bias;
	ALBEDO = mix(c, c * soot * 2.2, dirt * 0.75);
	METALLIC = steel * 0.65;
	ROUGHNESS = clamp(mix(0.78, 0.38, gloss) - steel * 0.25 + dirt * 0.2, 0.08, 1.0);
	float tw = highlight * (0.55 + 0.45 * sin(TIME * 6.0));
	vec3 nrm = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - max(dot(nrm, VIEW), 0.0), 2.5);
	EMISSION = highlight_tint * tw * (0.25 + rim * 0.9);
}
