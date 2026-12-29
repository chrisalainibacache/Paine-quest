// Lo que va mojando la sangre (levels/kit/live/blood_flood.gd). `mapa`: rojo, en qué segundo (de 0 a 12) llega a cada punto; verde, cuánta hay.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform sampler2D charco : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;   // solo el piso: a cuántos metros (de 0 a 2) le queda cada punto al charco que entra
uniform float parte = 3.45;         // segundo en que el charco empieza a correr
uniform float ahora = 0.0;
uniform vec2 escala = vec2(1.0);   // de las coordenadas de la malla a la imagen
uniform float encima = 0.0;        // metros que se despega de lo que tapa

void vertex() {
    VERTEX += NORMAL * encima;
    UV = escala.y == 1.0 ? UV : vec2(UV.x * escala.x, 1.0 - UV.y * escala.y);
}

float charco_en(vec2 uv) {   // metros que el charco ya pasó de ese punto
    return 0.5 * pow(max(ahora - parte, 0.0) / 0.95, 0.5714) - texture(charco, uv).r * 2.0;
}

void fragment() {
    vec4 q = texture(mapa, UV);
    float in_ = smoothstep(0.0, 0.07, ahora - q.r * 12.0) * smoothstep(0.04, 0.34, q.g);
    vec2 px = 1.6 / vec2(textureSize(mapa, 0));
    float dx = texture(mapa, UV + vec2(px.x, 0.0)).g - texture(mapa, UV - vec2(px.x, 0.0)).g;
    float dy = texture(mapa, UV + vec2(0.0, px.y)).g - texture(mapa, UV - vec2(0.0, px.y)).g;
    float ya = charco_en(UV);
    float fino = fwidth(ya);   // visto a ras del piso, el borde cabía en menos de un punto de la pantalla y salía en escalones
    float lago = smoothstep(-fino, 0.016 + fino, ya);
    vec2 paso = 0.6 / vec2(textureSize(charco, 0));
    dx = mix(dx, 0.7 * (smoothstep(-0.004, 0.035, charco_en(UV + vec2(paso.x, 0.0))) - smoothstep(-0.004, 0.035, charco_en(UV - vec2(paso.x, 0.0)))), lago);
    dy = mix(dy, 0.7 * (smoothstep(-0.004, 0.035, charco_en(UV + vec2(0.0, paso.y))) - smoothstep(-0.004, 0.035, charco_en(UV - vec2(0.0, paso.y)))), lago);
    float g = max(q.g, lago * (0.55 + 0.45 * smoothstep(0.0, 0.16, charco_en(UV))));
    NORMAL = normalize(NORMAL - (dx * normalize(dFdx(VERTEX)) * sign(dFdx(UV.x)) + dy * normalize(dFdy(VERTEX)) * sign(dFdy(UV.y))) * 0.35);
    ALBEDO = mix(vec3(0.42, 0.012, 0.011), vec3(0.29, 0.005, 0.005), smoothstep(0.25, 0.9, g));   // la capa delgada es más roja
    ROUGHNESS = mix(0.32, 0.10, smoothstep(0.3, 0.9, g));
    SPECULAR = 0.55;
    EMISSION = ALBEDO * 0.035;   // con luz azul el rojo se iba a negro
    ALPHA = max(in_, lago) * mix(0.80, 0.97, smoothstep(0.2, 0.7, g));
}
