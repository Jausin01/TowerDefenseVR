shader_type spatial;
render_mode cull_back;
// Chão da cidade: terra, rua de pedra e lajes de construção, com borda de tinta torta.
// `field` guarda, em cada ponto, a distância até a rua (R) e até as lajes (G) e a luz das tochas (B).

uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D slab : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec4 field_rect; // x, z, largura, profundidade
const float TILE = 8.0; // casas por repetição

varying vec2 cell;

void vertex() {
	cell = VERTEX.xz;
}

void fragment() {
	vec3 f = texture(field, (cell - field_rect.xy) / field_rect.zw).rgb;
	vec2 uv = cell / TILE;
	vec3 color = texture(earth, uv).rgb;
	vec3 stones = texture(road, uv).rgb;
	vec3 floor_color = texture(slab, uv).rgb * vec3(0.92, 0.84, 0.78);
	float rough = (stones.g - 0.12) * 0.9;
	// Terra pisada junto da rua.
	color = mix(color, vec3(0.045, 0.036, 0.028), smoothstep(0.75, 0.15, f.r - rough) * 0.6);
	float street = f.r + rough;
	color = mix(vec3(0.004, 0.003, 0.004), color, smoothstep(0.02, 0.09, street));
	color = mix(stones * 0.95, color, smoothstep(-0.03, 0.03, street));
	// Lajes: meio-fio claro com tinta dos dois lados.
	color = mix(vec3(0.004, 0.003, 0.004), color, smoothstep(0.13, 0.18, f.g));
	color = mix(vec3(0.15, 0.13, 0.11) * (0.55 + floor_color.g * 5.0), color, smoothstep(0.07, 0.1, f.g));
	color = mix(vec3(0.004, 0.003, 0.004), color, smoothstep(-0.05, -0.01, f.g));
	color = mix(floor_color, color, smoothstep(-0.09, -0.06, f.g));
	ALBEDO = color * 0.85;
	EMISSION = color * vec3(1.0, 0.45, 0.14) * f.b * 1.3;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += mix(0.3, 1.0, step(0.5, ATTENUATION)) * max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR / PI;
}
