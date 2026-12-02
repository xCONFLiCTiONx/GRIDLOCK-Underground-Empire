shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 shaft_color : source_color = vec3(0.75, 0.82, 0.98);
void fragment() {
    float fres = pow(abs(dot(NORMAL, VIEW)), 1.8);
    float vfade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.18, UV.y);
    float shimmer = sin(TIME * 0.6 + UV.x * 10.0) * 0.12 + 0.88;
    ALBEDO = shaft_color * 0.55 * shimmer;
    ALPHA = clamp(fres * vfade * 0.16, 0.0, 0.24);
}
