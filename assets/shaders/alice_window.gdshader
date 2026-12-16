shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D skyline : source_color, filter_nearest, repeat_disable;
uniform sampler2D village : source_color, filter_nearest, repeat_disable;
uniform sampler2D trees : source_color, filter_nearest, repeat_disable;

float hash(vec2 cell) {
	return fract(sin(dot(cell,vec2(43.11,71.93)))*4095.21);
}

// Project each plane through the glass. Distant hills move most relative to the frame.
vec2 layer(vec2 uv, vec2 slope, float depth) {
	return clamp((uv-.5)*.81+.5+slope*depth, vec2(.004), vec2(.996));
}

float shower(vec2 p, vec2 density, float speed, float tail) {
	vec2 grid = (p+vec2(p.y*.11,0.))*density;
	grid.y -= TIME*speed + hash(vec2(floor(grid.x),speed))*12.;
	float n = hash(floor(grid));
	vec2 d = fract(grid);
	return step(.68,n)*step(abs(d.x-.2-.63*n),.103)*(1.-smoothstep(.0,tail,d.y));
}

void fragment() {
	vec2 uv = floor(UV*vec2(288.,360.))/vec2(288.,360.);
	vec3 eye = (inverse(MODEL_MATRIX)*INV_VIEW_MATRIX[3]).xyz;
	vec2 ray = (uv-.5)*vec2(1.76,2.25)-eye.xy*vec2(1.,-1.);
	vec2 slope = ray/sqrt(dot(ray,ray)+eye.z*eye.z);
	vec2 far = layer(uv,slope,.24);
	vec2 mid = layer(uv,slope,.143);
	vec2 near = layer(uv,slope,.062);
	vec3 col = texture(skyline,far).rgb;
	vec3 town = texture(village,mid).rgb;
	vec3 pine = texture(trees,clamp((near-.5)*vec2(1.18,1.)+vec2(.5,.018+.5),vec2(.003),vec2(.997))).rgb;
	if (town.b>.002) col = town+vec3(.006,.009,.022);
	col += vec3(.3,.52,1.)*shower(mid,vec2(94.,9.),2.6,.15)*.25;
	if (pine.b>.002) col = pine;
	col += vec3(.45,.7,1.)*(.39*shower(near,vec2(62.,5.),3.7,.17)+.54*shower(uv,vec2(36.,3.),4.2,.19));
	// Beads on the pane sit still between runs, independent of the rain beyond.
	vec2 cell = uv*vec2(27.,18.);
	float seed = hash(floor(cell));
	float phase = fract(TIME*.19+seed*4.);
	vec2 drop = (fract(cell)-vec2(.15+.7*seed,.19+.66*pow(phase,5.)))*vec2(1.,1.65);
	float bead = (1.-smoothstep(.065,.095,length(drop)))*step(.56,seed);
	col = mix(col, col*.47+vec3(.22,.36,.53)*smoothstep(.0,.063,drop.y),bead);
	ALBEDO = col*1.14;
}
