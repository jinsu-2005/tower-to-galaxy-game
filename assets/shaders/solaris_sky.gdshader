shader_type sky;

// Lightweight 4-stop painterly sky shader with solar halo & twinkling zenith stars.
// Mapped across the gameplay portrait camera's downward-tilted elevation band (EYEDIR.y ~ -0.45..+0.20)
// so Peach Horizon -> Coral Sunset -> Dusk Violet -> Starry Twilight Indigo fills the 9:16 screen!
// 100% native and fast on Godot 4.8 gl_compatibility (OpenGL ES 3.0).

uniform vec3 horizon_color : source_color = vec3(1.0, 0.70, 0.45);
uniform vec3 lower_band_color : source_color = vec3(0.91, 0.43, 0.49);
uniform vec3 upper_dusk_color : source_color = vec3(0.34, 0.26, 0.56);
uniform vec3 zenith_color : source_color = vec3(0.11, 0.13, 0.30);
uniform vec3 sun_halo_color : source_color = vec3(1.0, 0.88, 0.65);
uniform float sun_halo_strength : hint_range(0.0, 2.0) = 0.72;
uniform float star_intensity : hint_range(0.0, 1.0) = 0.65;
uniform float nebula_intensity : hint_range(0.0, 1.5) = 0.0;
uniform float constellation_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec3 nebula_color_a : source_color = vec3(0.46, 0.28, 0.86);
uniform vec3 nebula_color_b : source_color = vec3(0.22, 0.74, 0.90);

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(pa - ba * h);
}

