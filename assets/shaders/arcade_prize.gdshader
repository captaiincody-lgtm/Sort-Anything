shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Arcade Prize Vault: vertex-painted Blender prizes and props. Bright toy plastic with a neon rim.
// MultiMesh prizes pass a highlight in INSTANCE_CUSTOM.r (0..1) for the vacuum / spectacles twinkle.
uniform bool prize = false;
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
	if (prize) {
		vec3 world_n = mat3(INV_VIEW_MATRIX) * n;
		float up = .5 + .5 * world_n.y;
		c *= mix(vec3(.37,.29,.52), vec3(1.16,1.06,.99), up);
		c += rim * mix(vec3(.068,.006,.023),vec3(.005,.051,.094),.5+.5*world_n.x);
		rim *= .54;
	}
	float gilt = smoothstep(.20, .55, c.r - c.b) * smoothstep(.25, .6, c.g) * step(c.g, c.r);
	ALBEDO = c * .86;
	METALLIC = gilt * .5;
	ROUGHNESS = mix(.55, .25, gloss) - gilt * .2;
	float tw = highlight * (0.6 + 0.4 * sin(TIME * 9.0));
	EMISSION = c * (glow + tw * .9) + rim_tint * rim * (.14 + tw * .6);
}
