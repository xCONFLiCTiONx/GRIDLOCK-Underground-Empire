shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(0.0, 0.84, 1.0, 1.0);
uniform float intensity = 2.4;
uniform float speed = 1.2;

void fragment() {
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float vertical_fade = smoothstep(0.0, 0.15, UV.y) * smoothstep(1.0, 0.12, UV.y);
	float rings = sin(UV.y * 28.0 - TIME * speed * 5.0) * 0.5 + 0.5;
	float core = 0.55 + 0.45 * pow(rings, 2.0);
	float alpha = (1.0 - fresnel * 0.65) * vertical_fade * 0.42;
	ALBEDO = beam_color.rgb * intensity * core;
	ALPHA = clamp(alpha, 0.0, 0.85);
}
