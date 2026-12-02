shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 hologram_color : source_color = vec3(1.0, 0.62, 0.12);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.8);
    float scan = step(0.45, fract(FRAGCOORD.y * 0.14 - TIME * 2.5));
    ALBEDO = hologram_color * (1.1 + fres * 1.8);
    ALPHA = clamp(0.22 + fres * 0.55 + scan * 0.12, 0.0, 0.85);
}
