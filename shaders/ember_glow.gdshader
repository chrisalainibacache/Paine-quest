// Brasa del vientre de Skull: mancha aditiva que siempre mira a la cámara.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 1.0;

void vertex() {
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
    float g = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
    ALBEDO = vec3(1.0, 0.40, 0.12) * (g * g * 0.12 + pow(g, 5.0) * 0.12) * strength;
}
