# Changelog

All notable changes to **Tower to Galaxy** are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html) with monotonic Android `version/code = MAJOR * 10000 + MINOR * 100 + PATCH`.

## [1.0.0] — 2026-12-29

### Added
- **Initial Public Release (`com.jinsuj.towertogalaxy`, `version/code = 10000`)** created by **Jinsu J**.
- **Sanctuary Campaign (4 Worlds / 16 Levels):**
  - *Starlit Coast*, *Zephyr Ridge*, *Twilight Citadel*, and *Obsidian Zenith* with distinct color-graded world palettes and mood progressions.
  - Independent per-world openers (`L1`, `L5`, `L9`, `L13` unlocked from the start) and fair `1★ / 2★ / 3★` mastery thresholds (`48` total stars).
  - Victory screen with sequential star-stamp animations, celebratory confetti fountain, `UNLOCKED: LVL XX` badge, and cancelable `3.5s` auto-continue ring on `NEXT LEVEL`.
- **4 Instant Arcade Modes (All Unlocked Immediately):**
  - **Endless Zenith** — infinite escalating tower climb.
  - **Gale Trial** — active mid-air Wind Gusts from Floor 1 with `WIND MASTER! +2x` bonus.
  - **Obelisk Precision** — narrow `1.85m` obelisk tiers from Floor 1 with `2x` score.
  - **Star Blitz (60s)** — fast time attack (`+3.0s` per Perfect drop, `-5.0s` + instant reload per miss).
- **11 Procedural Watertight 3D Models (Sculta 0.5.1 `.glb`):**
  - Floating sanctuary pedestal, brass astrolabe crane hook, floating Star Shard, sky pillar islets, standard/arched/lantern stories, `2.45m` Crown deck, **Anchor Bastion** (`mass = 4.6`), **Star Prism** (`+5 ✦` / `+10 ✦` in Overdrive), and narrow `1.85m` **Obelisk** tier.
- **Physics, Feel & Juice (Jolt Physics 3D + Compatibility Renderer):**
  - One-thumb tap drop with strict input debouncing, dynamic supporting-width overhang math, wind cutoff on first contact, and rolling static freeze (`>= 5` floors below summit) for steady solver cost.
  - **Star Resonance (`3x`)** widened Perfect tolerance (`0.14m → 0.20m` with safe micro-centering inside `_integrate_forces()`) and **Galaxy Overdrive (`5x`)** wind-safe 3D guide beam + spiral summit aura.
  - Magnetized quadratic-Bezier Star Shard HUD fly-ins, falling slip-trails, Anchor dust waves, Prism sparkle bursts, foliage motes, and optional Android haptics.
- **Workshop, Power-Ups & 3 Unlockable Palettes:**
  - **Chrono Calm (`SLOW-MO`)** (`-50%` swing speed for `4.0s`, radial countdown arc, pause-safe) and **Golden Brace (`BRACE`)** (locks top 3 dynamic blocks solid).
  - **SUNSET** (default), **Aegean Santorini**, and **Obsidian & Gold** 7-slot runtime palette swaps without re-exporting `.glb` meshes.
- **Concentric Backdrop & Custom GLSL Shaders:**
  - Non-overlapping floating rock islet ring (`r = 15.6..21.4m`) and outer stylized wrap-lit cloud ring (`r = 28.5..41.5m`) rendered in 1 `MultiMeshInstance3D` draw call each.
  - Custom 4-stop twilight sky shader with dual-harmonic twinkling stars, pulsing horizon sun glow, and periodic shooting stars.
- **Audio Suite (23 `.ogg` Vorbis Streams):**
  - 2 seamless equal-power crossfaded background music loops (`highpass=f=110`, `-19 LUFS`, `Music` bus `-6.0 dB`).
  - 21 synthesized SFX streams plus a dedicated ducked/faded looping wind-gust player.
- **Mobile UI, Branding & Privacy:**
  - Outfit font family (`SemiBold`, `Bold`, `ExtraBold`) with tabular numerals, `>= 22px` minimum font floor, `>= 78px` (`48dp`) touch targets, full safe-area inset conversion, and Android Back-button navigation across every screen.
  - Pure `#000000` unified-crest OLED boot splash fading into the live 3D orbiting Title screen.
  - Adaptive Android launcher icons including a pure-white geometric monochrome silhouette for Android 13+ themed icons.
  - Atomic JSON save persistence (`Schema v5`), **100% offline**, zero ads, zero trackers, and **only `android.permission.VIBRATE`**.
