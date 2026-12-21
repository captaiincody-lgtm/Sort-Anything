shader_type spatial;
render_mode unshaded;
uniform vec3 gem : source_color;
uniform int floor_id = 0;
void fragment() {
	vec2 p = 2.*UV-1.;
	float r = length(p);
	if(r>1.) {discard;}
	float a = atan(p.y,p.x);
	float petal = cos(12.*a);
	float star = cos(6.*a);
	float ring = abs(r-0.55-0.16*petal);
	float lace = abs(r-0.83-0.072*star);
	float spoke = abs(sin(a*12.))*r;
	vec3 gold = vec3(1.,0.57,0.17);
	vec3 ink = vec3(0.008,0.012,0.038);
	vec3 c = mix(ink,gem,0.28+0.21*cos(24.*a));
	if (r<0.55+0.16*petal) { c = mix(gem,gold,0.27+0.23*star); }
	if (r>0.83+0.072*star){ c = mix(gold,gem,0.5+0.42*cos(24.*a)); }
	if (min(min(lace,ring),spoke)<0.014) { c = ink; }
	if (abs(r-0.94)<0.016 || abs(r-0.32)<0.015) { c = gold; }
	if(r<0.30){
		c=ink;
		if(length(p)<0.233 && length(p-vec2(.102,-.069))>.19){c=gold*1.85;}
		if(length((p-vec2(.145,-.01))*vec2(1.,.68))<.05){c=gem*1.7;}
	}
	if (r<.814 && floor_id==3) {
		c = mix(ink,vec3(.27,.13,.046),.5+.24*cos(a*12.));
		if(r>.67 && (abs(sin(a*6.))<.078 || (r>.76 && abs(sin(a*30.))<.09))) {c=gold;}
		float minute=TIME*.105-.41;
		float hour=TIME*.00875+1.5;
		vec2 m=vec2(sin(minute),-cos(minute));
		vec2 h=vec2(sin(hour),-cos(hour));
		if(length(p-m*clamp(dot(p,m),-.11,.655))<.019 || length(p-h*clamp(dot(p,h),-.12,.434))<.034 || r<.065) {c=gold*1.4;}
	}
	if(r<.813 && floor_id==4) {
		c=mix(vec3(.016,.028,.108),gem,.48+.24*p.y);
		float row=floor(p.x*28.);
		vec2 rain = vec2(fract(p.x*28.)-.5,fract(p.y*2.6-TIME*(.8+.47*cos(row))+443.*sin(row))-.5);
		c+=.26*(1.-smoothstep(.018,.1,length(rain*vec2(1.5,.37))));
		if(abs(p.x)<.019 || abs(p.y)<.019 || abs(p.x)>.38 && abs(p.x)<.404){c=ink;}
	}
	if(r<.822 && floor_id==5){
		c=mix(gem*.54,gold*.72,smoothstep(-.8,.54,p.y));
		if(length(p-vec2(0.,.12))<.365){c=gold*2.;}
		if(p.y>.27+.09*sin(5.*p.x)+.082*sin(9.*p.x)) {c=ink;}
		if(p.y<.1 && abs(sin(a*12.))<.024) {c=gold;}
	}
	if(r>0.97){c=ink;}
	ALBEDO = c*(0.95+0.08*sin(p.x*105.)*cos(p.y*72.));
}
