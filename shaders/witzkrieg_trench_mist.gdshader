shader_type fog;
// (Witzkrieg opening, Andrew 5 Dec: the haze over the T "just looks like a
// translucent white screen") mist lying in the trench: thick near the floor,
// thinning up the walls and gone above their tops, in drifting wisps and thin
// sheets at different heights, darker where it is thickest. It gathers toward
// the T-junction (clear by the opening, full from the bend on), so looking
// down the trench the far walls fade in and out of it instead of behind an
// even veil. Rendered by the volumetric fog.

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float density = 0.16;
uniform float floor_y = 0.3;           // world y of the trench floor there
uniform float lie = 0.5;               // the blanket: full up to this height above the floor (m), its top soft for 0.9 m more
uniform float upper_k = 0.32;          // the mist above the blanket, against the blanket's density
uniform float top = 3.0;               // gone by this height above the floor (m)
uniform vec2 gather = vec2(-11.0, -20.0);   // world z: none nearer than x, full beyond y (ahead is -z)
uniform vec2 wind = vec2(0.22, 0.07);  // drift, m/s
uniform float wisp_scale = 0.05;       // 1/m: the wisps' size (the fog's cells are ~0.4 m wide at 15 m: wisps must be larger)
uniform float sheets = 0.45;           // how much it lies in sheets at different heights
uniform vec3 tint : source_color = vec3(0.5, 0.53, 0.56);
uniform vec3 deep_tint : source_color = vec3(0.36, 0.38, 0.41);

float n3(vec3 p) {
	// a 3D-ish noise from three crossing planes of the 2D noise
	float a = texture(noise_tex, p.xz).r;
	float b = texture(noise_tex, p.xy * 1.3 + vec2(0.37, 0.11)).g;
	float c = texture(noise_tex, p.zy * 1.17 + vec2(0.71, 0.53)).b;
	return a * 0.5 + b * 0.25 + c * 0.25;
}

void fog() {
	vec3 p = WORLD_POSITION;
	float above = p.y - floor_y;
	// (5 Dec, F9) most of the box is air above the land or the near trench,
	// where the mist is nothing: skip the seven texture reads there (fog() may not return)
	float far = 1.0 - smoothstep(gather.y, gather.x, p.z);
	DENSITY = 0.0;
	if (above <= top && above >= -0.4 && far > 0.0) {
		vec3 w = vec3(wind.x, 0.0, wind.y) * TIME;
		// two sizes of wisp, drifting at different speeds; the noise is narrow
		// (std ~0.13), so it is stretched before it is cut into wisps
		float big = n3((p - w) * wisp_scale);
		float small = n3((p - w * 1.6) * wisp_scale * 2.2 + vec3(0.5, 0.2, 0.8));
		float n = (big * 0.68 + small * 0.32 - 0.5) * 4.2 + 0.5;
		float wisps = smoothstep(0.2, 0.85, n);
		// a low blanket on the floor with a soft top you look down onto, its top
		// rising and falling with the wisps, and thinner mist above it up the walls
		// (a veil of even air is what read as a screen)
		float lie_here = lie + (wisps - 0.5) * 0.8;
		float blanket = 1.0 - smoothstep(lie_here, lie_here + 0.9, above);
		float upper = upper_k * (1.0 - smoothstep(lie + 0.4, top, above));
		float ground = smoothstep(-0.4, 0.05, above);
		// thin sheets at wavering heights
		float lay = texture(noise_tex, (p.xz - w.xz * 0.5) * 0.05 + vec2(0.3, 0.6)).r;
		float sheet = 0.5 + 0.5 * sin((above + (lay - 0.5) * 3.0) * 5.5);
		float s = mix(1.0, 0.35 + 1.1 * sheet, sheets);
		vec3 e = min(UVW, 1.0 - UVW);
		float edge = smoothstep(0.0, 0.08, min(e.x, e.z));
		// the blanket rolls (its top rises and falls with the wisps); the mist above
		// it is all wisps and sheets
		float d = blanket * mix(0.45, 1.4, wisps) + upper * (1.0 - blanket) * 2.0 * wisps * wisps * s;
		DENSITY = density * d * ground * far * edge;
		ALBEDO = mix(tint, deep_tint, wisps * blanket);
	}
}
