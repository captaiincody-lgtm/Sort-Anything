shader_type spatial;
render_mode cull_disabled, depth_draw_always;

// Watertight 3D Multi-Layer Alchemist Potion Liquid with Visible Rippling Meniscus Top Surface!
//  - Front faces render smooth organic multi-layer potion fluid through the side glass (zero hard segments, zero top clipping!)
//  - Back faces (!FRONT_FACING) analytically ray-intersect the tilted sloshing top plane inside the bottle
//    to render a true flat/rippling 3D liquid surface cap with concentric fluid ripples, swirling sheen,
//    surface-tension meniscus micro-foam ring against the glass wall, and glossy wet Fresnel specular highlights!

uniform float fill_fraction : hint_range(0.0, 1.0) = 0.0;
uniform int layer_count = 0;
uniform int max_layers = 4;
uniform float y_min = 0.015;
uniform float y_max = 0.226;
uniform float glow_strength = 0.72;
uniform vec2 slosh_tilt = vec2(0.0, 0.0);
uniform float phase = 0.0;
uniform float wave_time = 0.0;

uniform vec4 col0 : source_color = vec4(0.95, 0.14, 0.28, 1.0);
uniform vec4 col1 : source_color = vec4(0.14, 0.88, 0.42, 1.0);
uniform vec4 col2 : source_color = vec4(0.18, 0.54, 1.00, 1.0);
uniform vec4 col3 : source_color = vec4(0.68, 0.24, 0.98, 1.0);
uniform vec4 col4 : source_color = vec4(1.00, 0.74, 0.14, 1.0);
uniform vec4 col5 : source_color = vec4(1.00, 0.22, 0.68, 1.0);

varying vec3 local_pos;
varying vec3 local_cam;

vec3 get_layer_col(int idx) {
	if (idx <= 0) return col0.rgb;
	if (idx == 1) return col1.rgb;
	if (idx == 2) return col2.rgb;
	if (idx == 3) return col3.rgb;
	if (idx == 4) return col4.rgb;
	return col5.rgb;
}

void vertex() {
	// The back faces carry the top surface. Keep the bottom just clear
	// of the opaque metal foot, or the foot shows through from above.
	VERTEX.y = max(VERTEX.y,y_min+.0003);
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
}

// Read the nearest solid surface (including the instanced spheres) before
// drawing the translucent dye. Keep the full dose color outside this bottle.
uniform sampler2D solid_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float inner_radius[17];

float bottle_radius(float height) {
	float k = clamp(height,0.,.9999)*16.;
	int j = int(k);
	return mix(inner_radius[j],inner_radius[j+1],fract(k));
}

