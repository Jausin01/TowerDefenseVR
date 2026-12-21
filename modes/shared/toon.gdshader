shader_type spatial;
render_mode cull_back;
// A pintura já traz sombra e tinta; a luz do jogo só separa o lado claro do escuro.

uniform sampler2D paint : source_color, filter_linear_mipmap;

void fragment() {
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = step(0.12, dot(NORMAL, LIGHT) * ATTENUATION);
	DIFFUSE_LIGHT += mix(0.4, 1.0, lit) * LIGHT_COLOR / PI;
}
