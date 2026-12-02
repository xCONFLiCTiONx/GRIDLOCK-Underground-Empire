shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 hologram_color : source_color = vec4(0.08, 0.92, 0.56, 1.0);
uniform float scan_density = 28.0;
uniform float opacity = 0.62;

void fragment() {
	float scan = sin(UV.y * scan_density - TIME * 6.0) * 0.5 + 0.5;
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	float pulse = 0.78 + 0.22 * sin(TIME * 4.0);
	ALBEDO = hologram_color.rgb * (1.2 + 0.8 * fresnel) * pulse;
	ALPHA = clamp((0.28 + 0.45 * fresnel + 0.20 * scan) * opacity, 0.0, 0.9);
}
