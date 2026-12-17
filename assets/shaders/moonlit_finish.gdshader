shader_type spatial;
uniform int finish=0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(13.71,63.91)))*23754.54);}
float glint(vec2 p,float r){p=abs(p);return 1.-step(r,max(p.x,p.y)+2.95*min(p.x,p.y));}
float contact(vec2 pt, vec2 extent) {
	return smoothstep(-.08,.33,length(max(abs(pt)-extent,vec2(0.))));
}
void fragment(){
	vec2 p=world.xz;
	vec3 gold=vec3(.585,.284,.071);
	vec3 teal=vec3(.018,.085,.096);
	vec3 navy=vec3(.012,.012,.042);
	vec3 c=navy;
	float grain=hash(floor(p*83.));
	float glow=0.;
	if(finish==0){
		vec2 q=mat2(vec2(.707,.707),vec2(-.707,.707))*p/1.13;
		vec2 a=abs(fract(q)-.5);
		float seam=max(a.x,a.y);
		float vein=sin(9.*p.x+3.*p.y+sin(p.y*5.)+.4*sin(19.*p.x+7.*p.y));
		c=mix(vec3(.032,.032,.063),vec3(.061,.065,.108),mod(floor(q.x)+floor(q.y),2.));
		c*=.91+.14*grain+.08*vein+.094*step(.97,vein);
		if(seam>.489)c=navy;
		if(a.x+a.y>.853)c=gold*.58;
		if(a.x+a.y>.887)c=teal;
		if(seam<.064)c=gold*.74;
		c*=.5+.5*smoothstep(0.,1.33,8.3-max(abs(p.x),abs(p.y)));
	} else if(finish==1){
		// Pick the wall axis using world position so the damask stays fixed as the camera turns.
		vec2 uv=vec2(abs(world.x)>8.29?world.z:world.x,world.y);
		vec2 q=uv*vec2(1.51,.968);
		vec2 a=abs(fract(q)-.5);
		float d=a.x+a.y;
		c=mix(vec3(.027,.029,.067),teal,.45+.18*sin(uv.x*57.)+.36*uv.y/4.8);
		if(abs(d-.494)<.017)c+=vec3(.062,.045,.027);
		if(abs(d-.399)<.012)c+=vec3(.023,.026,.033);
		c=mix(c,gold*.46,glint(a,.134));
		if(d>.94)c=gold*.51;
		c*=.82+.18*hash(floor(uv*100.));
	}else if(finish==2){
		vec2 q=p/vec2(3.63,3.);
		vec2 a=abs(fract(q+.5)-.5);
		float edge=max(a.x,a.y);
		float r=length(a);
		c=mix(navy,vec3(.028,.019,.071),.83-.61*edge+.13*sin(world.z*2.3+p.x));
		if(abs(edge-.45)<.006||abs(edge-.407)<.002||abs(r-.338)<.003)c=gold;
		if(abs(a.x+a.y-.63)<.006&&edge<.45)c=gold;
		vec2 stars=p*3.;
		glow=glint(fract(stars)-.5,.123)*step(.46,hash(floor(stars)));
		glow+=glint(a,.157)+glint(a-.283,.056);
		c=mix(c,gold,glow);
	}else{
		vec2 a=abs(UV-.5);
		float x=a.x;
		vec2 q=vec2(x,fract(a.y*7.)-.5);
		float r=length(q);
		c=mix(vec3(.122,.009,.034),vec3(.307,.018,.069),.55+.273*cos(q.x*29.+q.y*22.));
		if(x>.349)c=navy;
		if(x>.402&&x<.466)c=mix(teal,gold*.78,step(.46,fract((q.y+x)*6.)));
		if(abs(x-.348)<.008||abs(x-.477)<.006||abs(x-.398)<.005||abs(x-.37)<.004)c=gold;
		if(abs(r-.282)<.006||abs(r-.247)<.004)c=gold*.62;
		if(r<.222)c=vec3(.069,.011,.048);
		float angle=atan(q.y,q.x);
		if(r<.318&&r>.284&&cos(angle*24.)>.82)c=gold*.86;
		if(abs(r-.145)<.009)c=gold*.68;
		c=mix(c,gold*.82,glint(q,.196)+glint(q-vec2(.29,.419),.059));
		if(x>.397&&x<.462&&cos(q.y*67.)>.54)c=navy;
		if(a.y>.488)c=gold;
		c*=.84+.16*grain;
	}
	if(finish==0 || finish==3){
		vec2 a=abs(p);
		float shade=contact(a-vec2(3.65,3.4),vec2(.35,1.23))*contact(a-vec2(3.65,0.),vec2(.35,1.23));
		shade*=contact(a-vec2(7.95,0.),vec2(.34,6.4));
		shade*=contact(vec2(a.x,abs(p.y+.10)-2.1),vec2(1.145,.56));
		shade*=contact(p-vec2(-4.6,7.95),vec2(1.33,.55));
		c*=mix(.26,1.,shade);
	}
	ALBEDO=c;
	ROUGHNESS=.81;
	EMISSION=c*(finish==2?.53:.17)+vec3(1.,.66,.18)*glow;
}
