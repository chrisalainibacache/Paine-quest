// Pedazos de un derrumbe: foto de la piedra con sus propias coordenadas (giran con el pedazo) y polvo asentado en lo que mira hacia arriba.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_tex : source_color, filter_linear_mipmap, repeat_enable;   // el árido que asoma en lo roto
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float grain : hint_range(0.0, 1.0) = 0.6;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 dust_color : source_color = vec3(0.60, 0.57, 0.52);
uniform float dust : hint_range(0.0, 1.0) = 0.6;

varying vec3 up_and_shade;

void vertex() {
    vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
    // Cada pedazo con su tono; lo que mira al suelo queda más oscuro.
    float own = fract(sin(dot(MODEL_MATRIX[3].xz + vec2(float(INSTANCE_ID)), vec2(12.9898, 78.233))) * 43758.5453);
    up_and_shade = vec3(smoothstep(0.25, 0.95, n.y), 0.62 + 0.38 * smoothstep(-0.8, 0.5, n.y), 0.78 + 0.34 * own);
}

void fragment() {
    vec3 photo = texture(albedo_tex, UV).rgb;
    float light = dot(photo, vec3(0.3, 0.59, 0.11));
    // Manchas grandes para que ninguna cara quede pareja, y el árido chico encima.
    float patches = texture(grain_tex, UV * 0.23 + 0.37).g;
    float broken = texture(grain_tex, UV * 1.7).g;
    vec3 color = photo * tint * up_and_shade.z * mix(1.0, (0.45 + 1.6 * patches) * (0.55 + 2.1 * broken), grain);
    ALBEDO = mix(color, dust_color * (0.70 + 0.6 * light), dust * up_and_shade.x) * up_and_shade.y;
    NORMAL_MAP = mix(texture(normal_tex, UV).rgb, texture(grain_normal, UV * 1.7).rgb, grain * 0.7);
    NORMAL_MAP_DEPTH = 1.7;
    ROUGHNESS = 0.95;
    SPECULAR = 0.2;
}
