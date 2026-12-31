shader_type spatial;
// Heridas de bala en un infectado (Z11), proyectadas en el material_overlay del cuerpo. Los Decal no se dibujan en el
// renderizador Compatibility (el del teléfono), así que cada herida es una caja en el espacio de la malla: los puntos de la
// superficie dentro de la caja que miran hacia el tirador se pintan con un agujero rasgado, carne viva, la mancha que caló y unos hilos
// hacia abajo. Todo es procedural (sin texturas). Los datos los actualiza actors/enemies/infected_wounds.gd.
render_mode blend_mix, depth_draw_never, cull_back;

const int MAX_WOUNDS = 8;
uniform int count = 0;
uniform vec4 w_center[MAX_WOUNDS];  // xyz: centro (espacio de la malla), w: radio
uniform vec4 w_normal[MAX_WOUNDS];  // xyz: normal hacia el tirador, w: largo del chorreado (en radios)
uniform vec4 w_down[MAX_WOUNDS];    // xyz: hacia dónde cae la sangre, w: semilla 0..1

float hash(vec2 p) {
    p = fract(p * vec2(0.3183, 0.3679) + 0.1);
    p += dot(p, p + 19.19);
    return fract(p.x * p.y * 95.4);
}

float grain(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
    v_pos = VERTEX;
    v_normal = NORMAL;
}

void fragment() {
    vec3 n = normalize(v_normal);
    vec3 color = vec3(0.0);
    float alpha = 0.0;
    float wet = 0.0;
    for (int i = 0; i < MAX_WOUNDS; i++) {
        if (i >= count) {
            break;
        }
        vec3 normal = normalize(w_normal[i].xyz);
        float facing = dot(n, normal);
        if (facing < 0.2) {
            continue;
        }
        float r = w_center[i].w;
        vec3 disp = v_pos - w_center[i].xyz;
        if (abs(dot(disp, normal)) > r * 3.0) {
            continue;
        }
        vec3 down = normalize(w_down[i].xyz - normal * dot(w_down[i].xyz, normal));
        vec3 right = normalize(cross(normal, down));
        vec2 p = vec2(dot(disp, right), dot(disp, down)) / r;
        float seed = w_down[i].w;
        float drip_len = w_normal[i].w;
        float d = length(p);
        if (d > 2.0 && (abs(p.x) > 0.8 || p.y < 0.0)) {
            continue;
        }
        vec2 q = p + seed * 37.0;
        float coarse = grain(q * 2.6) - 0.5;
        float fine = grain(q * 8.0);
        // Agujero chico de borde rasgado, carne viva alrededor y la sangre que caló la ropa, sin forma pareja.
        float torn = d + coarse * 0.16 + (fine - 0.5) * 0.12;
        float hole = 1.0 - smoothstep(0.13, 0.20, torn);
        float flesh = 1.0 - smoothstep(0.26, 0.36, torn);
        float soaked = 1.0 - smoothstep(0.45, 0.95, d + coarse * 0.95 + (fine - 0.5) * 0.45);
        // Gotas que saltaron con el tiro.
        float drops = smoothstep(0.76, 0.84, grain(q * 6.5 + 11.0)) * (1.0 - smoothstep(0.9, 1.8, d));
        // Tres hilos que bajan, cada uno con su ancho y su largo.
        float drip = 0.0;
        for (int k = 0; k < 3; k++) {
            float own = hash(vec2(float(k) + 1.0, floor(seed * 97.0)));
            float t = p.y / (drip_len * (0.35 + 0.65 * own));
            float x = p.x - (float(k) - 1.0) * 0.27 - (own - 0.5) * 0.2 - (grain(vec2(p.y * 1.7, own * 50.0)) - 0.5) * 0.22;
            float half_w = mix(0.075, 0.03, clamp(t, 0.0, 1.0)) * (0.6 + 0.8 * own);
            drip = max(drip, (1.0 - smoothstep(half_w * 0.6, half_w, abs(x))) * step(0.0, p.y) * (1.0 - smoothstep(0.9, 1.0, t)));
        }
        float a = max(max(soaked * (0.55 + 0.35 * fine), drops * 0.8), max(drip * 0.88, flesh)) * smoothstep(0.2, 0.5, facing);
        vec3 c = mix(vec3(0.115, 0.010, 0.008), vec3(0.19, 0.016, 0.012), fine);
        c = mix(c, vec3(0.30, 0.045, 0.032) * (0.6 + 0.8 * fine), flesh);
        c = mix(c, vec3(0.012, 0.0, 0.0), hole);
        color = color * (1.0 - a) + c * a;
        alpha = alpha * (1.0 - a) + a;
        wet = max(wet, a);
    }
    ALBEDO = color / max(alpha, 0.001);
    ALPHA = alpha;
    ROUGHNESS = mix(0.9, 0.5, wet);
    SPECULAR = 0.3 * wet;
}
