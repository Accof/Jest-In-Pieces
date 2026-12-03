// Reusable wood detail (Witzkrieg material milestone, 2 Dec 2026).
//
// A tiling wood scan applied in an object's own metres, along its grain, on
// top of whatever the material's own textures say. The material's textures
// keep the colour, weathering and large shapes; this adds what a stretched or
// soft texture cannot hold close up: fine grain, small cracks, fibres,
// scratches, relief and roughness variation.
//
//   grain     along the longest axis of the scaled mesh (`wd_mesh_size` x the
//             instance scale): a board's length, a slat's length; inside
//             `wd_posts` (model-x ranges, a wall's vertical supports) it runs
//             up. One planar sample on the face's dominant axis: three texture
//             reads, not nine (no blended triplanar)
//   normal    returned as a model-space tilt; the material adds it to its own
//             normal-mapped normal (a blend, not a replacement)
//   distance  the fine detail fades out between `wd_fade_start` and
//             `wd_fade_end` metres: past that the texture's own mips carry it
//             and the detail would only shimmer
//
// The textures are shared by every material that includes this: the trench's
// rough_wood scan (art/trench/pbr/rough_wood, Poly Haven, CC0): albedo, GL
// normal, ARD (R ao, G roughness, B height). Its grain runs along the image's V.

uniform sampler2D wd_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wd_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wd_ard : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wd_tile = 1.0;                  // metres per repeat
uniform float wd_albedo_strength : hint_range(0.0, 1.0) = 0.8;
uniform float wd_normal_strength : hint_range(0.0, 3.0) = 1.2;
uniform float wd_rough_strength : hint_range(0.0, 1.5) = 0.6;
uniform float wd_ao_strength : hint_range(0.0, 1.0) = 0.5;
uniform float wd_lum_mean = 0.133;            // the scan's mean linear luminance (measured)
uniform float wd_fade_start = 7.0;
uniform float wd_fade_end = 18.0;
uniform vec3 wd_mesh_size = vec3(1.0);        // the mesh's extents in its own units
uniform vec2 wd_posts[6];
uniform int wd_post_count = 0;

vec3 wd_axis(int i) {
	return i == 0 ? vec3(1.0, 0.0, 0.0) : (i == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
}

int wd_max_axis(vec3 v) {
	return (v.x >= v.y && v.x >= v.z) ? 0 : (v.y >= v.z ? 1 : 2);
}

// mpos, mnrm: model-space position and normal; mscale: the instance's scale
// per model axis; dist: metres from the camera.
// Out: alb_k (multiply the albedo), tilt (model-space normal tilt, already
// strength- and distance-scaled), rough_d (add to roughness), cavity (0..1:
// cracks and open grain), ao (multiply AO), fade (1 near, 0 far).
void wood_detail(vec3 mpos, vec3 mnrm, vec3 mscale, float dist,
		out float alb_k, out vec3 tilt, out float rough_d, out float cavity, out float ao, out float fade) {
	fade = 1.0 - smoothstep(wd_fade_start, wd_fade_end, dist);
	int g = wd_max_axis(wd_mesh_size * mscale);
	for (int i = 0; i < wd_post_count; i++) {
		if (mpos.x > wd_posts[i].x && mpos.x < wd_posts[i].y) {
			g = 1;
		}
	}
	// the face's axis from the normal as the instance's (non-uniform) scale
	// leaves it: the model-space normal would pick the wrong plane on the
	// bevels of a wall scaled 6 x 6 x 4 and stretch the grain across them
	int f = wd_max_axis(abs(mnrm / max(mscale, vec3(1e-4))));
	// the face's two in-plane axes: V along the grain, U across it
	int a = f == 0 ? 1 : 0;
	int b = f == 2 ? 1 : 2;
	int vi = (g == f) ? b : g;
	int ui = (vi == a) ? b : a;
	vec3 U = wd_axis(ui);
	vec3 V = wd_axis(vi);
	vec3 p = mpos * mscale / wd_tile;
	// each face its own offset, so the boards' faces do not repeat each other
	vec2 uv = vec2(dot(p, U), dot(p, V)) + vec2(float(f) * 0.37, float(f) * 0.61);
	vec3 da = texture(wd_albedo, uv).rgb;
	vec3 dr = texture(wd_ard, uv).rgb;
	vec2 dn = texture(wd_normal, uv).rg * 2.0 - 1.0;
	float dl = dot(da, vec3(0.2126, 0.7152, 0.0722));
	alb_k = mix(1.0, clamp(dl / wd_lum_mean, 0.35, 2.2), wd_albedo_strength * mix(0.35, 1.0, fade));
	// GL normal: red = -dh/du, green = +dh/dv (V runs down the image)
	tilt = (U * dn.x - V * dn.y) * wd_normal_strength * fade;
	cavity = 1.0 - smoothstep(0.55, 0.88, dr.b);
	rough_d = ((dr.g - 0.51) * wd_rough_strength + cavity * 0.06) * mix(0.4, 1.0, fade);
	ao = mix(1.0, dr.r / 0.78, wd_ao_strength * fade);
}
