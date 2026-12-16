shader_type spatial;
render_mode cull_disabled;

// MultiMesh variant of fish_swim.gdshader: one draw per species for the big schooling tank.
// Living 3D Fish Swimming & Tail-Fin Undulation Shader!
//  - Head & eyes (VERTEX.z < -0.05) remain rigid & undistorted
//  - Posterior body & sculpted dorsal/caudal/veil fins undulate in a smooth travelling S-wave
//  - Turn-banking curvature bends the spine & tail smoothly into turns!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float glow_boost = 0.0;
uniform vec4 glow_tint : source_color = vec4(0.2, 0.9, 1.0, 1.0);

void vertex() {
	// Per-fish swim state comes from the MultiMesh custom data: (phase, amplitude, turn bend, unused)
	float swim_phase = INSTANCE_CUSTOM.r;
	float swim_amp = INSTANCE_CUSTOM.g;
	float turn_bend = INSTANCE_CUSTOM.b;
	// Fish faces -Z forward; snout is around z = -0.22, caudal tail tip is around z = +0.26
	float tail_u = smoothstep(-0.05, 0.26, VERTEX.z);
	float flex = tail_u * tail_u;
	float wave = sin(swim_phase - VERTEX.z * 12.5) * swim_amp * flex;
	// Delicate extra flutter on high/low veil fin tips
	float fin_flutter = sin(swim_phase * 1.5 - VERTEX.z * 16.0 + abs(VERTEX.y) * 9.0) * (swim_amp * 0.35) * smoothstep(0.08, 0.22, abs(VERTEX.y)) * tail_u;
	VERTEX.x += wave + fin_flutter + turn_bend * flex * 0.14;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float fresnel = pow(1.0 - clamp(dot(FRONT_FACING ? NORMAL : -NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = tex.rgb;
	ROUGHNESS = 0.22;
	METALLIC = 0.12;
	SPECULAR = 0.78;
	EMISSION = tex.rgb * (0.10 + fresnel * 0.22) + glow_tint.rgb * (glow_boost * (0.35 + fresnel * 0.45));
}
