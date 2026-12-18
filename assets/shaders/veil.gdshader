shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float weight = 1.0;
uniform float pull = 0.0;
uniform float trail = 0.0;
uniform float clock = 0.0;
uniform bool hair = false;
uniform bool skirt = false;
void vertex(){
	float drag = hair ? smoothstep(0., .88, -VERTEX.y) : (skirt ? 1.-smoothstep(.0,1.22,VERTEX.y) : 0.);
	if(hair) VERTEX.x -= pull*drag*(-VERTEX.y);
	VERTEX.x += drag*(.018*sin(clock*2.31+VERTEX.y*7.+VERTEX.z*9.)-trail*.21);
	VERTEX.z += drag*.014*cos(clock*1.8+VERTEX.x*7.+VERTEX.y*5.);
}
void fragment(){
	// Dither only during arrival and retreat so the silhouette still occludes itself.
	float grain = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
	if(grain >= weight) discard;
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),4.);
	ALBEDO = COLOR.rgb*.55 + vec3(.002,.001,.004) + rim*vec3(.009,.003,.014);
}
