// Shared by the main shoals and the individual display fish.
// UV rows 260..426 measure distance from the root of each sculpted fin.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float glow_boost = 0.0;
uniform vec4 glow_tint : source_color = vec4(0.2, 0.9, 1.0, 1.0);
varying float polish;

vec3 swim(vec3 p, vec2 uv, float phase, float amp, float bend) {
	float edge = smoothstep(0.5078, 0.832, uv.y) * (1.0 - step(0.85, uv.y));
	float rear = smoothstep(-0.068, 0.284, p.z);
	float swing = phase - p.z * 12.8;
	float tip = edge * (0.55 + 0.45 * rear);
	float flipper = smoothstep(0.021, 0.067, abs(p.x)) * (1.0 - smoothstep(0.0, 0.106, p.z));
	// Bend the midline progressively, keeping the snout and eyes locked together.
	float stroke = amp * sin(swing) + bend * 0.091;
	float sweep = rear * stroke;
	p.x += sweep + tip * amp * 0.31 * sin(phase * 1.5 - 18.0*p.z + 12.0*abs(p.y));
	p.z -= rear * stroke * stroke * 1.38;
	// Paired fans scull up and outward. The tips lag behind the base.
	float beat = phase * 1.5 - edge * 1.35;
	p.y += edge * (flipper * 0.017 * sin(beat) + 0.0045 * cos(swing));
	p.x += sign(p.x) * flipper * edge * 0.012 * cos(beat);
	return p;
}

void fragment() {
	vec3 paint = texture(albedo_tex, UV).rgb;
	// A small warm/cool difference between schoolmates keeps species colours legible.
	paint *= vec3(1.0+polish, 1.0+polish*0.43, 1.0-polish);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	float gleam = smoothstep(0.22, 0.88, max(max(paint.r,paint.b),paint.g));
	ALBEDO = paint;
	ROUGHNESS = 0.49;
	METALLIC = 0.035;
	SPECULAR = 0.34;
	EMISSION = paint * (0.09 + 0.22 * rim) + glow_tint.rgb * glow_boost * gleam * (0.47 + rim * 0.38);
}
