shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 p=UV*2.-1.;
	if (length(pow(abs(p),vec2(6.)))>.966) discard;
	vec2 uv=floor((p*(1.+.073*dot(p,p)))*vec2(88.,67.))/vec2(88.,67.);
	float roll=fract(TIME*.28);
	float noise=fract(sin(dot(uv+floor(TIME*18.),vec2(81.1,51.5)))*4751.);
	vec3 c=mix(vec3(.012,.026,.149),vec3(.053,.43,.79),uv.y+.65);
	float rays=sin(atan(uv.y,uv.x)*15.+TIME*1.86);
	c+=vec3(.05,.103,.15)*step(0.,rays);
	float flash=step(.6,sin(TIME*3.));
	if(length(uv*vec2(1.31,1.))<.553+rays*.039)c=vec3(.62,.046,.151)+flash*.074;
	if(abs(uv.y-.669)<.085)c=vec3(.009,.011,.072);
	if(abs(uv.y-.669)<.04 && fract(uv.x*11.+TIME)>.22)c=vec3(.19,.46,.63);
	if(uv.y<-.631 && uv.y>-.753 && abs(uv.x)<.663)c=vec3(.046,.134,.35);
	float line=step(.51,fract(UV.y*95.));
	float strip=1.-smoothstep(.001,.09,abs(UV.y-roll));
	ALBEDO=(c+.023*noise+.138*strip)*(1.-.37*line)*(1.-.22*dot(p,p));
}
