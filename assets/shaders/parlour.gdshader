shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Grandma's parlour: vertex-painted Blender pieces. Warm, soft and a little glowy, like the other rooms.
uniform float glow = 0.16;
void fragment(){
	vec3 c = COLOR.rgb;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - max(dot(n, VIEW), 0.0), 3.0);
	float gilt = smoothstep(.20, .55, c.r - c.b) * smoothstep(.25, .6, c.g) * step(c.g, c.r);
	ALBEDO = c * .82;
	METALLIC = gilt * .45;
	ROUGHNESS = .62 - gilt * .3;
	EMISSION = c * (glow + .16 * rim);
}
