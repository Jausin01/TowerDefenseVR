shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno de tinta: a mesma malha, um pouco maior e do avesso.

uniform float width = 0.012;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = vec3(0.01, 0.008, 0.01);
}
