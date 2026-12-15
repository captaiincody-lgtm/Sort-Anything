shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Watertight 3D Multi-Layer Alchemist Potion Liquid with Visible Rippling Meniscus Top Surface!
//  - Front faces render smooth organic multi-layer potion fluid through the side glass (zero hard segments, zero top clipping!)
//  - Back faces (!FRONT_FACING) analytically ray-intersect the tilted sloshing top plane inside the bottle
//    to render a true flat/rippling 3D liquid surface cap with concentric fluid ripples, swirling sheen,
//    surface-tension meniscus micro-foam ring against the glass wall, and glossy wet Fresnel specular highlights!

uniform float fill_fraction : hint_range(0.0, 1.0) = 0.0;
uniform int layer_count = 0;
uniform int max_layers = 4;
uniform float y_min = 0.015;
uniform float y_max = 0.226;
uniform float glow_strength = 0.72;
uniform vec2 slosh_tilt = vec2(0.0, 0.0);
uniform float wave_time = 0.0;

uniform vec4 col0 : source_color = vec4(0.95, 0.14, 0.28, 1.0);
uniform vec4 col1 : source_color = vec4(0.14, 0.88, 0.42, 1.0);
uniform vec4 col2 : source_color = vec4(0.18, 0.54, 1.00, 1.0);
uniform vec4 col3 : source_color = vec4(0.68, 0.24, 0.98, 1.0);
uniform vec4 col4 : source_color = vec4(1.00, 0.74, 0.14, 1.0);
uniform vec4 col5 : source_color = vec4(1.00, 0.22, 0.68, 1.0);

varying vec3 local_pos;
varying vec3 local_cam;

vec3 get_layer_col(int idx) {
	if (idx <= 0) return col0.rgb;
	if (idx == 1) return col1.rgb;
	if (idx == 2) return col2.rgb;
	if (idx == 3) return col3.rgb;
	if (idx == 4) return col4.rgb;
	return col5.rgb;
}

void vertex() {
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
}

