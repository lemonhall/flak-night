shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 beam_color : source_color = vec4(0.62, 0.74, 1.0, 0.10);
uniform float falloff = 2.2;

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	float core = pow(1.0 - v, falloff);
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * core * smoothstep(0.0, 0.7, ndv);
}
