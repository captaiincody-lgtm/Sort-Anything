shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 q){
	vec3 a=fract(q.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yxz+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 q){
	vec2 i=floor(q),f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec3 normal=normalize(n);
	vec2 rock=floor(vec2(p.x+.79*p.z,p.y+.18*p.z)*75.)/75.;
	float swell=noise(rock*.92);
	float grit=noise(rock*6.1+4.*swell);
	float fleck=hash(floor(rock*62.));
	float height=rock.y*2.5+.65*swell+.26*grit+.12*sin(rock.x*3.);
	float seam=smoothstep(.02,.10,fract(height));
	float facet=hash(floor(vec2(rock.x*.84+swell,height)));
	float light=clamp(.52+dot(normal,normalize(vec3(-.37,.86,.29)))*.47,0.,1.);
	float deep=1.-smoothstep(-6.6,5.9,p.y);
	vec3 tint=mix(vec3(.013,.079,.135),vec3(.014,.015,.056),deep);
	vec3 strata=mix(vec3(.038,.143,.235),vec3(.13,.073,.205),facet);
	float moss=smoothstep(.56,.82,swell*.63+.35*grit+normal.y*.13);
	strata=mix(strata,vec3(.035,.38,.317),moss);
	strata=mix(strata,vec3(.32,.272,.233),smoothstep(.68,.96,normal.y)*.61);
	vec3 stone=mix(strata,COLOR.rgb,.22);
	float dapple= (.36+grit*.44+fleck*.16+facet*.3)*(.6+.4*seam);
	vec2 uv=p.xz*1.71+vec2(.41,1.41)*p.y;
	float wav=sin(uv.x*2.+sin(uv.y+TIME*.8)+TIME*.29)+cos(uv.y*1.9+sin(uv.x+TIME*.72));
	float beam=(1.-smoothstep(.0,.14,abs(wav)))*(.3+light)*(.095-.075*deep);
	float sparkle=step(.994,fleck)*smoothstep(.58,.84,grit)*(.66+.31*sin(p.x*8.+TIME*.9));
	vec3 base=tint*.52+stone*(.29+light*.92)*dapple*(1.-deep*.4);
	base+=vec3(.24,.95,1.)*(beam+sparkle*.69);
	ALBEDO=mix(base,vec3(.018,.146,.22),.38*smoothstep(3.,13.,length(VERTEX)));
}
