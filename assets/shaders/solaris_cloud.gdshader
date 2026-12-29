shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;

// Soft wrap-lit stylized cloud shader for Solaris Spire (100% gl_compatibility / OpenGL ES 3.0 safe).
// Produces warm sunlit peach/gold upper rims and luminous lavender-rose shaded bellies with gentle
// distance fog blending so clouds never render with harsh dark polygonal facets.

uniform vec3 lit_color : source_color = vec3(1.0, 0.81, 0.62);
uniform vec3 shadow_color : source_color = vec3(0.66, 0.45, 0.66);
uniform vec3 rim_color : source_color = vec3(1.0, 0.88, 0.56);
uniform vec3 fog_color : source_color = vec3(0.85, 0.43, 0.49);
uniform vec3 sun_dir = vec3(0.45, 0.56, 0.70);
uniform float fog_start = 28.0;
uniform float fog_end = 78.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying float v_view_dist;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	v_world_pos = wp.xyz;
	vec4 vp = VIEW_MATRIX * wp;
	v_view_dist = length(vp.xyz);
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 l = normalize(sun_dir);
	vec3 v = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	// Soft wrap lighting blended with upward hemisphere lift so undersides stay luminous & pastel
	float ndl_wrap = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
	float hemi = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	float shade = smoothstep(0.14, 0.88, ndl_wrap * 0.52 + hemi * 0.48);
	vec3 col = mix(shadow_color, lit_color, shade);

	// Gentle backlit golden-peach Fresnel rim along cloud silhouettes & sunlit crests
	float fresnel = pow(1.0 - max(dot(n, v), 0.0), 2.6);
	float sun_bias = mix(0.28, 1.0, clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0));
	col += rim_color * fresnel * sun_bias * 0.36;

	// Subtle horizon/depth fog matching SkyMood
	float fog_t = smoothstep(fog_start, fog_end, v_view_dist);
	col = mix(col, fog_color, fog_t * 0.72);

	ALBEDO = col;
}
