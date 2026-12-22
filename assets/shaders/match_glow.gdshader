shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// A glowing frame around a box: edges bright, faces faintly lit, gently pulsing.
// Used to show which tank / drawer takes what Alice is holding (MatchGlow.gd).

uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform vec3 half_size = vec3(0.5);
uniform float edge_width = 0.035;
uniform float strength = 1.0;
uniform float face_fill = 0.12;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 d = max(half_size - abs(lp), vec3(0.0));
	float mn = min(d.x, min(d.y, d.z));
	float mx = max(d.x, max(d.y, d.z));
	float mid = d.x + d.y + d.z - mn - mx;      // distance to the nearest box edge on this face
	float edge = 1.0 - smoothstep(0.0, edge_width, mid);
	float pulse = 0.75 + 0.25 * sin(TIME * 4.2);
	ALBEDO = tint.rgb * 2.4;
	ALPHA = clamp((edge * 0.95 + face_fill) * pulse * strength, 0.0, 1.0);
}
