shader_type spatial;
// Heridas de bala en un infectado (Z11), proyectadas en el material_overlay del cuerpo. Los Decal no se dibujan en el
// renderizador Compatibility (el del teléfono), así que cada herida es una caja en el espacio de la malla: los puntos de la
// superficie dentro de la caja que miran hacia el tirador se pintan con un agujero oscuro, un borde de sangre y un chorreado
// hacia abajo. Todo es procedural (sin texturas). Los datos los actualiza actors/enemies/infected_wounds.gd.
render_mode blend_mix, depth_draw_never, cull_back;

const int MAX_WOUNDS = 8;
uniform int count = 0;
uniform vec4 w_center[MAX_WOUNDS];  // xyz: centro (espacio de la malla), w: radio
uniform vec4 w_normal[MAX_WOUNDS];  // xyz: normal hacia el tirador, w: largo del chorreado (en radios)
uniform vec4 w_down[MAX_WOUNDS];    // xyz: hacia dónde cae la sangre, w: semilla 0..1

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
        // Borde de sangre irregular alrededor del agujero.
        float ang = atan(p.y, p.x);
        float rim_r = 1.0 + 0.22 * sin(ang * 5.0 + seed * 20.0) + 0.12 * sin(ang * 9.0 + seed * 7.0);
        float d = length(p);
        float rim = 1.0 - smoothstep(rim_r * 0.7, rim_r, d);
        float hole = 1.0 - smoothstep(0.28, 0.42, d);
        // Chorreado: una franja que baja desde el agujero y se adelgaza.
        float t = clamp(p.y / drip_len, 0.0, 1.0);
        float wobble = 0.06 * sin(p.y * 3.0 + seed * 12.0);
        float half_w = mix(0.2, 0.07, t);
        float drip = (1.0 - smoothstep(half_w * 0.6, half_w, abs(p.x + wobble)));
        drip *= step(0.0, p.y) * (1.0 - smoothstep(0.55, 1.0, t));
        float a_rim = rim * 0.8;
        float a_drip = drip * 0.85;
        float a = max(max(a_rim, a_drip), hole) * smoothstep(0.2, 0.5, facing);
        vec3 c = mix(vec3(0.34, 0.02, 0.02), vec3(0.2, 0.01, 0.01), clamp(p.y * 0.5 + 0.5, 0.0, 1.0));
        c = mix(c, vec3(0.02, 0.0, 0.0), hole);
        color = color * (1.0 - a) + c * a;
        alpha = alpha * (1.0 - a) + a;
        wet = max(wet, a);
    }
    ALBEDO = color / max(alpha, 0.001);
    ALPHA = alpha;
    ROUGHNESS = mix(0.8, 0.14, wet);
    SPECULAR = 0.5;
}
