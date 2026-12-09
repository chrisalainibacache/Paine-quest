shader_type spatial;
// Sangre y heridas proyectadas sobre un cadáver (material_overlay del cuerpo). Los Decal no existen en el renderizador
// Compatibility (el del teléfono), así que esto hace lo mismo a mano: cada herida es una caja en el espacio de la malla;
// los puntos de la superficie que caen dentro de la caja y miran hacia su cara se pintan con la celda del atlas.
// Los datos los arma actors/enemies/corpse_pose.gd.
render_mode blend_mix, depth_draw_never, cull_back;

const int MAX_STAMPS = 16;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform int count = 0;
uniform vec4 d_center[MAX_STAMPS];  // xyz: centro (espacio de la malla), w: tamaño
uniform vec4 d_normal[MAX_STAMPS];  // xyz: normal de la cara, w: celda del atlas (0..7)
uniform vec4 d_down[MAX_STAMPS];    // xyz: hacia dónde «cae» la imagen, w: fuerza

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
    v_pos = VERTEX;
    v_normal = NORMAL;
}

void fragment() {
    vec3 n = normalize(v_normal);
    vec3 premult = vec3(0.0);
    float alpha = 0.0;
    float wet = 0.0;
    for (int i = 0; i < MAX_STAMPS; i++) {
        if (i >= count) {
            break;
        }
        vec3 normal = normalize(d_normal[i].xyz);
        float facing = dot(n, normal);
        if (facing < 0.15) {
            continue;
        }
        float size = d_center[i].w;
        vec3 disp = v_pos - d_center[i].xyz;
        if (abs(dot(disp, normal)) > size * 0.9) {
            continue;
        }
        vec3 down = normalize(d_down[i].xyz - normal * dot(d_down[i].xyz, normal));
        vec3 right = normalize(cross(normal, down));
        vec2 p = vec2(dot(disp, right), dot(disp, down)) / size + 0.5;
        if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
            continue;
        }
        float cell = d_normal[i].w;
        vec2 origin = vec2(mod(cell, 4.0), floor(cell / 4.0));
        vec2 uv = (origin + clamp(p, vec2(0.004), vec2(0.996))) / vec2(4.0, 2.0);
        vec4 s = textureLod(atlas, uv, 0.0);
        // Borde suave: la herida no termina en un cuadrado.
        vec2 edge = min(p, 1.0 - p);
        float fade = smoothstep(0.0, 0.12, min(edge.x, edge.y));
        float a = s.a * d_down[i].w * smoothstep(0.15, 0.5, facing) * fade;
        premult = premult * (1.0 - a) + s.rgb * a;
        alpha = alpha * (1.0 - a) + a;
        wet = max(wet, a);
    }
    ALBEDO = premult / max(alpha, 0.001);
    ALPHA = alpha;
    ROUGHNESS = mix(0.8, 0.14, wet);
    SPECULAR = 0.55;
}
