shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Full-screen color-vision filter (drawn last, over the 3D view and every UI layer).
//  1. Correction: re-maps colors in Oklab so differences a viewer can't see move onto axes they can:
//       axis 1 (protan / deutan): red-green difference -> lightness & blue-yellow
//       axis 2 (tritan):          blue-yellow difference -> lightness & red-green
//       axis 3 (monochromacy):    hue -> lightness
//     The alpha/beta amounts were fitted offline against the game's candy, potion & fish palettes.
//     Lightness shifts are measured against the whole frame's average tint, so a warm-lit room keeps
//     its overall brightness and only the differences between colors turn into brightness differences.
//  2. Optional simulation (for previewing what a viewer with that color vision sees).

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D screen_avg_tex : hint_screen_texture, filter_linear_mipmap;
uniform int axis = 0;
uniform float alpha_amt = 0.0;
uniform float beta_amt = 0.0;
uniform float strength = 1.0;
uniform bool simulate = false;
uniform vec3 sim_r = vec3(1.0, 0.0, 0.0);
uniform vec3 sim_g = vec3(0.0, 1.0, 0.0);
uniform vec3 sim_b = vec3(0.0, 0.0, 1.0);

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 linear_to_srgb(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

vec3 linear_to_oklab(vec3 c) {
	float l = 0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b;
	float m = 0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b;
	float s = 0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b;
	l = pow(max(l, 0.0), 1.0 / 3.0);
	m = pow(max(m, 0.0), 1.0 / 3.0);
	s = pow(max(s, 0.0), 1.0 / 3.0);
	return vec3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s);
}

vec3 oklab_to_linear(vec3 c) {
	float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
	float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
	float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
	l = l * l * l;
	m = m * m * m;
	s = s * s * s;
	return vec3(
		4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
		-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
		-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s);
}

void fragment() {
	vec3 lin = srgb_to_linear(texture(screen_tex, SCREEN_UV).rgb);
	if (axis > 0 && strength > 0.0) {
		vec3 ok = linear_to_oklab(lin);
		vec3 avg = linear_to_oklab(srgb_to_linear(textureLod(screen_avg_tex, vec2(0.5), 12.0).rgb));
		vec2 rel = ok.yz - avg.yz;
		float a = alpha_amt * strength;
		float b = beta_amt * strength;
		if (axis == 1) {
			ok = vec3(ok.x + b * rel.x, ok.y, ok.z + a * ok.y);
		} else if (axis == 2) {
			ok = vec3(ok.x + b * rel.y, ok.y + a * ok.z, ok.z);
		} else {
			ok.x += a * rel.x + b * rel.y;
		}
		lin = clamp(oklab_to_linear(ok), 0.0, 1.0);
	}
	if (simulate) {
		lin = vec3(dot(sim_r, lin), dot(sim_g, lin), dot(sim_b, lin));
	}
	COLOR = vec4(linear_to_srgb(lin), 1.0);
}
