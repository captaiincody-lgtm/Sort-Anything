shader_type spatial;

// Warm sunlit sandbed shader with dancing underwater caustic light webs!
uniform vec4 sand_base : source_color = vec4(0.86, 0.80, 0.62, 1.0);
uniform vec4 sand_dark : source_color = vec4(0.70, 0.63, 0.46, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.52, 0.94, 1.00, 1.0);
uniform float caustic_strength = 0.48;
uniform float wave_speed = 1.15;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 p = v_world.xz;

	// Natural sand ripple dunes
	float dune = sin(p.x * 4.2 + sin(p.y * 2.6) * 0.8) * 0.5 + 0.5;
	float grain = fract(sin(dot(floor(p * 42.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 sand = mix(sand_dark.rgb, sand_base.rgb, dune * 0.72 + grain * 0.28);

	// Dual interfering refraction caustic networks
	vec2 u1 = p * 1.45 + vec2(t * 0.32, t * 0.19);
	vec2 u2 = p * 1.95 - vec2(t * 0.24, -t * 0.29);
	float w1 = abs(sin(u1.x + sin(u1.y * 1.3)) + cos(u1.y + cos(u1.x * 1.2)));
	float w2 = abs(sin(u2.x * 1.2 - cos(u2.y)) + cos(u2.y * 1.1 + sin(u2.x)));
	float net = 1.0 - clamp(min(w1, w2) * 0.75, 0.0, 1.0);
	float caust = pow(net, 3.2);

	ALBEDO = clamp(sand + caustic_color.rgb * caust * caustic_strength, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.88;
	EMISSION = caustic_color.rgb * (caust * caustic_strength * 0.42);
}
