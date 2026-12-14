shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Continuous, seamless, sloshing multi-layer alchemist potion liquid!
// Renders all 1..6 potion layers inside ONE sculpted interior liquid volume with:
//  - Smooth organic diffusion bands (ZERO visible hard cylinder segments!)
//  - Dynamic 2D slosh_tilt + wave ripple clamped strictly inside the vial (never spills!)
//  - Bright glowing meniscus surface rim & subtle rising sparkle shimmer

uniform float fill_fraction : hint_range(0.0, 1.0) = 0.0;
uniform int layer_count = 0;
uniform int max_layers = 4;
uniform float y_min = 0.015;
uniform float y_max = 0.24;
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
}

void fragment() {
	if (layer_count <= 0 || fill_fraction <= 0.001) {
		discard;
	}
	float span = max(0.01, y_max - y_min);
	float norm_y = (local_pos.y - y_min) / span;

	// Dynamic sloshing surface plane clamped strictly inside [0.02, 0.985] so liquid NEVER spills out!
	float tilt_off = (slosh_tilt.x * local_pos.x + slosh_tilt.y * local_pos.z) * 2.2;
	float ripple = sin(wave_time * 5.8 + local_pos.x * 26.0 + local_pos.z * 22.0) * 0.014 * (0.35 + length(slosh_tilt) * 2.4);
	// Dampen slosh smoothly when nearly full so it stays sealed cleanly below the cork
	float headroom_damp = clamp((1.0 - fill_fraction) * 4.5, 0.08, 1.0);
	float surface_y = clamp(fill_fraction + (tilt_off + ripple) * headroom_damp, 0.02, 0.985);

	if (norm_y > surface_y) {
		discard;
	}

	// Map height smoothly across stacked layers with soft organic liquid diffusion (no hard segmented lines!)
	float layer_f = clamp(norm_y * float(max_layers), 0.0, float(max(layer_count, 1)) - 0.001);
	// Add subtle organic wavy interface between neighboring colors
	float wave_mix = sin(wave_time * 2.2 + local_pos.x * 22.0 - local_pos.z * 19.0) * 0.045;
	float f = clamp(layer_f + wave_mix, 0.0, float(max(layer_count, 1)) - 0.001);
	int idx_a = clamp(int(floor(f)), 0, max(layer_count - 1, 0));
	int idx_b = min(idx_a + 1, max(layer_count - 1, 0));
	float frac = fract(f);
	// Smooth blend over the top 22% of each dose band so colors kiss organically like real dense liquids
	float blend_t = smoothstep(0.76, 1.0, frac);
	vec3 base_col = mix(get_layer_col(idx_a), get_layer_col(idx_b), blend_t);

	// Bright glowing meniscus rim near top liquid surface
	float dist_surf = surface_y - norm_y;
	float meniscus = smoothstep(0.055, 0.0, dist_surf);

	// Subtle rising internal micro-shimmer bubbles
	float sparkle = pow(max(0.0, sin(local_pos.x * 65.0 + wave_time * 1.6) * sin(local_pos.y * 55.0 - wave_time * 3.8) * sin(local_pos.z * 65.0)), 6.0);

	// Fresnel edge glow for rich translucent liquid depth
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);

	vec3 final_col = base_col + vec3(0.28) * meniscus + vec3(0.35) * sparkle;
	ALBEDO = clamp(final_col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.09;
	METALLIC = 0.02;
	EMISSION = base_col * (glow_strength + meniscus * 0.55 + fresnel * 0.35) + vec3(0.45) * sparkle;
}
