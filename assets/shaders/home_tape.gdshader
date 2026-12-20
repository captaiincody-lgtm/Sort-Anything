shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
float noise(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yxz+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment() {
	vec2 uv=UV;
	float frame=floor(seconds*24.);
	float line=noise(vec2(floor(uv.y*340.),frame));
	float bar=abs(uv.y-fract(seconds*.34+.54));
	float tear=(1.-smoothstep(.0,.052,bar))*(.11+.83*step(.92,noise(vec2(frame,1.))));
	uv.x+=.0016*(line-.5)+tear*(line-.4)*.065;
	float grain=noise(vec2(floor(uv*vec2(590.,336.)))+frame);
	vec3 src=texture(TEXTURE,uv).rgb;
	float mono=dot(src,vec3(.28,.62,.1));
	float glow=pow(smoothstep(.075,.92,mono),1.28);
	float vignette=1.-.84*smoothstep(.19,.71,length(uv-.5));
	float scan=.91+.09*sin(uv.y*1106.);
	float l=glow*vignette*scan+(grain-.48)*.084+tear*grain*.32;
	COLOR=vec4(vec3(.023,.041,.058)+vec3(.68,1.,.95)*l,1.);
}
