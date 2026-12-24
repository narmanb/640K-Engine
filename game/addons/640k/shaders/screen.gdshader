shader_type canvas_item;
// Puts the 320x200 picture on the real screen at 4:3 with clean, even pixels.
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 src_res = vec2(320.0, 200.0);
uniform vec2 out_res = vec2(960.0, 720.0);
uniform float crt = 0.0;

vec3 sharp(vec2 uv) {
	vec2 px = uv * src_res, k = max(out_res / src_res, vec2(1.0));
	vec2 c = fract(px) - 0.5, flat_part = 0.5 - 0.5 / k;
	vec2 t = (c - clamp(c, -flat_part, flat_part)) * k + 0.5;
	return texture(src, (floor(px) + t) / src_res).rgb;
}
void fragment() {
	vec2 uv = UV;
	if (crt > 0.0) {
		vec2 c = uv * 2.0 - 1.0;
		c *= 1.0 + 0.018 * c.yx * c.yx;
		uv = c * 0.5 + 0.5;
	}
	vec3 col = sharp(uv);
	if (crt > 0.0) {
		float y = fract(uv.y * src_res.y);
		float line = 0.72 + 0.28 * smoothstep(0.0, 0.35, y) * smoothstep(1.0, 0.65, y);
		vec3 halo = texture(src, uv + vec2(1.2, 0.0) / src_res).rgb + texture(src, uv - vec2(1.2, 0.0) / src_res).rgb;
		col = col * line * 1.08 + halo * 0.07;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) col = vec3(0.0);
	}
	COLOR = vec4(col, 1.0);
}
