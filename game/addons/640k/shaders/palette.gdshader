shader_type canvas_item;
// Turns the finished picture, 3D or 2D, into the colours the chosen video card
// has. In-between colours become a dot pattern of the two nearest ones.
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D table : filter_nearest, repeat_disable;
uniform sampler2D colors : filter_nearest, repeat_disable;
uniform float dither = 0.55;
uniform float fade = 1.0;
uniform float dim = 1.0;
uniform float bright = 1.0;
uniform vec3 tint_color = vec3(1.0, 0.0, 0.0);
uniform float tint = 0.0;
uniform vec3 shadow_color = vec3(0.22, 0.12, 0.42); // what the dark parts lean towards
uniform float shadow_amount = 0.0;

float bayer(ivec2 p) {
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[(p.y & 3) * 4 + (p.x & 3)]) + 0.5) / 16.0;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	vec3 col = texelFetch(screen, p, 0).rgb;
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, shadow_color * lum * 3.0, shadow_amount * (1.0 - smoothstep(0.0, 0.45, lum)));
	col = pow(max(col, vec3(0.0)), vec3(1.0 / bright));
	col = mix(col, tint_color, tint);
	col *= dim * floor(fade * 10.0 + 0.5) / 10.0;
	ivec3 q = ivec3(pow(clamp(col, 0.0, 1.0), vec3(1.0 / 1.5)) * 47.0 + 0.5);
	vec4 e = texelFetch(table, ivec2(q.r + q.g * 48, q.b), 0);
	float th = 0.5 + (bayer(p) - 0.5) * dither;
	COLOR = vec4(texelFetch(colors, ivec2(int((e.b > th ? e.g : e.r) * 255.0 + 0.5), 0), 0).rgb, 1.0);
}
