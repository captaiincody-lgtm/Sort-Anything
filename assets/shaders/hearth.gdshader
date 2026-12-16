shader_type spatial;
uniform int finish = 0; // Hall paper, parlor paper, boards, runner, hearth rug, ceiling
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
float noise_at(vec2 q){
	vec3 a=fract(q.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float band(float x,float w){
	float blur=clamp(fwidth(x)*.62,.001,.1);
	return 1.-smoothstep(w-blur,w+blur,abs(x));
}
float gem(vec2 p, vec2 r){
	return band(dot(abs(p)/r,vec2(1.)),1.);
}
vec3 textile(vec2 xy,bool runner){
	vec3 gold=vec3(.81,.39,.115),pink=vec3(.68,.16,.143),ink=vec3(.044,.012,.039);
	vec3 base=runner ? vec3(.31,.023,.055) : vec3(.136,.023,.075);
	vec2 dim=runner ? vec2(2.30,16.8) : vec2(3.6,2.8);
	vec2 p=(xy-.5)*dim;
	float edge=min(dim.x*.5-abs(p.x),dim.y*.5-abs(p.y));
	vec2 q=abs(vec2(p.x,mod(p.y+1.05,2.1)-1.05));
	if(!runner){q=abs(p*vec2(.65,.84));}
	float a=q.x+q.y*.9;
	vec3 col=mix(base,ink,band(a-.65,.094)*.91);
	col=mix(col,pink,band(a-.78,.016));
	col=mix(col,gold,band(a-.69,.012)+band(a-.565,.012));
	col=mix(col,ink,gem(q,vec2(.37,.427)));
	col=mix(col,gold,gem(q,vec2(.238,.314)));
	col=mix(col,base,gem(q,vec2(.176,.237)));
	col=mix(col,gold,gem(q,vec2(.064,.123)));
	col=mix(col,pink,gem(q-vec2(.326,.332),vec2(.099,.118)));
	col=mix(col,pink,gem(q-vec2(.599,.648),vec2(.135,.196)));
	col=mix(col,gold,gem(q-vec2(.599,.648),vec2(.039,.084)));
	col=mix(col,gold,gem(q-vec2(.0,.699),vec2(.083,.158)));
	col=mix(col,ink,1.-smoothstep(.224,.235,edge));
	float braid=abs(fract((p.x+p.y)*4.)-.5);
	col=mix(col,pink,band(edge-.133,.056));
	col=mix(col,gold,band(edge-.133,.026)*band(braid-.25,.14));
	col=mix(col,gold,band(edge-.224,.012)+band(edge-.053,.011));
	return col;
}
void fragment(){
	vec2 xz=world.xz;
	float grain=noise_at(floor(xz*94.));
	vec3 col=vec3(.01);
	if(finish<2){
		vec2 st=vec2(axis.x>.7?world.z:world.x,world.y);
		vec2 uv=st*vec2(2.22,1.69);
		vec2 p=abs(fract(uv)-.5);
		float damask=band(p.x+p.y-.5,.011);
		damask+=gem(p,vec2(.041,.176))+.68*gem(p-vec2(.078,.032),vec2(.061,.073));
		damask+=gem(p-vec2(.5),vec2(.055,.106));
		vec3 paper=finish==0 ? vec3(.063,.161,.171):vec3(.302,.129,.164);
		col=paper*(.893+.108*step(.25,p.x)+.43*damask);
		col*=.57+.43*smoothstep(.94,1.48,st.y);
		col*=1.-.47*smoothstep(2.97,3.58,st.y);
		grain=noise_at(floor(st*95.));
	}else if(finish==2){
		vec2 wood=xz*vec2(.66,4.75);
		wood.x+=noise_at(vec2(floor(wood.y),5.));
		vec2 u=fract(wood);
		float seam=max(band(min(u.y,1.-u.y),.016),band(min(u.x,1.-u.x),.0025));
		float g=sin(wood.y*52.+sin(wood.x*7.)*1.05+sin(wood.y*19.));
		col=vec3(.29,.094,.047)*(.78+.36*noise_at(floor(wood))+.047*g);
		col*=1.-.64*seam;
		col*=.67+.33*smoothstep(0.,.66,world.z>-14.7?2.7-abs(world.x):6.6-abs(world.x));
	}else if(finish<5){
		col=textile(UV,finish==3);
	}else{
		vec2 edge=abs(fract(xz*.5)-.5);
		float d=max(edge.x,edge.y);
		col=vec3(.096,.046,.071)*(.79+.21*smoothstep(.36,.42,d)+.85*band(d-.446,.006)-.51*band(d-.49,.013));
	}
	ALBEDO=col*(.93+.14*grain);
	ROUGHNESS=.89;
	SPECULAR=.13;
}
