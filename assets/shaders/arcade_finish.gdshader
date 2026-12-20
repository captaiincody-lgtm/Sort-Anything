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

// A lenticular print. Move the far layers further along the sightline. Clamp
// the offset near grazing angles so the view stays steady beside a cabinet.
vec3 skyline(vec2 wall, vec2 eye, float face) {
	vec2 p = floor((wall + eye * .84) * 105.) / 105.;
	float h = p.y;
	float x = p.x + face*24.;
	float horizon = smoothstep(2.75,4.76,h);
	vec3 sky = mix(vec3(1.,.19,.115),vec3(.105,.022,.32),horizon);
	sky = mix(sky,vec3(.008,.004,.065),smoothstep(3.94,5.56,h));
	sky += vec3(.028,.045,.22)*smoothstep(.08,.89,.5+.5*sin(1.89*h+.95*x));
	// Thin banks of illuminated, stepped clouds.
	for(int i=0;i<2;i++){
		float a = x*.91+float(i)*8.;
		float ridge = 3.71+float(i)*.62+.19*sin(a)+.09*sin(a*3.)+.044*sin(a*8.2);
		float cloud = (ridge-h)*12.;
		if(cloud>0. && cloud<2.8)
			sky += vec3(.31,.041,.097)*(1.-cloud*.32)*(.34+.66*step(.76,fract(cloud*1.85)));
	}
	vec2 stars=p*vec2(5.6,6.);
	float seed=hash(floor(stars));
	vec2 d=abs(fract(stars)-.5);
	float rays=min(d.x,d.y)*4.+max(d.x,d.y);
	if(seed>.53 && rays<.14+.22*step(.94,seed))
		sky+=vec3(.69,.88,1.)*(.72+.28*sin(seed*140.+TIME*1.84));
	// One distinct planet per side. Layer the nearer arc of ice in front.
	vec2 q = p - vec2(face>0.?-2.64:2.85,4.11);
	if(abs(face)>1.5) q.x += 30.;
	float r=length(q);
	sky+=vec3(.42,.048,.11)*exp(-abs(r-.79)*2.9);
	vec2 uv=rot(.32*face)*q;
	float ring=length(uv*vec2(1.,4.75));
	if(r<.956){
		float v = q.y+.04*sin(q.x*3.);
		vec3 globe = mix(vec3(.98,.02,.22),vec3(1.6,.82,.19),smoothstep(-.68,.76,v));
		if(face<0.) globe = mix(vec3(.58,.064,.72),vec3(.27,1.22,1.36),smoothstep(-.68,.83,v));
		globe *= .46+.54*smoothstep(-.94,.75,q.y-q.x*.55);
		if(v<.24 && fract(v*9.)<.15-.28*v) globe*=.19;
		sky=globe+.62*vec3(1.,.48,.54)*smoothstep(.88,.96,r);
	}
	if((r>.95 || uv.y<0.) && (abs(ring-1.39)<.075 || abs(ring-1.57)<.022 || abs(ring-1.21)<.013))
		sky=mix(vec3(.93,.38,.71),vec3(.61,1.,1.47),smoothstep(1.25,1.49,ring));
	vec2 moon=vec2(mod(x+3.58,7.16)-3.58,h-4.72);
	if (length(moon)<.275 && r>1.65){
		sky=length(moon-vec2(.117,.062))>.242 ? vec3(1.4,.78,.47) : vec3(.125,.044,.225);
	}
	float trail=mod(x-2.53*h-TIME*1.15,16.);
	if(trail<.05) sky+=vec3(.49,.46,.77)*smoothstep(4.,4.42,h)*(1.-smoothstep(4.42,5.24,h));

	// Four overlapping districts. Towers have setbacks, side faces, aerials,
	// lit service floors, and different window patterns at each distance.
	for(int i=0;i<4;i++){
		float layer=float(i);
		p=floor((wall+eye*(.58-.17*layer))*118.)/118.;
		h=p.y;
		float u=(p.x+face*17.)*(4.1-1.01*layer)+layer*9.1;
		float k=floor(u);
		float n=hash(vec2(k,layer+31.));
		float style=hash(vec2(k+81.,layer+18.));
		float roof=3.12+n*.90-layer*.37;
		float f=fract(u);
		float edge=abs(f-.5);
		float top=roof-.13*step(.35,edge)-.108*step(.23,edge)*step(.37,style);
		vec3 body=mix(vec3(.236,.065,.356),vec3(.009,.005,.041),smoothstep(-.6,2.8,layer));
		vec3 neon=mix(vec3(.055,.51,.92),vec3(1.,.105,.33),step(.49,style));
		if(n>.69 && h>roof && h<roof+.36 && abs(f-.5)<.027){
			sky=h>roof+.31 ? vec3(1.,.12,.12)*(.72+.28*sin(TIME*3.+k)):body;
		}
		if(h>top) continue;
		float right=step(.77,f);
		sky=body*(1.-right*.54);
		sky+=vec3(.14,.032,.092)*exp(-abs(h-2.7)*2.5)*(1.-layer*.28);
		if(top-h<.026) sky+=neon*.31;
		if (abs(f-.75)<.016 || (style>.77 && abs(f-.13)<.02)) sky+=neon*.32;
		if (edge>.45 || top-h<.074) continue;
		vec2 pane=vec2(f*(5.+layer*2.),(h-roof)*(16.-layer*2.35));
		vec2 tile=fract(pane);
		float lit=hash(floor(pane)+vec2(k*8.,k+layer));
		vec3 lamp=mix(neon,vec3(1.,.63,.29),step(.89,lit));
		if(style<.23 && tile.y>.78) sky+=neon*.29;
		else if(tile.y>.37 && tile.x>.32 && lit>.57)
			sky+=lamp*lit*(.36+layer*.13)*(1.-right*.55);
		if(n>.67 && abs(h-roof+.28)<.029) sky+=neon*.65;
	}
	// Midnight local, crossing the viaduct behind the physical relief.
	p=wall+eye*.06;
	float rail=p.y-2.42;
	if(rail>-.16 && rail<.02){
		sky=vec3(.013,.008,.049);
		if(abs(rail+.036)<.013) sky+=vec3(.37,.06,.16);
		if(abs(rail+.12)<.012) sky+=vec3(.06,.19,.33);
	}
	float line=mod(p.x*sign(face)-TIME*.86+face*4.,19.);
	if(line<3.82 && rail>.02 && rail<.24){
		float car=fract(line/.955);
		if(car>.035 && car<.98 && line>rail*.35 && line<3.83-rail*.42){
			sky=vec3(.064,.045,.176);
			if(rail>.094 && rail<.187 && fract(car*7.)>.23) sky=vec3(.99,.52,.22);
			if(rail<.055 || rail>.217) sky=vec3(.061,.71,.91);
		}
	}
	if(p.y<1.08) sky=mix(vec3(.012,.007,.038),vec3(.082,.027,.132),step(.63,fract((p.x+p.y)*2.3)));
	// Fine print raster and a soft shadow at the cornice.
	sky*=.962+.038*cos(wall.y*582.)*(1.-smoothstep(.002,.01,fwidth(wall.y)));
	return sky*mix(.54,.96,smoothstep(1.8,4.8,h))*(1.-.59*smoothstep(5.18,5.62,h));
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
		vec3 normal = mat3(INV_VIEW_MATRIX) * NORMAL;
		bool side = abs(normal.x) > .5;
		float face = side ? sign(wpos.x) : 2.*sign(wpos.z);
		vec3 ray = normalize(wpos-CAMERA_POSITION_WORLD);
		vec2 eye = vec2(side ? ray.z : -ray.x,ray.y);
		eye.x *= sign(face);
		vec2 wall = vec2((side ? wpos.z : -wpos.x)*sign(face),wpos.y);
		c=skyline(wall,eye,face);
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
