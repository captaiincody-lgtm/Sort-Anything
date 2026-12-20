shader_type spatial;
render_mode unshaded, cull_disabled;
// Neon tubes and bulbs. Vertex colour (or tint) is the light colour; `chase` makes bulbs run.
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 2.2;
uniform float flicker = 0.0;
uniform float chase = 0.0;
void fragment(){
	vec3 c = COLOR.rgb * tint.rgb;
	float f = 1.0 - flicker * step(0.93, fract(sin(floor(TIME * 12.0) * 12.9898) * 43758.5453));
	float ch = chase > 0.0 ? 0.55 + 0.45 * step(0.5, fract(NODE_POSITION_WORLD.x * 0.0 + (VERTEX.x + VERTEX.y) * 3.0 - TIME * chase)) : 1.0;
	ALBEDO = c;
	EMISSION = c * power * f * ch;
}
