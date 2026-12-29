// Lo que va mojando la sangre (levels/kit/live/blood_flood.gd). `mapa`: rojo, en qué segundo (de 0 a 12) llega a cada punto; verde, cuánta hay.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform float ahora = 0.0;
uniform vec2 escala = vec2(1.0);   // de las coordenadas de la malla a la imagen
uniform float encima = 0.0;        // metros que se despega de lo que tapa

void vertex() {
    VERTEX += NORMAL * encima;
    UV = escala.y == 1.0 ? UV : vec2(UV.x * escala.x, 1.0 - UV.y * escala.y);
}

void fragment() {
    vec4 q = texture(mapa, UV);
    float in_ = smoothstep(0.0, 0.07, ahora - q.r * 12.0) * step(q.r, 0.995);
    vec2 px = 1.6 / vec2(textureSize(mapa, 0));
    float dx = texture(mapa, UV + vec2(px.x, 0.0)).g - texture(mapa, UV - vec2(px.x, 0.0)).g;
    float dy = texture(mapa, UV + vec2(0.0, px.y)).g - texture(mapa, UV - vec2(0.0, px.y)).g;
    NORMAL = normalize(NORMAL - (dx * normalize(dFdx(VERTEX)) * sign(dFdx(UV.x)) + dy * normalize(dFdy(VERTEX)) * sign(dFdy(UV.y))) * 0.35);
    ALBEDO = mix(vec3(0.34, 0.008, 0.008), vec3(0.25, 0.004, 0.004), smoothstep(0.15, 0.9, q.g));   // la capa delgada es más roja
    ROUGHNESS = mix(0.32, 0.10, smoothstep(0.3, 0.9, q.g));
    SPECULAR = 0.55;
    ALPHA = in_ * mix(0.82, 0.97, smoothstep(0.1, 0.6, q.g));
}
