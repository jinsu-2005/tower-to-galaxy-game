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

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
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

	// Crisp dual-harmonic twinkling procedural stars across the upper violet/indigo third of the frame
	if (star_intensity > 0.01 && v > 0.46) {
		vec2 star_uv = vec2(atan(dir.x, dir.z) * 5.2, dir.y * 14.0);
		vec2 grid = star_uv * 4.8;
		vec2 cell = floor(grid);
		vec2 f = fract(grid) - 0.5;
		float h = hash21(cell);
		if (h > 0.89) {
			vec2 offset = vec2(hash21(cell + 17.3), hash21(cell + 41.7)) - 0.5;
			float dist = length(f - offset * 0.52);
			float size = mix(0.045, 0.11, fract(h * 31.7));
			float star = smoothstep(size, 0.0, dist);
			float twinkle = 0.68
				+ 0.22 * sin(TIME * (1.7 + fract(h * 19.0) * 2.4) + h * 62.8)
				+ 0.10 * cos(TIME * (0.9 + fract(h * 11.0) * 1.9) + h * 29.4);
			float height_fade = smoothstep(0.48, 0.84, v);
			vec3 star_tint = mix(vec3(1.0, 0.95, 0.84), vec3(0.84, 0.91, 1.0), fract(h * 13.0));
			col += star_tint * star * twinkle * height_fade * star_intensity * 1.15;
		}
	}

	// Occasional delicate shooting stars every 7.5s across the upper twilight sky
	if (star_intensity > 0.22 && v > 0.56) {
		float cycle_id = floor(TIME / 7.5);
		float local_t = fract(TIME / 7.5);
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
