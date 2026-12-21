shader_type spatial;

uniform vec3 dye : source_color;
uniform bool wall = false;
varying vec3 world;
varying vec3 normal;

float hash(vec2 cell){
	return fract(sin(dot(cell, vec2(113.31, 47.19))) * 21053.82);
}

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment(){
	vec2 uv = abs(normal.y) > 0.5 ? world.xz : vec2(abs(normal.x) > 0.5 ? world.z : world.x, world.y);
	vec3 color = dye;
	if (wall) {
		vec2 p = uv * vec2(1.45,1.08);
		p.x += mod(floor(p.y),2.) * 0.5;
		p = abs(fract(p)-0.5);
		float border = abs(p.x+p.y-0.395);
		float wing = length((p-vec2(0.095,0.04))*vec2(1.,1.8));
		float filigree = min(border,abs(wing-0.09));
		float stencil = 1. - smoothstep(0.005,0.009+fwidth(filigree),filigree);
		color = mix(color,vec3(0.68,0.42,0.16),stencil*0.23);
		color *= 0.88+0.12*cos(uv.x*9.11);
	} else {
		vec2 board = uv / vec2(2.52,0.205);
		board.x += hash(vec2(floor(board.y),2.));
		vec2 id = floor(board);
		vec2 q = fract(board);
		vec2 d = min(q,1.-q) * vec2(2.52,0.205);
		float edge = min(d.x,d.y);
		float variation = hash(id);
		float grain = q.y * 51. + 2.1*sin(q.x*12.+variation*6.) + sin(q.y*16.+q.x*5.);
		color *= (0.78+0.5*variation+0.08*sin(grain)+0.045*sin(grain*2.4));
		color *= mix(0.31,1.,smoothstep(0.001,0.006+fwidth(edge),edge));
	}
	ALBEDO = color;
	ROUGHNESS = wall ? 0.92 : 0.58;
}
