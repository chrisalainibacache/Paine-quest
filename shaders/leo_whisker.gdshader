shader_type spatial;
// Bigotes: cinta que siempre mira a la cámara. Nunca mide menos de un píxel (así no parpadea), pero lo
// que le falta de grosor real lo paga en transparencia: de lejos se desvanece en vez de verse gruesa.
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.86, 0.86, 0.84);
uniform float opacity : hint_range(0.0, 1.0) = 0.7;
uniform float half_width = 0.00028;

varying float coverage;

void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 along = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec3 across = cross(along, center);
	across = length(across) > 0.000001 ? normalize(across) : vec3(1.0, 0.0, 0.0);
	float real = half_width * (1.0 - 0.75 * UV.x);
	float half_pixel = -center.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float drawn = max(real, half_pixel);
	coverage = real / drawn;
	VERTEX = center + across * drawn * UV.y;
}

void fragment() {
	ALBEDO = tint;
	ALPHA = opacity * coverage * (1.0 - 0.5 * UV.x);
}