void fragment() {
	if (layer_count <= 0 || fill_fraction <= 0.001) {
		discard;
	}
	float t_anim = TIME * 1.15 + wave_time * 0.45;
	float span = max(0.01, y_max - y_min);

	// Dampen slosh tilt near 0% and 100% fill so the tilted plane stays strictly inside the shoulder below the neck!
	float headroom_damp = clamp(min(fill_fraction * 4.5, (1.03 - fill_fraction) * 2.8), 0.18, 1.0);
	vec2 tilt = clamp(slosh_tilt, vec2(-0.55), vec2(0.55)) * (0.34 * headroom_damp);

	float base_fill = clamp(fill_fraction, 0.025, 0.985);
	float y_center = y_min + base_fill * span;

	// Subtle live wave ripple shared along the contact rim so front wall and top meniscus cap stitch watertight!
	float slosh_mag = length(slosh_tilt);
	float rim_wave = sin(t_anim * 4.4 + local_pos.x * 38.0 + local_pos.z * 34.0) * span * 0.010 * (0.35 + slosh_mag * 2.0) * headroom_damp;
	float plane_at_pos = y_center + tilt.x * local_pos.x + tilt.y * local_pos.z + rim_wave;

	if (local_pos.y > plane_at_pos) {
		discard;
	}

	if (FRONT_FACING) {
		float norm_y = clamp((local_pos.y - y_min) / span, 0.0, 1.0);
		float surf_norm_y = clamp((plane_at_pos - y_min) / span, 0.01, 1.0);

		// Map height smoothly across stacked layers with organic wavy liquid diffusion (ZERO hard segments!)
		float layer_f = clamp(norm_y * float(max_layers), 0.0, float(max(layer_count, 1)) - 0.001);
		float wave_mix = sin(t_anim * 2.1 + local_pos.x * 24.0 - local_pos.z * 20.0) * 0.042;
		float f = clamp(layer_f + wave_mix, 0.0, float(max(layer_count, 1)) - 0.001);
		int idx_a = clamp(int(floor(f)), 0, max(layer_count - 1, 0));
		int idx_b = min(idx_a + 1, max(layer_count - 1, 0));
		float blend_t = smoothstep(0.75, 1.0, fract(f));
		vec3 base_col = mix(get_layer_col(idx_a), get_layer_col(idx_b), blend_t);

		// Bright wet capillary meniscus rim where liquid kisses the inside of the glass
		float dist_surf = max(0.0, surf_norm_y - norm_y);
		float meniscus = smoothstep(0.052, 0.0, dist_surf);

		// Subtle rising internal micro-shimmer bubbles
		float sparkle = pow(max(0.0, sin(local_pos.x * 66.0 + t_anim * 1.5) * sin(local_pos.y * 56.0 - t_anim * 3.6) * sin(local_pos.z * 66.0)), 6.0);
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);

		vec3 final_col = base_col + vec3(0.30) * meniscus + vec3(0.34) * sparkle;
		ALBEDO = clamp(final_col, vec3(0.0), vec3(1.0));
		ROUGHNESS = 0.08;
		METALLIC = 0.02;
		EMISSION = base_col * (glow_strength + meniscus * 0.58 + fresnel * 0.34) + vec3(0.42) * sparkle;
	} else {
		// !FRONT_FACING: Camera ray entered through the open top above the liquid and hit the inner back wall!
		// Analytically intersect the ray [local_cam -> local_pos] with the sloshing top liquid plane:
		float f_cam = local_cam.y - (y_center + tilt.x * local_cam.x + tilt.y * local_cam.z);
		float f_pos = local_pos.y - (y_center + tilt.x * local_pos.x + tilt.y * local_pos.z + rim_wave);
		if (f_cam <= 0.0005) {
			// Looking upward from underneath the liquid level: front face already covers the exterior!
			discard;
		}
		float hit_t = clamp(f_cam / max(0.0005, f_cam - f_pos), 0.0, 1.0);
		vec3 hit_p = mix(local_cam, local_pos, hit_t);

		// Top dose color
		vec3 top_col = get_layer_col(max(layer_count - 1, 0));

		// Realistic fluid surface effects on the 3D top cap:
		// 1) Concentric fluid ripples + gentle cross-wave interference
		float r = length(hit_p.xz);
		float ang = atan(hit_p.z, hit_p.x);
		float ring_wave = sin(r * 135.0 - t_anim * 4.8) * 0.5 + 0.5;
		float cross_wave = sin(hit_p.x * 85.0 + t_anim * 3.4) * cos(hit_p.z * 82.0 - t_anim * 3.1);
		// 2) Swirling alchemical surface eddy sheen
		float swirl = sin(ang * 3.0 + r * 72.0 - t_anim * 2.6) * 0.5 + 0.5;
		// 3) Capillary surface-tension meniscus ring & delicate micro-bubble rim hugging the glass wall (hit_t -> 1.0)
		float wall_rim = smoothstep(0.76, 1.0, hit_t);
		float foam_dots = smoothstep(0.45, 0.95, sin(ang * 14.0 + t_anim * 1.8) * 0.5 + 0.5) * smoothstep(0.86, 1.0, hit_t);

		// Perturb surface normal in local space for realistic dancing light reflections on the fluid surface!
		float dr_dx = (hit_p.x / max(0.003, r)) * cos(r * 135.0 - t_anim * 4.8) * 0.14 + cos(hit_p.x * 85.0 + t_anim * 3.4) * 0.08;
		float dr_dz = (hit_p.z / max(0.003, r)) * cos(r * 135.0 - t_anim * 4.8) * 0.14 - sin(hit_p.z * 82.0 - t_anim * 3.1) * 0.08;
		vec3 n_local = normalize(vec3(-tilt.x - dr_dx, 1.0, -tilt.y - dr_dz));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n_local, 0.0)).xyz);

		float surf_fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
		float ripple_hi = pow(ring_wave, 3.0) * 0.22 + max(0.0, cross_wave) * 0.14 + swirl * 0.10;

		vec3 surf_col = mix(top_col * 1.08, vec3(1.0), ripple_hi + wall_rim * 0.34 + foam_dots * 0.26);
		ALBEDO = clamp(surf_col, vec3(0.0), vec3(1.0));
		ROUGHNESS = 0.035;
		METALLIC = 0.06;
		SPECULAR = 0.85;
		EMISSION = top_col * (glow_strength * 0.92 + ripple_hi * 0.75 + surf_fresnel * 0.45) + vec3(0.38) * (wall_rim + foam_dots * 0.65);
	}
}
