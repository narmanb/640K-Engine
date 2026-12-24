shader_type spatial;
// One-pixel black outlines around everything in the 3D picture. It covers the
// whole screen and only darkens, so any material works underneath it.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength = 0.9;
uniform float reach = 14.0; // further away than this the lines grow fainter

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

// 1/z changes evenly across any flat surface, so its second difference is zero
// on a plane and jumps at an edge. That gives clean single-pixel lines.
float inv_z(ivec2 p, ivec2 size, mat4 ip) {
	float d = texelFetch(depth, clamp(p, ivec2(0), size - 1), 0).r;
	vec4 v = ip * vec4(0.0, 0.0, d * 2.0 - 1.0, 1.0);
	return max(1e-5, -v.w / v.z);
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy), size = ivec2(VIEWPORT_SIZE);
	float w = inv_z(p, size, INV_PROJECTION_MATRIX), ink = 0.0;
	for (int i = 0; i < 2; i++) {
		ivec2 d = i == 0 ? ivec2(1, 0) : ivec2(0, 1);
		float a = inv_z(p + d, size, INV_PROJECTION_MATRIX), b = inv_z(p - d, size, INV_PROJECTION_MATRIX);
		float lap = (a + b - 2.0 * w) / w;
		if (lap > 0.09) ink = max(ink, smoothstep(0.09, 0.2, lap) * exp(-max(0.0, 1.0 / max(a, b) - reach) * 0.08));
	}
	ALBEDO = vec3(0.0);
	ALPHA = ink * strength;
}
