shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float drag = 0.;
uniform int finish = 0;
void vertex(){
	if(finish==4){VERTEX.y+=.006+.009*sin(TIME*2.2);}
	if(finish==5){VERTEX.x+=drag*pow(max(-VERTEX.y,0.),2.);}
}
void fragment(){
	vec3 c=COLOR.rgb;
	vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
	float rim=pow(1.-max(dot(n,VIEW),0.),3.);
	float glint=smoothstep(.61,.94,c.g)*smoothstep(.67,.92,max(c.r,c.b));
	float gilt=smoothstep(.23,.62,c.r-c.b)*smoothstep(.12,.41,c.g);
	ALBEDO=c*.55;
	METALLIC=.12+gilt*.32;
	ROUGHNESS=.38;
	EMISSION=c*(.45+.32*glint+.24*rim);
	if(finish==1 || finish==5){
		ALBEDO=c*.47;
		EMISSION=c*(.29+.19*rim+.19*glint);
		ROUGHNESS=.49;
	}
	if(finish==2){
		ALBEDO=c*.27;
		EMISSION=c*(.73+.12*rim);
		ROUGHNESS=.68;
	}
	if(finish==4){
		ALBEDO=c*.27;
		EMISSION=mix(vec3(.35,.65,.94),vec3(.98,.98,.98),rim)*(.89+.11*sin(TIME*2.2));
	}
	if(finish==3){
		ALBEDO=c*.69;
		EMISSION=c*(.17+.88*glint);
		ROUGHNESS=.65;
	}
}
