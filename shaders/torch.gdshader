shader_type canvas_item;

// Darkness with two torch-light holes (positions in 0..1 screen UV).
uniform vec2 l1 = vec2(0.3, 0.5);
uniform vec2 l2 = vec2(0.7, 0.5);
uniform float radius = 0.17;
uniform float aspect = 0.5625;

void fragment() {
	vec2 a = vec2(aspect, 1.0);
	float d1 = distance(UV * a, l1 * a);
	float d2 = distance(UV * a, l2 * a);
	float d = min(d1, d2);
	float alpha = smoothstep(radius * 0.55, radius, d);
	COLOR = vec4(0.0, 0.0, 0.03, alpha * 0.97);
}
