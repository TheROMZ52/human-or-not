shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
void fragment() {
	vec2 cell = SCREEN_PIXEL_SIZE * 3.0;
	vec3 c = texture(screen_tex, (floor(SCREEN_UV / cell) + 0.5) * cell).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * vec3(0.82, 0.95, 1.12), 0.55);
	float n = fract(sin(dot(floor(SCREEN_UV / cell) + fract(TIME) * 61.0, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * 0.09;
	c = floor(c * 28.0 + n) / 28.0;
	c *= 1.0 - smoothstep(0.35, 0.85, distance(SCREEN_UV, vec2(0.5))) * 0.8;
	COLOR = vec4(c, 1.0);
}
