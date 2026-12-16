shader_type spatial;
render_mode unshaded, cull_back;

// Opaque geometry writes actual sphere depth. The liquid pass above it supplies
// the dye and attenuation between the sphere and the visible fluid boundary.
uniform float inner_radius[17];
instance uniform float fill_fraction = 0.;
instance uniform float phase = 0.;
instance uniform vec2 slosh_tilt = vec2(0.);

float width_at(float y) {
	float k = clamp(y,0.,.9999)*16.;
	int j = int(k);
	// Inscribe the sphere paths even inside the flat faces of the hexagonal prism.
	return .84*mix(inner_radius[j],inner_radius[j+1],fract(k));
}

void vertex() {
	vec3 anchor = INSTANCE_CUSTOM.xyz;
	float size = INSTANCE_CUSTOM.w;
	float t = TIME + phase*3.;
	float age = fract(anchor.y + t*(.061 + .077*size));
	float radius = .013 + .034*size*size;
	// Keep the entire sphere inside the shoulders, even at a sudden narrowing.
	float width = min(width_at(age), min(width_at(age-radius),width_at(age+radius)));
	float turn = phase + .21*sin(t*1.24+anchor.y*31.);
	vec2 spin = vec2(cos(turn),sin(turn));
	vec2 axis = mat2(spin,vec2(-spin.y,spin.x))*anchor.xz;
	vec2 xz = axis*max(0.,width-radius);
	float damp = clamp(min(fill_fraction*4.5,(1.03-fill_fraction)*2.8),.18,1.);
	vec2 tilt = clamp(slosh_tilt,vec2(-.55),vec2(.55))*(.34*damp);
	float ceiling = min(.995,fill_fraction+dot(tilt,xz))-.01*(.35+length(slosh_tilt)*2.)*damp;
	float space = min(age,ceiling-age);
	float r = min(radius,.85*width)*smoothstep(0.,radius*1.8,space);
	// A gradual size fade before the whole batch is culled at shelf distance.
	float distance_in_spans = distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD)/length(MODEL_MATRIX[1].xyz);
	r *= 1.-smoothstep(6.+size*3.,13.,distance_in_spans);
	VERTEX = VERTEX*r + vec3(xz.x,age,xz.y) - anchor;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 world_n = mat3(INV_VIEW_MATRIX)*n;
	float facing = clamp(dot(n,VIEW),0.,1.);
	float edge = pow(1.-facing,1.55);
	vec3 key = normalize(mat3(VIEW_MATRIX)*vec3(-.48,.84,.37));
	float glint = pow(max(0.,dot(n,normalize(key+VIEW))),42.);
	float bounce = smoothstep(.12,.96,-world_n.y);
	vec3 reflected = mix(vec3(.018,.017,.055),vec3(.77,.93,1.),bounce*.62+edge*.82);
	ALBEDO = reflected + vec3(1.,.97,.89)*(glint*2.6 + .52*edge);
}
