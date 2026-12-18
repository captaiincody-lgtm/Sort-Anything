shader_type spatial;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p = world.xz-vec2(0.,2.8);
	vec2 grid = vec2(p.x+p.y,p.y-p.x)/1.42;
	vec2 uv = abs(fract(grid)-.5);
	float grain = sin(p.y*7.+sin(p.x*4.)+1.27*sin(p.y*3.+p.x*4.));
	vec3 c = mix(vec3(.022,.057,.096),vec3(.037,.102,.145),mod(dot(floor(grid),vec2(1.)),2.));
	c += .006*grain;
	float joint = max(uv.x,uv.y);
	c *= 1.-.59*smoothstep(.485,.50,joint);
	float strip = min(abs(abs(p.x)-6.82),abs(abs(p.y)-5.76));
	float line = min(abs(strip-.078),abs(strip-.19));
	c = mix(c,vec3(.47,.267,.095),1.-smoothstep(.01,.022,line));
	c = mix(c,vec3(.073,.29,.327),1.-smoothstep(.034,.065,strip));
	// Small mother-of-pearl inserts at the tile corners.
	c = mix(c,vec3(.15,.34,.367),smoothstep(.912,.933,uv.x+uv.y));
	float caustic = sin(p.x*3.1+sin(4.*p.y+TIME*.65))+sin(p.y*4.6+cos(p.x*3.+TIME*.69));
	float edge = 1.-smoothstep(0.,4.8,min(abs(world.z+4.3),abs(abs(p.x)-9.8)));
	ALBEDO = c*.70;
	ROUGHNESS = .38;
	METALLIC = .183;
	EMISSION = c*.275+vec3(.022,.079,.103)*edge*smoothstep(1.15,1.96,caustic);
}
