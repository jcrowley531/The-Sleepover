shader_type canvas_item;
// The picture itself: grain, dark corners, colour fringes and faded colour. fear (0..1) closes in as Dad gets near.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float fear = 0.0;
uniform float red = 0.0;
uniform float grain = 0.055;
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	float r = dot(c, c);
	vec2 uv = SCREEN_UV + c * r * (-0.05 - fear * 0.05 * (0.7 + 0.3 * sin(TIME * 5.0)));
	vec2 split = c * r * (0.006 + fear * 0.022);
	vec3 col = vec3(texture(screen, uv + split).r, texture(screen, uv).g, texture(screen, uv - split).b);
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, 0.72 - fear * 0.25);
	col = mix(col, col * vec3(0.9, 1.0, 1.04), 0.6);
	float n = hash(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 1.5) + fract(TIME * 7.0) * 311.0) - 0.5;
	col += n * (grain + fear * 0.05) * (1.0 - l * 0.6);
	col *= 1.0 - smoothstep(0.1 - fear * 0.05, 0.7 - fear * 0.25, r) * 0.7;
	col = mix(col, vec3(l * 0.9, 0.0, 0.0), red);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
