shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 primary_color : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 pulse_color : source_color = vec3(1.0, 0.18, 0.20);
uniform float speed = 1.6;
void fragment() {
    float wave = sin(UV.y * 24.0 - TIME * speed * 4.0) * 0.5 + 0.5;
    float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
    vec3 col = mix(primary_color, pulse_color, smoothstep(0.65, 0.98, wave));
    ALBEDO = col * (0.85 + wave * 1.65) * edge;
    ALPHA = 0.88 * edge;
}
