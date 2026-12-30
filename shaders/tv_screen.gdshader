// Pantalla de televisor de tubo: franja de aviso, líneas de barrido, una barra que baja y golpes breves de interferencia.
// Todo sale de TIME: no necesita script. Es barata (sin texturas) y va dentro de «Interactables», así se ve en vivo.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 base_color : source_color = vec3(0.03, 0.08, 0.26);
uniform vec3 band_color : source_color = vec3(0.62, 0.06, 0.05);

float hash(vec2 p) {
    p = fract(p * vec2(0.1031, 0.1030));
    p += dot(p, p.yx + 33.33);
    return fract((p.x + p.y) * p.x);
}

void fragment() {
    float t = mod(TIME, 60.0);
    vec3 c = mix(base_color, band_color, step(UV.y, 0.3) * step(0.06, UV.y));
    // Barra clara que baja despacio.
    float bar = fract(UV.y - t * 0.17);
    c *= 1.0 + 0.35 * smoothstep(0.12, 0.0, bar);
    // Interferencia: tres golpes cortos por ciclo de siete segundos.
    float cycle = mod(t, 7.0);
    float burst = step(cycle, 0.12) + step(abs(cycle - 0.35), 0.05) + step(abs(cycle - 4.2), 0.09);
    float grain = hash(floor(UV * vec2(96.0, 72.0)) + floor(t * 24.0) * 7.0);
    c = mix(c, vec3(grain * 0.8), clamp(burst * 0.75 + 0.07, 0.0, 1.0));
    // Líneas de barrido, parpadeo leve y bordes oscuros del tubo.
    c *= 0.86 + 0.14 * step(0.5, fract(UV.y * 60.0));
    c *= 0.95 + 0.05 * sin(t * 37.0);
    vec2 e = abs(UV - 0.5) * 2.0;
    c *= 1.0 - 0.55 * pow(max(e.x, e.y), 6.0);
    ALBEDO = c * 1.25;
}
