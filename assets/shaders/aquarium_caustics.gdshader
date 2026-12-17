shader_type spatial;
render_mode unshaded;
uniform float caustic_strength = 0.48;
varying vec3 pos;
float grain(vec2 p){return fract(sin(dot(p,vec2(47.27,18.43)))*3538.734);}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=pos.xz;
	float time=TIME*.51;
	float ridge=sin(19.*p.y+1.36*sin(3.71*p.x+sin(p.y*4.5))+sin(p.x*5.));
	float wave=.5+.5*sin(p.x*2.+sin(p.y*2.5));
	float sand=.07*ridge+.48*wave+.18*grain(floor(p*68.))+.083*grain(floor(p*22.));
	vec3 base=mix(vec3(.073,.142,.214),vec3(.71,.557,.386),sand);
	vec2 a=p*3.+vec2(.42,-.32)*time;
	vec2 b=p*4.3+vec2(-.348,.545)*time;
	float line=abs(sin(a.x+sin(a.y)) + cos(a.y+cos(a.x)));
	float line2=abs(sin(b.x+.71*cos(b.y)) + cos(b.y+.61*sin(b.x)));
	float light=pow(1.-smoothstep(0.,.223,min(line,line2)),2.);
	float deep=1.-smoothstep(-9.65,-6.6,p.y);
	base=mix(base,vec3(.015,.058,.085),deep*.74);
	ALBEDO=base+vec3(.3,.88,1.)*(.08+.58*light)*caustic_strength;
}
