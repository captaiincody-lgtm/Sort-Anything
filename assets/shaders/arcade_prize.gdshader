shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Arcade Prize Vault: vertex-painted Blender prizes and props. Bright toy plastic with a neon rim.
// MultiMesh prizes pass a highlight in INSTANCE_CUSTOM.r (0..1) for the vacuum / spectacles twinkle.
uniform float glow = 0.12;
uniform vec3 rim_tint = vec3(0.75, 0.55, 1.0);
uniform float gloss = 0.35;
varying float highlight;
void vertex(){
	highlight = INSTANCE_CUSTOM.r;
}
void fragment(){
	vec3 c = COLOR.rgb;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - max(dot(n, VIEW), 0.0), 3.0);
	float gilt = smoothstep(.20, .55, c.r - c.b) * smoothstep(.25, .6, c.g) * step(c.g, c.r);
	ALBEDO = c * .86;
	METALLIC = gilt * .5;
	ROUGHNESS = mix(.55, .25, gloss) - gilt * .2;
	float tw = highlight * (0.6 + 0.4 * sin(TIME * 9.0));
	EMISSION = c * (glow + tw * .9) + rim_tint * rim * (.14 + tw * .6);
}