void fragment() {
	if (layer_count <= 0 || fill_fraction <= 0.001) {
		discard;
	}
	vec3 boundary = local_pos;
	float t_anim = phase + TIME * 1.15 + wave_time * 0.45;
	float span = max(0.01, y_max - y_min);

	// Dampen slosh tilt near 0% and 100% fill so the tilted plane stays strictly inside the shoulder below the neck!
	float headroom_damp = clamp(min(fill_fraction * 4.5, (1.03 - fill_fraction) * 2.8), 0.18, 1.0);
	vec2 tilt = clamp(slosh_tilt, vec2(-0.55), vec2(0.55)) * (0.34 * headroom_damp);

	float base_fill = clamp(fill_fraction, .005, .995);
	float y_center = y_min + base_fill * span;

	// Subtle live wave ripple shared along the contact rim so front wall and top meniscus cap stitch watertight!
	float slosh_mag = length(slosh_tilt);
	float rim_wave = sin(t_anim * 4.4 + local_pos.x * 38.0 + local_pos.z * 34.0) * span * 0.010 * (0.35 + slosh_mag * 2.0) * headroom_damp;
	float plane_at_pos = y_center + tilt.x * local_pos.x + tilt.y * local_pos.z + rim_wave;

	if (local_pos.y > plane_at_pos) {
		discard;
	}

	DEPTH = FRAGCOORD.z;
	if (FRONT_FACING) {
		float norm_y = clamp((local_pos.y - y_min) / span, 0.0, 1.0);
		float surf_norm_y = clamp((plane_at_pos - y_min) / span, 0.01, 1.0);

		// All boundaries tilt with the moving surface. Preserve the original dose order.
		vec2 coord = local_pos.xz/span;
		float wave = .036*sin(t_anim*2.1+coord.x*11.-coord.y*8.);
		float f = clamp((norm_y-dot(tilt,coord))*float(max_layers)+wave,0.,float(layer_count)-.001);
		int idx = int(floor(f));
		vec3 ink = get_layer_col(idx);
		vec3 next = get_layer_col(min(idx+1,layer_count-1));
		float level = fract(f);
		ink = mix(ink,next,smoothstep(.91,1.,level));
		float seam = (1.-smoothstep(.0,.053,abs(level-.933)))*step(.04,distance(ink,next));
		float lip = 1.-smoothstep(.0,.023,surf_norm_y-norm_y);
		float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
		vec2 flow = vec2(coord.x+.45*coord.y,norm_y);
		float ribbon = sin(flow.y*22.+flow.x*9.+t_anim*1.5+sin(flow.x*11.-t_anim)*2.);
		float silk = smoothstep(.46,1.,ribbon)*.23;
		silk += .12*pow(.5+.5*cos(17.*coord.x+sin(6.*coord.y+t_anim)*1.8+t_anim),4.);
		float core = (.36+.29*level+.59*smoothstep(.32,.86,edge)+silk);
		vec3 dye = pow(max(ink,vec3(0.)),vec3(1.17));
		vec3 shine = mix(dye,vec3(1.),.5)*(lip*.62+seam*.28);
		ALBEDO = dye*.12;
		ROUGHNESS = .21;
		SPECULAR = .25;
		EMISSION = dye*(glow_strength+.27)*core+shine;
	} else {
		// !FRONT_FACING: Camera ray entered through the open top above the liquid and hit the inner back wall!
		// Analytically intersect the ray [local_cam -> local_pos] with the sloshing top liquid plane:
		float f_cam = local_cam.y - (y_center + tilt.x * local_cam.x + tilt.y * local_cam.z);
		float f_pos = local_pos.y - (y_center + tilt.x * local_pos.x + tilt.y * local_pos.z + rim_wave);
		if (f_cam <= 0.0005) {
			// Looking upward from underneath the liquid level: front face already covers the exterior!
			discard;
		}
		float hit_t = clamp(f_cam / max(0.0005, f_cam - f_pos), 0.0, 1.0);
		vec3 hit_p = mix(local_cam, local_pos, hit_t);
		// Correct the cap depth only where the ray crosses the surface
		// inside the vessel. Elsewhere the front wall must win the depth test.
		// The bubble paths use an inset profile. The meniscus reaches the full wall.
		float safe_radius = bottle_radius((hit_p.y-y_min)/span)*span;
		if (length(hit_p.xz) < safe_radius) {
			boundary = hit_p;
			vec4 clip = PROJECTION_MATRIX * vec4(VERTEX*hit_t,1.);
			float z = clip.z/clip.w;
			DEPTH = CLIP_SPACE_FAR < 0. ? z*.5+.5 : z;
		}

		// Top dose color
		vec3 top_col = get_layer_col(max(layer_count - 1, 0));

		// Realistic fluid surface effects on the 3D top cap:
		// 1) Concentric fluid ripples + gentle cross-wave interference
		float r = length(hit_p.xz);
		float ang = atan(hit_p.z, hit_p.x);
		float ring_wave = sin(r * 135.0 - t_anim * 4.8) * 0.5 + 0.5;
		float cross_wave = sin(hit_p.x * 85.0 + t_anim * 3.4) * cos(hit_p.z * 82.0 - t_anim * 3.1);
		// 2) Swirling alchemical surface eddy sheen
		float swirl = sin(ang * 3.0 + r * 72.0 - t_anim * 2.6) * 0.5 + 0.5;
		// 3) Capillary surface-tension meniscus ring & delicate micro-bubble rim hugging the glass wall (hit_t -> 1.0)
		float wall_rim = 1.-smoothstep(.0,.08,length(hit_p-local_pos)/span);
		float foam_dots = smoothstep(0.45, 0.95, sin(ang * 14.0 + t_anim * 1.8) * 0.5 + 0.5) * wall_rim;

		// Perturb surface normal in local space for realistic dancing light reflections on the fluid surface!
		float dr_dx = (hit_p.x / max(0.003, r)) * cos(r * 135.0 - t_anim * 4.8) * 0.14 + cos(hit_p.x * 85.0 + t_anim * 3.4) * 0.08;
		float dr_dz = (hit_p.z / max(0.003, r)) * cos(r * 135.0 - t_anim * 4.8) * 0.14 - sin(hit_p.z * 82.0 - t_anim * 3.1) * 0.08;
		vec3 n_local = normalize(vec3(-tilt.x - dr_dx, 1.0, -tilt.y - dr_dz));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n_local, 0.0)).xyz);

		float surf_fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
		float ripple_hi = pow(ring_wave, 4.0) * 0.10 + max(0.0, cross_wave) * 0.14 + swirl * 0.10;

		vec3 surf_col = mix(top_col * 1.08, vec3(1.0), ripple_hi + wall_rim * 0.34 + foam_dots * 0.26);
		ALBEDO = surf_col*.25;
		ROUGHNESS = 0.035;
		METALLIC = 0.06;
		SPECULAR = 0.42;
		vec3 wet = top_col * (glow_strength * .79 + ripple_hi * .75 + surf_fresnel * .45);
		EMISSION = wet
			+ vec3(.38) * (wall_rim + foam_dots*.65);
	}

	ALPHA = 1.;
	float depth = textureLod(solid_depth,SCREEN_UV,0.).r;
	if (depth > 0.) {
		vec3 ndc = vec3(SCREEN_UV*2.-1.,CLIP_SPACE_FAR < 0. ? depth*2.-1. : depth);
		vec4 view = INV_PROJECTION_MATRIX * vec4(ndc,1.);
		vec3 solid = mix(local_cam,local_pos,view.z/(view.w*VERTEX.z));
		float h = (solid.y-y_min)/span;
		float width = bottle_radius(h);
		float ceiling = base_fill+dot(tilt,solid.xz/span);
		if (h > 0. && h < ceiling && length(solid.xz) < width*span) {
			float path = length(solid-boundary)/span;
			ALPHA = 1.-.92*exp(-3.45*path);
		}
	}
}
