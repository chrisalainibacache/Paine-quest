// Sombra redonda falsa bajo los personajes (como en PS1). Más barata que
// sombras reales y funciona en el renderer Compatibility.
// Con los pies (foot_shadow.gd) suma una sombra de contacto, corta y oscura, bajo cada suela: sin ella parecía que flotaban.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float opacity : hint_range(0.0, 1.0) = 0.55;
// Cada pie, en metros desde el centro de la sombra: talón (xy) y punta (zw). Y cuánto pisa cada uno (0 en el aire, 1 apoyado).
uniform vec4 left_foot = vec4(0.0);
uniform vec4 right_foot = vec4(0.0);
uniform vec2 press = vec2(0.0);
uniform vec2 size = vec2(0.9);
uniform float sole = 0.05;

float contact(vec2 p, vec4 foot, float on) {
    vec2 along = foot.zw - foot.xy;
    float t = clamp(dot(p - foot.xy, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
    return (1.0 - smoothstep(0.35, 2.3, distance(p, foot.xy + along * t) / sole)) * on;
}

void fragment() {
    float d = length(UV * 2.0 - 1.0);
    float body = (1.0 - smoothstep(0.35, 1.0, d)) * opacity * mix(1.0, 0.62, max(press.x, press.y));
    vec2 p = (UV - 0.5) * size;
    float feet = max(contact(p, left_foot, press.x), contact(p, right_foot, press.y)) * 0.85;
    ALBEDO = vec3(0.0);
    ALPHA = 1.0 - (1.0 - body) * (1.0 - feet);
}
