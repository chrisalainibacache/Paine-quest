// Sangre que se abre en la ropa alrededor de una herida. Va como `material_overlay` sobre el cuerpo; `wound` sigue al hueso (live_troupe.gd).
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec3 wound = vec3(0.0);
uniform float radius = 0.0;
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
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 away = world - wound;
    away.y *= away.y < 0.0 ? 0.55 : 1.0;   // chorrea hacia abajo
    float edge = (value_noise(UV * 60.0) - 0.5) * 0.07 + (value_noise(UV * 190.0) - 0.5) * 0.03;
    ALBEDO = vec3(0.13, 0.004, 0.003);
    ROUGHNESS = 0.3;
    SPECULAR = 0.5;
    ALPHA = smoothstep(0.0, 0.03, radius - length(away) + edge) * step(0.001, radius) * 0.9;
}
