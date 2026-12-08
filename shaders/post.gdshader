shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.85;
uniform float grain_amount : hint_range(0.0, 0.2) = 0.030;
uniform float aberration : hint_range(0.0, 0.012) = 0.0016;
uniform float saturation : hint_range(0.0, 1.5) = 1.06;
uniform float contrast : hint_range(0.5, 1.5) = 1.04;
uniform float lift : hint_range(-0.1, 0.1) = 0.004;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.30, 0.12);
uniform float damage : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	vec2 off = c * aberration * (0.4 + dot(c, c) * 2.4);
	vec3 col;
	col.r = texture(screen_texture, uv + off).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - off).b;

	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);
	col = (col - 0.5) * contrast + 0.5 + lift;

	float vig = smoothstep(1.05, 0.22, length(c) * 1.34);
	col *= mix(1.0, vig, vignette_strength);

	float n = hash12(uv * vec2(1920.0, 1080.0) + fract(TIME) * 137.0) - 0.5;
	col += n * grain_amount;

	col += flash_color * flash_amount;
	col = mix(col, vec3(0.55, 0.02, 0.02), damage * 0.35);
	col *= 1.0 + damage * 0.15;

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
