shader_type spatial;
render_mode cull_back;
// Capa de pelo corto (shell): copia de la malla inflada a lo largo de la normal, con alfa
// recortado por un ruido de «pelos». Se encadena con next_pass (4 capas).
#include "res://shaders/leo_fur.gdshaderinc"

uniform float layer : hint_range(0.0, 1.0) = 0.25;
uniform float shell_length = 0.0055;
uniform vec3 base_color : source_color = vec3(0.52, 0.50, 0.48);
uniform vec3 stripe_color : source_color = vec3(0.24, 0.23, 0.23);
uniform vec3 belly_color : source_color = vec3(0.66, 0.64, 0.61);
uniform float stripe_amount : hint_range(0.0, 1.0) = 1.0;
uniform float density = 520.0;

varying vec3 rest_p;

float hash31(vec3 q) {
    q = fract(q * 0.1031);
    q += dot(q, q.zyx + 31.32);
    return fract((q.x + q.y) * q.z);
}

void vertex() {
    rest_p = leo_rest_pos(UV, UV2);
    VERTEX += NORMAL * shell_length * layer;
}

void fragment() {
    vec3 cell = floor(rest_p * density);
    float strand = hash31(cell);
    // Cada capa deja pasar solo los pelos más largos: más arriba, menos pelos.
    if (strand < layer * 0.92 + 0.06) {
        discard;
    }
    vec3 col = leo_fur_color(rest_p, base_color, mix(base_color, stripe_color, stripe_amount), belly_color);
    ALBEDO = col * (0.9 + 0.2 * layer);
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
}
