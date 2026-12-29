// Gotas e hilos de sangre en el aire (levels/kit/live/blood_flood.gd). Cada una sabe desde dónde, cuándo y con qué velocidad sale: aquí se calcula
// dónde va. Se estiran hacia donde van, así que las que salen seguidas se ven como un chorro.
shader_type spatial;
render_mode skip_vertex_transform, cull_back;

uniform float ahora = 0.0;

void vertex() {
    float t = ahora - INSTANCE_CUSTOM.x;
    vec3 v0 = MODEL_MATRIX[0].xyz;
    vec3 at = MODEL_MATRIX[3].xyz + v0 * t + vec3(0.0, -4.9 * t * t, 0.0);
    vec3 going = v0 + vec3(0.0, -9.8 * t, 0.0);
    float speed = length(going);
    vec3 y = going / max(speed, 0.001);
    vec3 x = normalize(cross(y, abs(y.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
    vec3 z = cross(x, y);
    float on = step(0.0, t) * step(t, INSTANCE_CUSTOM.z);
    float r = INSTANCE_CUSTOM.y * on * smoothstep(0.35, 1.1, distance(at, CAMERA_POSITION_WORLD));   // las que pasan pegadas a la cámara no la tapan
    float seed = INSTANCE_CUSTOM.w * 6.283;   // cada hilo con sus nudos y su curva: ninguna es un huevo
    float taper = (1.0 - 0.5 * clamp(-VERTEX.y, 0.0, 1.0)) * (0.72 + 0.38 * sin(VERTEX.y * 5.0 + seed));
    vec2 sway = vec2(sin(VERTEX.y * 2.6 + seed), cos(VERTEX.y * 2.1 + seed * 1.7)) * 0.75;
    vec3 local = x * (VERTEX.x * taper + sway.x) * r + y * VERTEX.y * (r + speed * 0.0075 * on) + z * (VERTEX.z * taper + sway.y) * r;
    VERTEX = (VIEW_MATRIX * vec4(at + local, 1.0)).xyz;
    NORMAL = normalize((VIEW_MATRIX * vec4(x * NORMAL.x + y * NORMAL.y * 0.3 + z * NORMAL.z, 0.0)).xyz);
}

void fragment() {
    float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
    ALBEDO = mix(vec3(0.27, 0.005, 0.005), vec3(0.50, 0.015, 0.012), rim);   // en el borde es más delgada y deja pasar la luz
    ROUGHNESS = 0.18;
    SPECULAR = 0.6;
    BACKLIGHT = vec3(0.16, 0.005, 0.004);
}
