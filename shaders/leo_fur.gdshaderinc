// Atigrado de Leo (compartido por el pelaje base y las capas de pelo).
// La posición de reposo del vértice viene en UV (x, y) y UV2 (z): el skinning mueve VERTEX,
// pero las rayas deben quedarse pegadas al cuerpo.
vec3 leo_rest_pos(vec2 uv, vec2 uv2) {
    return vec3(uv.x, uv.y, uv2.x);
}

// 0 = sin raya, 1 = raya. Rayas en el lomo, anillos en patas y cola, líneas en la frente.
float leo_stripes(vec3 p) {
    float freq = mix(95.0, 130.0, smoothstep(0.17, 0.27, p.x));
    float wobble = 1.6 * sin(p.z * 23.0 + p.y * 13.0) + 0.9 * sin(p.y * 37.0 + p.x * 9.0);
    float body = sin(p.x * freq + wobble);
    float legs = sin(p.z * 120.0 + 1.5 * sin(p.x * 31.0));
    float legness = smoothstep(0.19, 0.11, p.z);
    float s = mix(body, legs, legness);
    float mask = smoothstep(0.35, 0.8, s);
    // Las rayas se desvanecen hacia el vientre.
    return mask * smoothstep(0.08, 0.22, p.z);
}

vec3 leo_fur_color(vec3 p, vec3 base, vec3 stripe, vec3 belly) {
    vec3 c = mix(base, stripe, leo_stripes(p) * 0.85);
    // Lomo algo más oscuro, vientre más claro.
    c *= mix(1.1, 0.82, smoothstep(0.2, 0.4, p.z));
    return mix(belly, c, smoothstep(0.06, 0.16, p.z));
}
