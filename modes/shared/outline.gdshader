shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;
// Contorno de tinta: a mesma malha, um pouco maior e do avesso.

uniform float width = 0.012;
// Recua o contorno para longe da câmera: sem isso ele fura as dobras rasas, como o nariz e a boca.
uniform float back = 0.03;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * width, 1.0)).xyz;
	VERTEX += normalize(VERTEX) * back * length(MODELVIEW_MATRIX[0].xyz);
}

void fragment() {
	ALBEDO = vec3(0.01, 0.008, 0.01);
}
