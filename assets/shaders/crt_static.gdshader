shader_type spatial;
render_mode unshaded;

// Retro pixelated CRT TV static shader with scanlines & subtle roll bar!
uniform float time_speed = 18.0;
uniform float pixel_density = 48.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = floor(UV * pixel_density) / pixel_density;
	float t = floor(TIME * time_speed);
	float n = hash(uv + vec2(t * 0.13, t * 0.37));
	// Classic dark CRT scanlines
	float scan = 0.78 + 0.22 * sin(UV.y * 140.0);
	// Slow eerie rolling horizontal interference band
	float roll = smoothstep(0.0, 0.08, abs(fract(UV.y - TIME * 0.22) - 0.5));
	float v = mix(0.32, 0.92, n) * scan * mix(0.65, 1.0, roll);
	// Slight CRT edge vignette
	vec2 d = (UV - 0.5) * 2.0;
	float vig = clamp(1.0 - dot(d, d) * 0.38, 0.2, 1.0);
	// Pale ghostly CRT blue-gray phosphor tint
	vec3 col = vec3(v * 0.84, v * 0.92, v * 1.0) * vig;
	ALBEDO = col;
	EMISSION = col * 1.15;
}
