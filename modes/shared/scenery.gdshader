shader_type spatial;
render_mode cull_back;
// Peças do cenário: a pintura única, a sombra guardada na cor do vértice e janelas acesas onde o alfa é 0.

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
// Mais escuro que os personagens, para eles se destacarem.
uniform float dim = 0.72;

void fragment() {
	// A normal da malha é a do contorno; a luz usa a da face.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(face, VIEW) < 0.0 ? -face : face;
	vec3 color = texture(paint, UV).rgb;
	color = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 0.8);
	float glow = 1.0 - COLOR.a;
	ALBEDO = color * COLOR.rgb * dim * (1.0 - glow);
	EMISSION = texture(paint, UV).rgb * glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = step(0.05, facing * ATTENUATION);
	DIFFUSE_LIGHT += mix(0.28, mix(0.75, 1.0, step(0.55, facing)), lit) * LIGHT_COLOR / PI;
}
