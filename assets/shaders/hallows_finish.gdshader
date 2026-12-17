shader_type spatial;
uniform int finish = 0;
varying vec3 pos;
varying vec3 norm;

float hash(vec2 q) { return fract(sin(dot(q,vec2(14.91,43.68)))*8274.51); }
float star(vec2 p,float r) {
	vec2 v=sqrt(abs(p));
	return 1.-smoothstep(.95,1.04,(v.x+v.y)/sqrt(r));
}
float bat(vec2 p) {
	p.x=abs(p.x);
	float wing=step(p.x,.42)*step(p.y,.055+.16*p.x)*step(-.165+.23*p.x+.07*abs(sin(16.*p.x)),p.y);
	float ear=step(p.x,.068)*step(p.y,.05+1.2*p.x)*step(-.12,p.y);
	return max(wing,ear);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec3 gold=vec3(.81,.356,.087);
	vec3 c=vec3(.03,.012,.036);
	vec3 light=vec3(0.);
	vec2 p=pos.xz;
	float m=abs(norm.x)>.8 ? pos.z : pos.x;
	if(finish==0 || finish==4) {
		// Striped damask in room coordinates, continuous across every opening.
		vec2 q=vec2(m,pos.y)*(finish==4?6.:1.43);
		q.x+=.5*mod(floor(q.y),2.);
		vec2 cell=fract(q)-.5;
		float f=abs(fract(q.x*4.)-.5);
		float diamond=abs(cell.y)+abs(cell.x);
		c=mix(vec3(.119,.028,.093),vec3(.174,.047,.112),step(f,.28));
		if(finish==4) c=mix(vec3(.043,.102,.119),vec3(.087,.132,.145),step(f,.28));
		c=mix(c,vec3(.37,.125,.153),step(abs(diamond-.48),.012));
		c=mix(c,vec3(.074,.019,.067),bat(cell*1.53));
		c=mix(c,gold,star(cell-vec2(0,.299),.065));
		c*=.67+.33*smoothstep(.83,1.54,pos.y);
		if(finish==4) c*=1.52;
	} else if(finish==1 || finish==5) {
		// Smoked oak parquet with a narrow brass double border.
		vec2 q=vec2(p.x+p.y,p.y-p.x)*.7071068*(finish==1?3.67:16.);
		float row=floor(q.y);
		vec2 tile=vec2(q.x+row,q.y);
		bool vertical=mod(floor(q.x)-row,8.)>=4.;
		if(vertical) q=q.yx+vec2(4.,0.);
		tile=vec2((q.x-floor(q.y))*.125,q.y);
		vec2 local=fract(tile);
		float lengthwise=mod(floor(q.x)-floor(q.y),8.)+fract(q.x);
		if(vertical) lengthwise=mod(lengthwise+3.,8.);
		float seam=min(min(local.y,1.-local.y),min(lengthwise,abs(4.-lengthwise)));
		float tone=hash(floor(tile));
		float grain=sin(36.*q.y+1.7*sin(q.x*1.75+q.y*5.));
		c=mix(vec3(.141,.045,.045),vec3(.357,.139,.072),tone);
		c*=.87+.094*grain+.096*hash(floor(p*93.));
		c=mix(vec3(.053,.011,.021),c,smoothstep(.004,.029,seam));
		float border=min(7.2-abs(p.x),6.7-abs(p.y));
		if(finish==1) {
			if(border<.39) c*=.52;
			if(abs(border-.376)<.015 || abs(border-.443)<.008)c=gold;
			c*=mix(.49,1.,smoothstep(0.,1.75,border));
		}
	} else if(finish==2) {
		vec2 q=p/vec2(3.6,2.68);
		vec2 f=abs(fract(q+.5)-.5);
		float frame=max(f.x,f.y);
		c=mix(vec3(.034,.026,.083),vec3(.117,.053,.173),1.-frame*1.91);
		if(abs(frame-.442)<.005 || abs(frame-.401)<.0025)c=gold;
		if(abs(f.x+f.y-.666)<.005 && frame<.442)c=gold;
		float s=star(f,.177)+star(f-vec2(.302,.302),.037);
		vec2 u=p*2.61;
		s+=star(fract(u)-.5,.087)*step(.55,hash(floor(u)));
		light=vec3(.95,.56,.208)*s;
	} else if(finish==3) {
		vec2 uv=UV-.5;
		vec2 a=abs(uv);
		float border=max(a.x,a.y);
		c=mix(vec3(.092,.019,.087),vec3(.32,.032,.086),step(.53,fract((a.x+a.y)*18.))*.35+.53);
		float radius=length(uv*vec2(1.34,1.));
		if(radius<.314)c=vec3(.067,.019,.073);
		if(abs(radius-.325)<.009 || abs(radius-.282)<.005)c=gold;
		if(border>.429)c=vec3(.043,.015,.051);
		if(abs(border-.487)<.005 || abs(border-.42)<.003)c=gold;
		if(border>.435 && border<.477)c=mix(c,vec3(.789,.15,.06),step(.5,fract((a.x+a.y)*45.)));
		c=mix(c,gold,bat(uv*vec2(2.1,1.7)));
		c=mix(c,vec3(.814,.208,.071),star(a-vec2(.323,.319),.128));
		c*=.81+.18*hash(floor(p*99.));
	} else {
		c=vec3(.09,.018,.041)*(.9+.17*sin(34.*m+sin(pos.y*5.)));
	}
	ALBEDO=c;
	ROUGHNESS=.82;
	EMISSION=light+c*(finish==2?.32:.158);
}
