shader_type spatial;
uniform vec3 field : source_color;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q = p.xz;
	vec2 local = abs(q+vec2(0.,1.2));
	float edge = min(5.8-local.x,6.8-local.y);
	vec3 gold = vec3(.72,.38,.125);
	vec3 ink = vec3(.035,.008,.015);
	vec3 base = field;
	if(edge < .64) {base = vec3(.19,.018,.026);}
	if(edge < .095 || abs(edge-.605)<.042 || abs(edge-.78)<.017){base=gold;}
	if(edge > .19 && edge < .5){
		float s = 5.8-local.x<6.8-local.y ? local.y : local.x;
		float petal = abs(fract(s*2.5)-.5)+abs(edge-.345)*2.4;
		if(petal<.32){base = gold;}
		if(petal<.13){base = ink;}
	}
	vec2 cell = abs(fract(q/1.35)-.5);
	float motif = abs(cell.x+cell.y-.42);
	if(edge>.82 && (motif<.016 || length(cell)<.056 || abs(length(cell)-.25)<.012)) {
		base=mix(base,gold,.35);
	}
	float a = atan(local.y,local.x);
	float r = length(local);
	if(abs(r-2.88-.29*cos(16.*a))<.043 || abs(r-3.36)<.036 || abs(r-2.4)<.03){base=gold;}
	if(r<2.35){base=mix(vec3(.15,.016,.033),base,.29);}
	if(r<2.02 && r>1.94+.1*cos(24.*a)){base=gold;}
	ALBEDO = base * (.95+.045*sin(240.*p.z));
	ROUGHNESS=1.;
}
