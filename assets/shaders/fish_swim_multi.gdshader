shader_type spatial;
render_mode cull_disabled;
#include "res://assets/shaders/reef.gdshaderinc"

void vertex() {
	polish = INSTANCE_CUSTOM.a;
	VERTEX = swim(VERTEX, UV, INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.g, INSTANCE_CUSTOM.b);
}
