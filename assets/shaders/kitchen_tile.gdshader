shader_type spatial;
uniform int surface_kind = 0;
varying vec3 pos;
varying vec3 dir;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dir=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
float stripe(float a,float b){
	float d=clamp(fwidth(a),.001,.087);
	return 1.-smoothstep(b-d,b+d,abs(a));
}
void fragment(){
	vec2 st=vec2(dir.x>.5?pos.z:pos.x,pos.y);
	vec3 dye;
	if(surface_kind==0){
		vec2 a=pos.xz*2.62;
		vec2 p=abs(fract(a)-.5);
		float d=p.x+p.y;
		float k=mod(floor(a.x)+floor(a.y),2.);
		dye=mix(vec3(.53,.396,.274),vec3(.417,.302,.212),k);
		dye=mix(dye,vec3(.034,.079,.092),smoothstep(.73,.76,d));
		dye=mix(dye,vec3(.4,.143,.049),smoothstep(.894,.93,d));
		dye*=1.-.41*stripe(min(.5-p.x,.5-p.y),.007);
	}else if(surface_kind==1){
		vec2 p=abs(fract(st*vec2(2.4,1.9))-.5);
		float knot=stripe(p.x+p.y-.5,.012)+stripe(p.x*2.+p.y,.122);
		dye=vec3(.087,.19,.178)*(.87+.29*knot+.115*step(.26,p.x));
		dye*=1.-.45*smoothstep(2.86,3.6,pos.y);
	}else{
		vec2 a=st*vec2(4.,6.5);
		a.x+=.5*mod(floor(a.y),2.);
		vec2 p=abs(fract(a)-.5);
		float d=min(.5-p.x,.5-p.y);
		dye=mix(vec3(.25,.165,.11),vec3(.75,.568,.387),smoothstep(.008,.026,d));
		dye+=.09*stripe(d-.044,.012);
		if(int(floor(a.y))==10){
			dye=vec3(.046,.186,.154);
			dye=mix(dye,vec3(.86,.484,.17),stripe(p.x+p.y*.71-.331,.034)+stripe(p.x+p.y,.088));
		}
	}
	ALBEDO=dye;
	ROUGHNESS=.74;
	SPECULAR=.16;
}
