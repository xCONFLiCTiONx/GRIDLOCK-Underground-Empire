shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 shaft_color : source_color = vec4(0.32, 0.58, 0.92, 1.0);
uniform float opacity = 0.13;

void fragment() {
	float fresnel = pow(abs(dot(NORMAL, VIEW)), 1.8);
	float vfade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.08, UV.y);
	float shimmer = 0.88 + 0.12 * sin(UV.x * 12.0 + TIME * 0.4);
	ALBEDO = shaft_color.rgb * shimmer;
	ALPHA = fresnel * vfade * opacity;
}
