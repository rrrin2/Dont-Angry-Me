shader_type canvas_item;

// Recolours clothes only: pixels whose hue is near hue_center (and saturated enough).
uniform float hue_shift = 0.0;
uniform float hue_center = 0.92;
uniform float hue_width = 0.08;
uniform float min_sat = 0.4;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 col = COLOR;
	if (abs(hue_shift) > 0.001) {
		vec3 hsv = rgb2hsv(col.rgb);
		float dh = abs(hsv.x - hue_center);
		dh = min(dh, 1.0 - dh);
		float w = 1.0 - smoothstep(hue_width * 0.7, hue_width, dh);
		w *= smoothstep(min_sat * 0.8, min_sat, hsv.y);
		if (w > 0.0) {
			vec3 shifted = hsv2rgb(vec3(fract(hsv.x + hue_shift), hsv.y, hsv.z));
			col.rgb = mix(col.rgb, shifted, w);
		}
	}
	COLOR = col;
}
