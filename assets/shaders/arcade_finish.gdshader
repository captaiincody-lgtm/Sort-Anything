shader_type spatial;
render_mode cull_disabled;
// Arcade Prize Vault surfaces, all procedural (world-space so pieces tile seamlessly).
// finish 0: cosmic arcade carpet   1: skyline   2: starry ceiling   3: lacquered toss lane
uniform int finish = 0;
varying vec3 wpos;
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float sd_tri(vec2 p, float r){ const float k = 1.7320508; p.x = abs(p.x) - r; p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0; p.x -= clamp(p.x, -2.0 * r, 0.0); return -length(p) * sign(p.y); }
mat2 rot(float a){ float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

vec3 carpet(vec2 p){
	vec3 base = vec3(0.055, 0.035, 0.12);
	vec3 pal[5] = vec3[5](vec3(1.0, 0.25, 0.62), vec3(0.2, 0.85, 1.0), vec3(1.0, 0.85, 0.2), vec3(0.62, 0.38, 1.0), vec3(0.5, 1.0, 0.35));
	vec3 col = base;
	for (int layer = 0; layer < 2; layer++){
		float sc = layer == 0 ? 1.6 : 3.1;
		vec2 q = p * sc + float(layer) * 17.3;
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5;
		float h = hash(cell + float(layer) * 4.1);
		float h2 = hash(cell.yx + 9.2);
		vec2 o = (vec2(hash(cell + 1.3), hash(cell + 7.7)) - 0.5) * 0.4;
		vec2 g = rot(h2 * 6.283) * (f - o);
		vec3 c = pal[int(h * 5.0) % 5];
		float d = 1.0;
		if (h < 0.3) d = abs(length(g) - 0.18) - 0.035;                       // rings
		else if (h < 0.55) d = abs(sd_tri(g, 0.16)) - 0.03;                    // triangles
		else if (h < 0.8) d = abs(g.y - 0.08 * sin(g.x * 22.0)) - 0.03 + step(0.3, abs(g.x)); // squiggles
		else if (h < 0.92) d = length(g) - 0.06;                               // dots
		col = mix(col, c * 0.9, (1.0 - smoothstep(0.0, 0.02, d)) * (layer == 0 ? 1.0 : 0.7));
	}
	// fibre noise
	col *= 0.88 + 0.12 * hash(floor(p * 140.0));
	return col;
}

// Continuous LED skyline behind the machinery. Work in metres, snapped to a pixel grid.
vec3 skyline(vec2 p) {
	p=floor(p*56.)/56.;
	float h=p.y;
	float fade=smoothstep(2.95,5.56,h);
	vec3 sky=mix(vec3(.79,.042,.16),vec3(.058,.014,.22),smoothstep(2.91,4.18,h));
	sky=mix(sky,vec3(.006,.004,.04),fade);
	float cell=floor((p.x+5.2)/10.4);
	vec2 q=vec2(p.x-cell*10.4, h-3.95);
	float sun=length(q);
	sky+=vec3(.24,.022,.04)*max(1.0-sun*.53,0.);
	if(sun<.94 && (q.y>.19 || fract(q.y*8.)>.22-q.y*.24))
		sky=mix(vec3(1.,.02,.24),vec3(1.5,.68,.095),smoothstep(-.75,.8,q.y));
	vec2 stars = p*4.0;
	float seed=hash(floor(stars));
	vec2 d=abs(fract(stars)-.5);
	if (seed>.75 && min(d.x,d.y)<.047 && max(d.x,d.y)<.16*seed) sky+=vec3(.54,.76,1.)*(.73+.27*sin(seed*140.+TIME*2.));
	float streak = mod(p.x-1.95*p.y-TIME*1.42,12.);
	if (streak<.063 && h>4.41) sky+=vec3(.4,.34,.6)*(1.-smoothstep(4.41,5.31,h));
	for(int i=0;i<3;i++){
		float layer=float(i);
		float x=p.x*(3.45-layer*.82)+20.7*layer;
		float k=floor(x);
		float r=hash(vec2(k,layer+31.));
		float top=3.18+r*1.18-layer*.47;
		float u=fract(x);
		top-=step(.41,abs(u-.5))*.12;
		if (h<top+.41 && abs(u-.48)<.024 && r>.68) sky=h>top+.35? vec3(1.,.055,.14):vec3(.015,.008,.045);
		if(h>=top) continue;
		sky=mix(vec3(.128,.021,.245),vec3(.009,.006,.042),layer*.5);
		sky+=vec3(.036,.015,.069)*step(.83,u);
		if (top-h<.035) sky+=vec3(.21,.035,.17);
		vec2 windows=vec2(u*5.,p.y*9.);
		float w=hash(floor(windows)+k+layer);
		if (w>.63 && fract(windows.x)>.28 && fract(windows.y)>.48)
			sky+=mix(vec3(.108,.51,.89),vec3(.96,.145,.17),step(.5,r))*w;
	}
	if(h<1.08){
		sky=mix(vec3(.012,.007,.038),vec3(.082,.027,.132),step(.63,fract((p.x+h)*2.3)));
	}
	return sky*mix(.54,.93,smoothstep(1.8,4.8,h));
}

vec3 ceiling(vec2 p) {
	vec2 cell=p*3.6;
	float sparkle=hash(floor(cell));
	float dot_light=(1.-smoothstep(.017,.082,length(fract(cell)-.5)))*step(.71,sparkle);
	float r=length(p-vec2(0.,3.4));
	vec3 c=mix(vec3(.013,.006,.046),vec3(.072,.012,.138),.5+.5*cos(p.y*1.3));
	c+=vec3(.074,.022,.155)*max(0.,1.-abs(r-2.)*.68);
	c+=vec3(.28,.56,1.)*dot_light*(.8+.2*sin(sparkle*50.+TIME));
	return c;
}

vec3 lane(vec2 p){
	float x=abs(p.x);
	float step_x=fract(p.x*4.);
	float row=floor(p.x*4.);
	float a=p.y+hash(vec2(row,2.))*4.;
	float grain=sin(p.x*78.+.58*sin(a*3.)+1.21*cos(a*.82));
	vec3 floor_col=vec3(.114,.037,.156)*(.62+hash(vec2(row,floor(a*.4)))*.47+.064*grain);
	floor_col*=.68+.32*smoothstep(.0,.022,min(step_x,fract(a*.4)));
	vec3 light=mix(vec3(.95,.018,.214),vec3(.014,.62,.99),smoothstep(-2.,2.,p.x));
	float reflected=exp(-abs(x-2.73)*2.48)*.27+.11*exp(-x*3.)+.39*exp(-abs(x-3.64)*3.7);
	floor_col+=light*reflected*(.65+.27*grain);
	float track=abs(mod(p.x+1.35,2.7)-1.35);
	float arrow=abs(fract((p.y-track*.64)*.66)-.5);
	if(track<.37 && arrow<.042) floor_col+=mix(light,vec3(.64,.32,.85),.34)*.96;
	if(abs(x-1.35)<.014) floor_col+=light*.75;
	return floor_col;
}

void fragment(){
	vec3 c;
	float rough=.88;
	vec3 emission=vec3(0.);
	if(finish==0){
		c=carpet(wpos.xz)*.58;
		emission=c*.16;
	} else if(finish==1){
		c=skyline(vec2(wpos.x+wpos.z,wpos.y));
		emission=c*.83;
		c*=.19;
	} else if(finish==2){
		c=ceiling(wpos.xz);
		emission=c*.78;
	} else {
		c=lane(wpos.xz);
		rough=.31;
		emission=c*.55;
	}
	ALBEDO=c;
	ROUGHNESS=rough;
	EMISSION=emission;
}
