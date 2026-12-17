shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float current = 0.0;

varying vec3 pos;
varying vec3 n;
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.28 + origin.x * 1.65 - origin.z * 0.72;
	float h = max(0.0, VERTEX.y);
	// Only the flexible specimens sway. A stem moves slowly and the blade tips ripple.
	float bend = current * h * (0.115*sin(t-3.2*h) + 0.038*sin(t*1.47+h*7.6));
	VERTEX.x += bend;
	VERTEX.z += current * h * 0.047*cos(t*0.8-h*4.0);
	VERTEX.y += current * h * 0.011*sin(t*2.8+9.0*VERTEX.z+h*11.0);
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 norm = FRONT_FACING ? n : -n;
	vec3 hue = COLOR.rgb;
	float exposure = clamp(0.5+0.5*dot(norm, normalize(vec3(-0.32,0.89,0.35))),0.0,1.0);
	float bounce = smoothstep(0.21,1.64,pos.y);
	vec2 p = pos.xz*2.7+pos.y*vec2(1.45,1.32);
	float time = TIME*0.78;
	float ray = abs(sin(p.x+time*.72+sin(p.y)) + cos(p.y+sin(p.x+time)));
	float lace = (1.0-smoothstep(0.0,.127,ray))*max(norm.y,0.);
	float lum = 0.257 + 0.679*exposure + .178*bounce + .26*lace;
	float rim = pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
	float fleck = fract(sin(dot(floor(pos*74.0),vec3(74.39,11.57,49.25)))*3484.47);
	vec3 rgb=hue*lum*vec3(1.0,1.01,1.13) * (0.93+fleck*.105);
	rgb += vec3(.01,.095,.12)*rim+vec3(.007,.016,.046)*(1.-exposure);
	// Small warm windows and pearl tips glow in the shaded recesses.
	rgb += hue*smoothstep(.69,.93,min(hue.g,hue.r))*.6;
	// Temper sunlight at the base of the rocks, glint on hard edges.
	float ground = smoothstep(.227,.462,pos.y);
	rgb *= mix(vec3(.64,.74,.91),vec3(1.),ground);
	rgb += vec3(.062,.135,.156)*lace*max(hue.r,hue.b);
	float depth = smoothstep(2.,13.,distance(CAMERA_POSITION_WORLD,pos));
	ALBEDO = mix(rgb,vec3(.008,.087,.146),depth*.35);
}
