shader_type canvas_item;

// Optional Cozy Retro Pixel-Art Post-Process Shader (toggleable in Pause Settings!)
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_nearest;
uniform float pixel_size : hint_range(1.0, 6.0) = 2.0;
uniform float color_steps : hint_range(12.0, 64.0) = 36.0;
uniform bool enabled = true;

void fragment() {
	if (!enabled) {
		COLOR = texture(SCREEN_TEXTURE, SCREEN_UV);
	} else {
		vec2 screen_res = vec2(textureSize(SCREEN_TEXTURE, 0));
		vec2 grid = max(vec2(1.0), screen_res / pixel_size);
		vec2 snapped_uv = (floor(SCREEN_UV * grid) + 0.5) / grid;
		vec4 col = texture(SCREEN_TEXTURE, snapped_uv);
		// Subtle warm candy-shop color quantization for crisp pixel charm
		col.rgb = floor(col.rgb * color_steps + 0.5) / color_steps;
		COLOR = col;
	}
}
