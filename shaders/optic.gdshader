shader_type canvas_item;

uniform float radius = 0.335;
uniform float aspect = 1.7777;
uniform float softness = 0.006;
uniform float darkness : hint_range(0.0, 1.0) = 0.985;
uniform float tint_alpha : hint_range(0.0, 0.2) = 0.035;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float d = length(p);
	float mask = smoothstep(radius - softness, radius + softness, d);
	// faint greenish optical coating inside the glass
	float inner = 1.0 - smoothstep(radius - 0.06, radius + 0.005, d);
	vec3 tint = vec3(0.28, 0.55, 0.40) * tint_alpha * inner;
	COLOR = vec4(tint, mask * darkness);
}
