shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 shield_color : source_color = vec3(0.12, 0.82, 1.0);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
    float grid = abs(sin(UV.x * 48.0)) * abs(sin(UV.y * 24.0 + TIME * 0.8));
    ALBEDO = shield_color * (0.7 + fres * 2.4);
    ALPHA = clamp(fres * 0.42 + grid * 0.08, 0.0, 0.55);
}
