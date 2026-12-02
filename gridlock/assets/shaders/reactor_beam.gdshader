shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 beam_color : source_color = vec3(0.95, 0.16, 0.20);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
    float scan = sin(UV.y * 32.0 - TIME * 5.0) * 0.25 + 0.75;
    float fade = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.15, UV.y);
    ALBEDO = beam_color * (1.2 + fres * 2.2) * scan;
    ALPHA = clamp(fade * (0.28 + fres * 0.52), 0.0, 0.85);
}
