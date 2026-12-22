// Sangre que avanza por una superficie (el renderer Compatibility no tiene Decal). `progress` 0 a 1; el borde lo decide el ruido.
// `origin` es de dónde sale (en UV) y `run` cuánto más rápido corre hacia abajo de la cara (0 = se abre pareja, como un charco).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 origin = vec2(0.5);
uniform vec2 size_m = vec2(1.0, 1.0);
uniform float run : hint_range(0.0, 1.0) = 0.0;
uniform float reach_m = 0.5;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float depth_at(vec2 uv) {
    vec2 m = (uv - origin) * size_m;
    float pool = progress * reach_m - length(m * vec2(1.0, 1.0)) + (value_noise(uv * size_m * 9.0) - 0.5) * 0.16 + (value_noise(uv * size_m * 34.0) - 0.5) * 0.035;
    // Chorreras: hilos de ancho y velocidad distintos, con la punta redonda, que cuelgan de un borde mojado.
    float streak = 0.022 * smoothstep(0.0, 0.25, progress) * (0.6 + value_noise(vec2(m.x * 30.0, 5.0))) - uv.y * size_m.y;
    streak = mix(streak, -1.0, smoothstep(0.30, 0.42, abs(m.x)));
    float cell = floor(m.x / 0.052);
    for (float k = -1.0; k <= 1.0; k += 1.0) {
        float id = cell + k;
        float pick = hash(vec2(id, 7.3));
        float x0 = (id + 0.25 + 0.5 * hash(vec2(id, 1.7))) * 0.052;
        float reach = progress * reach_m * 1.9 * (0.25 + 1.3 * pick * pick) * (1.0 - smoothstep(0.18, 0.44, abs(x0)));
        float half_w = 0.0045 + 0.009 * hash(vec2(id, 4.1));
        float sway = (value_noise(vec2(uv.y * size_m.y * 14.0, id)) - 0.5) * 0.010;
        float below = max(uv.y * size_m.y - reach, 0.0);
        streak = max(streak, half_w - length(vec2(m.x - x0 - sway, below)));
    }
    return mix(pool, streak * 1.6, run);
}

void fragment() {
    float d = depth_at(UV);
    float wet = smoothstep(0.0, 0.012, d);
    float thick = smoothstep(0.0, 0.09, d);
    ALBEDO = mix(vec3(0.30, 0.008, 0.006), vec3(0.125, 0.003, 0.002), thick);
    float e = 0.004;
    vec2 slope = vec2(depth_at(UV + vec2(e, 0.0)) - d, depth_at(UV + vec2(0.0, e)) - d) / e;
    NORMAL_MAP = normalize(vec3(slope * -0.35 * (1.0 - thick), 1.0)) * 0.5 + 0.5;
    ROUGHNESS = 0.12;
    SPECULAR = 0.6;
    ALPHA = wet * 0.96 * step(0.001, progress);
}
