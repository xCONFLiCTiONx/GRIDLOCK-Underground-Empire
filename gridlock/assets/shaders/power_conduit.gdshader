shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 base_color : source_color = vec4(0.0, 0.72, 0.95, 1.0);
uniform vec4 pulse_color : source_color = vec4(0.55, 0.96, 1.0, 1.0);
uniform float speed = 1.6;
uniform float energy = 3.2;

void fragment() {
	float wave = sin((UV.x * 14.0) - (TIME * speed * 3.5)) * 0.5 + 0.5;
	float pulse = pow(wave, 3.0);
	float edge = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
	vec3 col = mix(base_color.rgb, pulse_color.rgb, pulse);
	ALBEDO = col * (0.45 + 0.55 * pulse) * edge * energy;
}
