shader_type sky;
// Fixed celestial sphere. The house interior keeps its original environment.
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.11369,.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float wisps(vec2 p) {
	return .51*noise(p)+.27*noise(p*2.11)+.145*noise(p*4.25)+.075*noise(p*8.41);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(0.,d.y);
	vec3 light=normalize(vec3(.95,.437,-.33));
	float dist=length(d-light);
	vec3 c=mix(vec3(.19,.117,.203),vec3(.036,.057,.146),smoothstep(0.,.31,h));
	c=mix(c,vec3(.005,.009,.044),smoothstep(.22,.93,h));
	vec2 p=d.xz/(.12+h);
	float cloud=smoothstep(.42,.73,wisps(p*vec2(1.02,2.1)+vec2(11.6,2.2)));
	vec2 sp=d.xz/(h+.63)*184.;
	vec2 cell=floor(sp);
	float stars=step(.977,hash(cell))*smoothstep(.06,.35,h);
	float core=1.-smoothstep(.028,.19,length(fract(sp)-.5));
	c+=stars*core*vec3(.95,1.,1.3);
	c+=vec3(.24,.39,.59)*exp(-8.*dist)+vec3(.5,.78,1.1)*exp(-34.*dist);
	float disk=1.-smoothstep(.048,.05,dist);
	c=mix(c,vec3(1.84,1.86,1.84)*(.51+.76*wisps(d.zy*68.)),disk);
	c=mix(c,vec3(.05,.047,.106)+vec3(.22,.31,.48)*exp(-5.7*dist),cloud*.78);
	COLOR=c;
}
