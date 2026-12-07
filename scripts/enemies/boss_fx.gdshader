shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rage_tint : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float rage : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float outline_size : hint_range(0.0, 4.0) = 1.0;
uniform float pulse_speed = 3.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_size;
	float n = texture(TEXTURE, UV + vec2(px.x, 0.0)).a
			+ texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, px.y)).a
			+ texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	float edge = step(0.01, n) * (1.0 - step(0.01, c.a));
	vec3 col = mix(c.rgb, c.rgb * rage_tint.rgb * 1.3, rage * 0.6);
	col += rage_tint.rgb * rage * 0.15 * (0.5 + 0.5 * sin(TIME * pulse_speed));
	col = mix(col, flash_color.rgb, flash);
	COLOR = vec4(col, c.a);
	if (edge > 0.0 && rage > 0.0) {
		COLOR = vec4(outline_color.rgb, outline_color.a * rage);
	}
}
