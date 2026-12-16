shader_type spatial;
render_mode cull_disabled;
#include "res://assets/shaders/reef.gdshaderinc"

uniform float swim_phase = 0.0;
uniform float swim_amp = 0.036;
uniform float turn_bend = 0.0;
uniform float tint_shift = 0.0;

void vertex() {
	polish = tint_shift;
	VERTEX = swim(VERTEX, UV, swim_phase, swim_amp, turn_bend);
}
