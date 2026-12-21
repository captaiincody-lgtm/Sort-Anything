shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// World-space finishes keep the print aligned across wall segments and window headers.
uniform sampler2D swatches : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.);
uniform int finish = 0;
uniform float pitch = 1.;
varying vec3 world;
varying vec3 axis;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}
float weave(vec2 p) {
	vec2 cell = floor(p);
	vec2 r = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),r.x),
		mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),r.x), r.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 uv = axis.y > .65 ? world.xz : vec2(axis.x > .65 ? world.z : world.x, -world.y);
	vec2 p = uv / pitch;
	float grain = hash(floor(uv * 136.));
	float wear = weave(uv*2.9);
	vec3 c = tint.rgb;
	ROUGHNESS = .87;
	if (finish <= 3) {
		// Paper, nursery print, runner and patchwork. Mirror edges within each quadrant.
		vec2 origin = vec2(float(finish%2),float(finish/2)) * .5;
		vec2 q = finish == 3 ? UV : p;
		if (finish == 1) { q.y = (2.96-world.y) / 2.70; }
		vec2 sample_uv = origin + .004 + .492 * (1. - abs(mod(q,2.)-1.));
		c *= textureGrad(swatches,sample_uv,dFdx(q)*.492,dFdy(q)*.492).rgb;
	} else if (finish == 4) {
		// Quarter-sawn oak, staggered planks.
		float row = floor(p.y);
		vec2 boards = vec2(p.x*.158+hash(vec2(row))*3.,p.y);
		float f = p.y + .07*sin(p.x*2.5 + row) + wear*.06;
		float rings = sin(f*62.+sin(f*14.0)*3.);
		vec2 seam = min(fract(boards),1.-fract(boards));
		c *= (.71 + .35 * hash(floor(boards)) + .06*rings) * mix(.52,1.,smoothstep(.0,.023,min(seam.y,seam.x*6.)));
		ROUGHNESS = .53;
	} else if (finish == 5) {
		// Old inlaid kitchen vinyl and bathroom tile.
		vec2 d = min(fract(p),1.-fract(p));
		float joint = smoothstep(.003,.018,min(d.x,d.y));
		c *= mix(vec3(.47,.58,.55),vec3(1.),mod(floor(p.x)+floor(p.y),2.));
		if (d.x+d.y < .17 && pitch > .3) { c *= vec3(.45,.39,.26); }
		c = mix(vec3(.115,.083,.059),c,joint);
		ROUGHNESS = .46;
	} else if (finish == 6) {
		float a = fract(p.y);
		c *= .8+.25*a-.42*smoothstep(.90,1.,a);
	} else if (finish == 7) {
		vec2 b = vec2(.46*p.x+.5*mod(floor(p.y),2.),p.y);
		vec2 d = min(fract(b),1.-fract(b));
		c *= .61+.55*hash(floor(b));
		c = mix(vec3(.15,.107,.078),c,smoothstep(.025,.074,min(d.x*2.,d.y)));
	} else if (finish == 8) {
		c *= .72 + .29*grain + .18*weave(uv*18.);
	}
	ALBEDO = c * (.86 + .17*wear + .12*grain);
	SPECULAR = .22;
}
