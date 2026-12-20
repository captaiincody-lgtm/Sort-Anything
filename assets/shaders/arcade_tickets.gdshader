shader_type spatial;
render_mode unshaded, cull_disabled;
// Feed new tickets through the slot without stretching their printed faces.
varying float feed;
void vertex() {
	feed = UV.y * length(MODEL_MATRIX[1].xyz) / .13;
}
void fragment() {
	vec2 p = abs(vec2(UV.x, fract(feed)) - .5);
	if (length(vec2(.5)-p)<.082) discard;
	vec3 c = vec3(1., .51, .072);
	if (p.y>.465 && fract(UV.x*10.)>.38) c=vec3(.16,.03,.09);
	if (abs(max(p.x*1.07,p.y)-.39)<.022 || p.y<.12 && p.x<.21) c=vec3(.62,.04,.067);
	ALBEDO=c;
}
