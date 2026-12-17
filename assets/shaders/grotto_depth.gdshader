shader_type spatial;
render_mode unshaded, cull_disabled;
// Painted distance behind the physical reef. The surface light narrows with depth.
float hash(float p) { return fract(sin(p*31.137)*3457.133); }
float coast(float x) {
	float t=fract(x);
	return mix(hash(floor(x)),hash(floor(x)+1.0),t*t*(3.-2.*t));
}
void fragment(){
	vec2 q = vec2(UV.x,1.-UV.y);
	float u=q.x*16.0;
	vec3 col=mix(vec3(.004,.011,.053), vec3(.012,.215,.283),pow(q.y,1.62));
	float t=TIME*.16;
	float x=u-.39*q.y+.042*sin(7.*q.y+t);
	float beam=coast(3.*x+t)*coast(x*1.69-.6*t);
	col+=vec3(.008,.08,.099)*q.y*beam;
	col+=vec3(.026,.206,.22)*pow(q.y,5.)*(.23+.76*coast(u*8.+t));
	for(int i=0; i<3; i++){
		float k=float(i);
		float v=1.1+1.64*k;
		float ridge=.36-.118*k+.225*coast(u*v+3.*k)+.071*coast(u*6.*v);
		ridge+=.058*coast(u*24.+k*42.)+.029*sin(63.*u);
		col=mix(col,vec3(.007,.065,.123)*(1.-k*.257),1.-smoothstep(ridge,ridge+.004,q.y));
	}
	ALBEDO=col;
}
