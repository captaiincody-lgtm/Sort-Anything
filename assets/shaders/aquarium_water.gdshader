shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

// Crystal-clear, subtly-blue 3D Wavy Aquarium Water Shader!
//  - Multi-directional rolling 3D surface waves (Gerstner-inspired vertex displacement)
//  - Dual counter-scrolling normal ripples for crisp dancing specular water reflections
//  - Clear, subtly-blue optical transmission + Fresnel sky glint + wall-edge ripple foam
//  - Two-sided (cull_disabled): looks gorgeous both from the open gallery floor AND looking up from underwater!

uniform vec4 shallow_color : source_color = vec4(0.56, 0.88, 0.99, 0.22);
uniform vec4 deep_color : source_color = vec4(0.16, 0.58, 0.86, 0.36);
uniform vec4 foam_color : source_color = vec4(0.88, 0.98, 1.00, 0.68);
uniform float wave_height = 0.065;
uniform float wave_speed = 1.35;
uniform float wave_freq = 1.65;
uniform float is_surface_plane = 1.0; // 1.0 = wavy top water surface, 0.0 = vertical crystal-blue water glass wall
uniform vec2 tank_half_extents = vec2(7.0, 2.8);

varying vec3 v_local;
varying float v_wave_h;

float eval_waves(vec2 p, float t) {
	float w1 = sin(p.x * 1.45 * wave_freq + p.y * 0.75 * wave_freq + t * 1.85) * 0.44;
	float w2 = cos(p.x * 0.85 * wave_freq - p.y * 1.72 * wave_freq + t * 2.25) * 0.32;
	float w3 = sin((p.x + p.y) * 2.85 * wave_freq - t * 2.95) * 0.16;
	float w4 = cos((p.x * 3.6 - p.y * 2.9) * wave_freq + t * 3.60) * 0.08;
	return w1 + w2 + w3 + w4;
}

void vertex() {
	v_local = VERTEX;
	float t = TIME * wave_speed;
	if (is_surface_plane > 0.5) {
		float h = eval_waves(VERTEX.xz, t);
		VERTEX.y += h * wave_height;
		v_wave_h = h;

		// Analytical wave gradient for smooth 3D vertex normals
		float eps = 0.06;
		float hx = eval_waves(VERTEX.xz + vec2(eps, 0.0), t);
		float hz = eval_waves(VERTEX.xz + vec2(0.0, eps), t);
		vec3 n = normalize(vec3(-(hx - h) * wave_height / eps, 1.0, -(hz - h) * wave_height / eps));
		NORMAL = n;
	} else {
		v_wave_h = sin(VERTEX.x * 2.2 + VERTEX.y * 1.4 + t * 1.6) * 0.5;
	}
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 p = (is_surface_plane > 0.5) ? v_local.xz : v_local.xy;

	// Fine capillary micro-ripples layered onto the normal for sparkling water highlights!
	float r1 = sin(p.x * 7.5 + p.y * 5.2 + t * 3.1) * cos(p.x * 4.8 - p.y * 8.1 - t * 2.6);
	float r2 = cos(p.x * 13.2 - p.y * 11.4 + t * 4.2) * 0.5;
	vec3 micro_n = normalize(vec3(r1 * 0.16 + r2 * 0.09, 1.0, (r2 - r1) * 0.14));
	if (is_surface_plane > 0.5) {
		vec3 base_n = FRONT_FACING ? NORMAL : -NORMAL;
		NORMAL = normalize(mix(base_n, (VIEW_MATRIX * MODEL_MATRIX * vec4(micro_n, 0.0)).xyz, 0.42));
	} else {
		NORMAL = normalize(NORMAL + vec3(r1 * 0.04, r2 * 0.04, 0.0));
	}

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.8);

	// Sparkling Voronoi-like caustic shimmer web
	vec2 c1 = p * 1.8 + vec2(t * 0.28, -t * 0.22);
	vec2 c2 = p * 2.5 + vec2(-t * 0.21, t * 0.31);
	float caust = pow(abs(sin(c1.x) * cos(c1.y) + sin(c2.x + c2.y) * 0.6), 2.4);
	float caust_hi = smoothstep(0.62, 1.35, caust);

	// Subtle white ripple-crest & glass-wall edge meniscus foam on the water surface
	float edge_foam = 0.0;
	if (is_surface_plane > 0.5) {
		vec2 edge_d = tank_half_extents - abs(v_local.xz);
		float min_edge = min(edge_d.x, edge_d.y);
		float wall_band = 1.0 - smoothstep(0.0, 0.24, max(0.0, min_edge));
		float crest = smoothstep(0.45, 0.92, v_wave_h);
		edge_foam = clamp(wall_band * (0.55 + 0.45 * sin(p.x * 9.0 + p.y * 9.0 + t * 3.5)) + crest * 0.28, 0.0, 1.0);
	}

	vec3 base_rgb = mix(shallow_color.rgb, deep_color.rgb, fresnel * 0.68);
	base_rgb += vec3(0.22, 0.40, 0.48) * caust_hi * 0.45;
	base_rgb = mix(base_rgb, foam_color.rgb, edge_foam * 0.62);

	float alpha = mix(shallow_color.a, deep_color.a, fresnel * 0.75);
	alpha = clamp(alpha + edge_foam * 0.26 + caust_hi * 0.06, 0.12, 0.68);
	if (!FRONT_FACING && is_surface_plane > 0.5) {
		// Looking UP from underwater at Snell's window & undulating surface sky shimmer!
		base_rgb = mix(vec3(0.42, 0.86, 1.0), vec3(0.88, 0.98, 1.0), fresnel * 0.7 + caust_hi * 0.4);
		alpha = clamp(alpha + 0.12, 0.24, 0.72);
	}

	// Preserve contrast at the front pane, especially on the deep reef.
	if (is_surface_plane < 0.5) {
		base_rgb = mix(vec3(.012,.079,.19), vec3(.072,.32,.421),caust_hi);
		alpha = shallow_color.a + caust_hi*.034 + fresnel*deep_color.a;
	}
	ALBEDO = clamp(base_rgb, vec3(0.0), vec3(1.0));
	ALPHA = alpha;
	ROUGHNESS = mix(0.03, 0.18, edge_foam);
	METALLIC = 0.06;
	SPECULAR = 0.92;
	EMISSION = vec3(0.10, 0.32, 0.46) * (caust_hi * 0.55 + fresnel * 0.35) + foam_color.rgb * (edge_foam * 0.22);
}
