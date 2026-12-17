shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform int style = 0;
varying vec3 local;
void vertex(){
	local = VERTEX;
	if(style==2){
		float h=max(VERTEX.y-.23,0.);
		float phase=TIME*6.+VERTEX.x*12.+VERTEX.z*29.;
		VERTEX.x+=.094*h*sin(phase);
		VERTEX.y+=.21*h*(sin(phase)+.34*cos(phase*2.2));
	}
}
void fragment(){
	vec3 c=COLOR.rgb;
	ALBEDO=c*.67;
	ROUGHNESS=.71;
	float shine=step(.708,c.g)*step(.65,max(c.r,c.b));
	EMISSION=c*(.155+shine*.96);
	if(style==1){
		EMISSION=c*(.126+smoothstep(.038,.067,local.z)*(1.-smoothstep(.095,.23,local.z))*1.32);
	}
	if(style==2){
		EMISSION=c*(1.05+.44*sin(TIME*8.+local.x*5.))+vec3(.93,.26,.02)*(1.-smoothstep(.2,.85,local.y));
	}
	if(style==3){
		ALBEDO=c*.53;
		EMISSION=c*(.31+shine*.54);
	}
}
