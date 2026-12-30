// Sangre que empapa la ropa de abajo hacia arriba. Va como `material_overlay` sobre el cuerpo; `level_y` es la altura del mundo a la que llega.
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform float level_y = 0.0;
uniform vec3 center = vec3(0.0);
// Del cuerpo como está ahora a como estaba de pie: así la mancha se queda en la ropa cuando cae.
uniform mat4 upright = mat4(1.0);
varying vec3 world;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    world = (upright * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = vec2(world.z * 1.3 + world.x, world.y * 0.7);
    float edge = (value_noise(p * 11.0) - 0.5) * 0.17 + (value_noise(p * 37.0) - 0.5) * 0.05;
    float side = smoothstep(0.30, 0.16, abs(world.z - center.z));
    float wet = smoothstep(0.0, 0.05, level_y - world.y + edge) * side;
    ALBEDO = vec3(0.13, 0.004, 0.003);
    ROUGHNESS = 0.32;
    SPECULAR = 0.5;
    ALPHA = wet * 0.86;
}