float draw_constellation_edge(vec2 uv, vec2 a, vec2 b) {
	float d = sd_segment(uv, a, b);
	float line_glow = smoothstep(0.0042, 0.0008, d) * 0.42;
	float node_a = smoothstep(0.011, 0.0018, length(uv - a)) * 1.15;
	float node_b = smoothstep(0.011, 0.0018, length(uv - b)) * 1.15;
	return line_glow + max(node_a, node_b);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	// Remap visible downward-looking portrait camera rays (-0.48 bottom .. +0.18 top) cleanly into [0..1]
	float v = clamp((dir.y + 0.48) / 0.66, 0.0, 1.0);

	// Rich 4-stop vertical gradient: Peach-Apricot -> Coral-Rose -> Dusk Violet -> Starry Indigo
	vec3 col = mix(horizon_color, lower_band_color, smoothstep(0.02, 0.36, v));
	col = mix(col, upper_dusk_color, smoothstep(0.32, 0.70, v));
	col = mix(col, zenith_color, smoothstep(0.64, 0.98, v));

	// Subtle breathing warm sun atmospheric glow along horizon-left side
	if (LIGHT0_ENABLED) {
		vec3 sun_dir = normalize(LIGHT0_DIRECTION);
		float sun_dot = max(dot(dir, sun_dir), 0.0);
		float sun_pulse = 0.92 + 0.08 * sin(TIME * 0.72);
		float wide_glow = pow(sun_dot, 3.5) * 0.24 * sun_halo_strength * sun_pulse;
		float warm_rim = pow(sun_dot, 14.0) * 0.35 * sun_halo_strength * sun_pulse;
		col += sun_halo_color * (wide_glow + warm_rim);
	}

	// Painted diagonal Milky Way nebula ribbon for Starry Night & Deep Galaxy moods (strictly integer az harmonics -> 0 seam!)
	float az = atan(dir.x, dir.z);
	float ribbon_mask = 0.0;
	if (nebula_intensity > 0.01 && v > 0.18) {
		float ribbon_center = 0.56 + 0.16 * sin(az + 0.65) + 0.05 * cos(2.0 * az - 0.90);
		float d_ribbon = abs(v - ribbon_center);
		float veil = exp(-d_ribbon * d_ribbon * 18.0);
		float core = exp(-d_ribbon * d_ribbon * 72.0);
		float wisp_a = 0.55 + 0.45 * sin(4.0 * az + v * 11.0 + TIME * 0.04);
		float wisp_b = 0.55 + 0.45 * cos(7.0 * az - v * 16.0 - TIME * 0.03);
		float wisp = mix(wisp_a, wisp_a * wisp_b * 1.35, 0.55);
		float elev_fade = smoothstep(0.18, 0.52, v);
		vec3 neb_col = mix(nebula_color_a, nebula_color_b, clamp(core * 1.25 + 0.25 * wisp_b, 0.0, 1.0));
		col += neb_col * (veil * 0.24 + core * 0.32) * wisp * elev_fade * nebula_intensity;
		ribbon_mask = clamp(veil * elev_fade, 0.0, 1.0);
	}

	// Crisp dual-harmonic twinkling procedural stars across the mid-to-upper sky (visible from Mood ~0.9+)
	if (star_intensity > 0.01 && v > 0.32) {
		vec2 star_uv = vec2(az * 5.2, dir.y * 14.0);
		vec2 grid = star_uv * 4.8;
		vec2 cell = floor(grid);
		vec2 f = fract(grid) - 0.5;
		float h = hash21(cell);
		float density_cut = mix(0.89, 0.855, clamp(nebula_intensity * 0.7, 0.0, 1.0));
		if (h > density_cut) {
			vec2 offset = vec2(hash21(cell + 17.3), hash21(cell + 41.7)) - 0.5;
			float dist = length(f - offset * 0.52);
			float size = mix(0.048, 0.118, fract(h * 31.7));
			float star = smoothstep(size, 0.0, dist);
			float twinkle = 0.68
				+ 0.22 * sin(TIME * (1.7 + fract(h * 19.0) * 2.4) + h * 62.8)
				+ 0.10 * cos(TIME * (0.9 + fract(h * 11.0) * 1.9) + h * 29.4);
			float height_fade = smoothstep(0.34, 0.76, v);
			vec3 star_tint = mix(vec3(1.0, 0.95, 0.84), vec3(0.82, 0.92, 1.0), fract(h * 13.0));
			col += star_tint * star * twinkle * height_fade * star_intensity * 1.22;
		}
	}

	// Fine secondary deep-space stardust layer concentrated along the galaxy band in Starry Night / Deep Galaxy
	if (star_intensity > 0.52 && v > 0.36) {
		vec2 dust_grid = vec2(az * 5.2, dir.y * 14.0) * 9.4;
		vec2 d_cell = floor(dust_grid);
		vec2 d_f = fract(dust_grid) - 0.5;
		float dh = hash21(d_cell + 113.7);
		float dust_cut = mix(0.925, 0.865, clamp(ribbon_mask * 0.85 + nebula_intensity * 0.25, 0.0, 1.0));
		if (dh > dust_cut) {
			vec2 d_off = vec2(hash21(d_cell + 29.1), hash21(d_cell + 61.3)) - 0.5;
			float d_dist = length(d_f - d_off * 0.48);
			float d_star = smoothstep(0.085, 0.0, d_dist);
			float d_twinkle = 0.72 + 0.28 * sin(TIME * (2.2 + fract(dh * 17.0) * 2.6) + dh * 47.0);
			float d_fade = smoothstep(0.38, 0.72, v) * smoothstep(0.52, 0.95, star_intensity);
			vec3 d_tint = mix(vec3(0.96, 0.92, 1.0), vec3(0.75, 0.94, 1.0), fract(dh * 23.0));
			col += d_tint * d_star * d_twinkle * d_fade * (0.58 + 0.52 * ribbon_mask);
		}
	}

	// Subtle glowing constellation lines connecting key zenith stars at Floor 12+ (Starry Night -> Deep Galaxy)
	// Uses 4-fold integer periodic azimuth tile [0..1) so zero seam ever appears across +-PI!
	if (constellation_intensity > 0.01 && v > 0.44) {
		float az_tile = fract((az / 6.2831853 + 0.5) * 4.0);
		vec2 cuv = vec2(az_tile, v);
		// Crowned Spire Constellation (5-star geometric asterism)
		vec2 s0 = vec2(0.18, 0.62);
		vec2 s1 = vec2(0.34, 0.76);
		vec2 s2 = vec2(0.50, 0.86);
		vec2 s3 = vec2(0.66, 0.74);
		vec2 s4 = vec2(0.80, 0.60);
		float c_val = 0.0;
		c_val = max(c_val, draw_constellation_edge(cuv, s0, s1));
		c_val = max(c_val, draw_constellation_edge(cuv, s1, s2));
		c_val = max(c_val, draw_constellation_edge(cuv, s2, s3));
		c_val = max(c_val, draw_constellation_edge(cuv, s3, s4));
		c_val = max(c_val, draw_constellation_edge(cuv, s1, s3) * 0.75);
		float c_twinkle = 0.82 + 0.18 * sin(TIME * 1.15 + az_tile * 6.2831853);
		float c_fade = smoothstep(0.45, 0.62, v);
		vec3 c_col = mix(vec3(0.48, 0.88, 0.98), vec3(1.0, 0.88, 0.56), smoothstep(0.55, 1.0, c_val));
		col += c_col * c_val * c_twinkle * c_fade * constellation_intensity * 0.72;
	}

	// Occasional delicate shooting stars every 7.5s (brighter & slightly more frequent in Deep Galaxy)
	if (star_intensity > 0.22 && v > 0.56) {
		float period = mix(7.5, 5.2, clamp(nebula_intensity * 0.8, 0.0, 1.0));
		float cycle_id = floor(TIME / period);
		float local_t = fract(TIME / period);
		if (local_t < 0.14) {
			float prog = local_t / 0.14;
			float h_cyc = hash21(vec2(cycle_id * 3.17, 9.41));
			float h_y = hash21(vec2(cycle_id * 7.53, 2.13));
			float az_norm = atan(dir.x, dir.z) / 6.2831853 + 0.5;
			float start_az = h_cyc;
			float travel_az = mix(0.07, 0.11, h_y);
			float cur_az = start_az + prog * travel_az;
			float start_v = mix(0.72, 0.90, h_y);
			float cur_v = start_v - prog * 0.13;

			float daz = az_norm - cur_az;
			if (daz > 0.5) {
				daz -= 1.0;
			} else if (daz < -0.5) {
				daz += 1.0;
			}
			vec2 p = vec2(daz * 2.2, v - cur_v);
			vec2 tail_dir = normalize(vec2(-travel_az * 2.2, 0.13));
			float along = dot(p, tail_dir);
			float perp = length(p - tail_dir * clamp(along, 0.0, 0.15));
			float head = smoothstep(0.010, 0.0, length(p));
			float tail = smoothstep(0.0085, 0.0, perp) * smoothstep(0.15, 0.0, along) * step(0.0, along);
			float env = sin(prog * 3.14159265);
			col += vec3(1.0, 0.95, 0.80) * (head * 1.45 + tail * 0.80) * env * star_intensity;
		}
	}

	COLOR = col;
}
