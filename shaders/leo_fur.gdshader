shader_type spatial;
render_mode cull_back;
// Pelaje base de Leo: gris atigrado suave con borde claro (rim) para que se despegue del fondo.
#include "res://shaders/leo_fur.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.52, 0.50, 0.48);
uniform vec3 stripe_color : source_color = vec3(0.24, 0.23, 0.23);
uniform vec3 belly_color : source_color = vec3(0.66, 0.64, 0.61);
uniform float stripe_amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 rim_color : source_color = vec3(0.85, 0.85, 0.88);
uniform float rim_power = 2.6;
uniform float rim_strength = 0.16;

varying vec3 rest_p;

void vertex() {
    rest_p = leo_rest_pos(UV, UV2);
}

void fragment() {
    vec3 p = rest_p;
    vec3 col = leo_fur_color(p, base_color, mix(base_color, stripe_color, stripe_amount), belly_color);
    ALBEDO = col;
    ROUGHNESS = 0.95;
    SPECULAR = 0.05;
    float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
    EMISSION = rim_color * f * rim_strength;
}
