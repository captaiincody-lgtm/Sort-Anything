shader_type spatial;
render_mode cull_disabled;

uniform sampler2D looks : source_color, filter_nearest, repeat_disable;
uniform float row_offset;
uniform float roughness;
uniform float metallic;
uniform float specular;

void vertex() {
	// Fetch the original Blender vertex paint before interpolating across the triangle.
	COLOR.rgb = textureLod(looks, UV + vec2(0.0, row_offset), 0.0).rgb;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = specular;
}
