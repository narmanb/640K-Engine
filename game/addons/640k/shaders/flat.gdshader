shader_type canvas_item;
// For lettering and menus: the nearest colour the video card has, with no dots.
render_mode unshaded;
uniform sampler2D table : filter_nearest, repeat_disable;
uniform sampler2D colors : filter_nearest, repeat_disable;
void fragment() {
	ivec3 q = ivec3(pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(1.0 / 1.5)) * 47.0 + 0.5);
	vec4 e = texelFetch(table, ivec2(q.r + q.g * 48, q.b), 0);
	COLOR.rgb = texelFetch(colors, ivec2(int((e.b > 0.5 ? e.g : e.r) * 255.0 + 0.5), 0), 0).rgb;
}
