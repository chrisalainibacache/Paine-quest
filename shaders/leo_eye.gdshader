shader_type spatial;
render_mode cull_back;
// Ojo de gata: iris verde con pupila vertical que se dilata. Se dibuja sobre una esfera cuyo
// +Z local mira hacia adelante y +Y hacia arriba.
uniform float pupil_width : hint_range(0.04, 0.5) = 0.2;
uniform vec3 iris_inner : source_color = vec3(0.80, 0.95, 0.30);
uniform vec3 iris_outer : source_color = vec3(0.12, 0.45, 0.14);
uniform float glow = 0.55;

varying vec3 local_dir;

void vertex() {
    local_dir = normalize(VERTEX);
}

void fragment() {
    vec3 d = normalize(local_dir);
    vec2 q = d.xy / max(d.z + 0.55, 0.05);
    float r = length(q);
    float front = smoothstep(0.1, 0.35, d.z);
    float iris = (1.0 - smoothstep(0.62, 0.72, r)) * front;
    float slit = (q.x * q.x) / (pupil_width * pupil_width) + (q.y * q.y) / (0.58 * 0.58);
    float pupil = 1.0 - smoothstep(0.85, 1.05, slit);
    vec3 col = mix(iris_inner, iris_outer, smoothstep(0.1, 0.7, r));
    // Fibras radiales suaves.
    col *= 0.85 + 0.15 * sin(atan(q.y, q.x) * 14.0);
    col = mix(vec3(0.03, 0.03, 0.035), col, iris);
    col = mix(col, vec3(0.0), pupil * iris);
    // Brillo especular pequeño.
    float spark = 1.0 - smoothstep(0.05, 0.1, length(q - vec2(-0.2, 0.26)));
    ALBEDO = col;
    ROUGHNESS = 0.2;
    SPECULAR = 0.8;
    EMISSION = col * glow * iris * (1.0 - pupil) + vec3(spark) * 0.8 * front;
}
