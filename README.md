<p align="center">
  <img src="assets/icons/launcher_legacy.png" width="96" height="96" alt="Tower to Galaxy Icon" />
</p>

<h1 align="center">Tower to Galaxy</h1>

<p align="center">
  <strong>A tactile, one-thumb 3D architectural physics tower stacker for Android.</strong><br/>
  Created &amp; designed by <strong>Jinsu J</strong>
</p>

<p align="center">
  <a href="https://github.com/jinsu-2005/tower-to-galaxy-android-game/releases/latest">
    <img src="https://img.shields.io/badge/release-v1.0.0-F5C14E?style=flat-square&labelColor=161B33" alt="Release v1.0.0" />
  </a>
  <img src="https://img.shields.io/badge/Android-7.0%2B%20ARM64-3DDC84?style=flat-square&labelColor=161B33" alt="Android 7.0+ ARM64" />
  <img src="https://img.shields.io/badge/Godot-4.8-478CBF?style=flat-square&labelColor=161B33" alt="Godot 4.8" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-GPL--3.0-EB6350?style=flat-square&labelColor=161B33" alt="License GPL-3.0" />
  </a>
  <img src="https://img.shields.io/badge/offline-zero%20ads-2CA8A4?style=flat-square&labelColor=161B33" alt="100% Offline, Zero Ads" />
  <a href="https://jinsu-2005.github.io/tower-to-galaxy-android-game/">
    <img src="https://img.shields.io/badge/website-live-9A75F0?style=flat-square&labelColor=161B33" alt="Live Website" />
  </a>
</p>

<p align="center">
  <a href="https://github.com/jinsu-2005/tower-to-galaxy-android-game/releases/latest"><strong>Download APK</strong></a>
  &nbsp;•&nbsp;
  <a href="https://jinsu-2005.github.io/tower-to-galaxy-android-game/"><strong>Live Website</strong></a>
  &nbsp;•&nbsp;
  <a href="https://jinsu-2005.github.io/tower-to-galaxy-android-game/#trailer"><strong>Watch Trailer</strong></a>
  &nbsp;•&nbsp;
  <a href="CHANGELOG.md"><strong>Changelog</strong></a>
</p>

---

<p align="center">
  <img src="media/banner_showcase.png" alt="Tower to Galaxy Showcase Banner" width="100%" />
</p>

<p align="center">
  <img src="media/gameplay_preview.gif" alt="Tower to Galaxy Gameplay Preview" width="280" />
</p>

---

## Why I Built This

Honestly, I just got tired of trying to play a quick time-pass game on my phone and getting hit with a 30-second ad after every single round, or having to turn on Wi-Fi just to tap a screen. So I decided to build my own — something you can open anywhere, play with one thumb, and actually enjoy getting better at.

I'm really into clean, minimal 3D art (stuff like *Monument Valley*) and simple one-tap arcade games that get surprisingly tense once your stack gets high. I built *Tower to Galaxy* from scratch in Godot 4.8 using Sculta for the 3D blocks, writing the shaders, UI, and audio pipeline myself so it runs smoothly offline on normal Android phones — completely free, no ads, no tracking, and no weird permissions.

## Modes & Gameplay Features

- **Sanctuary Campaign — 4 Worlds / 16 Handcrafted Levels**
  - **World 1 — Starlit Coast:** Calm twilight skies, learn *Perfect Fit* & *Star Resonance*.
  - **World 2 — Zephyr Ridge:** Dynamic mid-air Wind Gusts & fortified *Anchor Bastions*.
  - **World 3 — Twilight Citadel:** Narrow `1.85m` *Obelisk* precision tiers & subtle Z-sway.
  - **World 4 — Obsidian Zenith:** Tempo swings, *Star Prisms*, and *Galaxy Finale*.
  - Independent per-world openers (`L1`, `L5`, `L9`, `L13` unlocked immediately), `1★ / 2★ / 3★` mastery curve (`48` total stars), victory confetti fountain, and a cancelable `3.5s` auto-continue countdown into the next unlocked level.
- **4 Instant Arcade Modes (All Unlocked Immediately)**
  - **Endless Zenith** — Infinite escalating climb through shifting skies.
  - **Gale Trial** — Active Wind Gusts from Floor 1 with `WIND MASTER! +2x` bonus.
  - **Obelisk Precision** — Narrow `1.85m` tiers from Floor 1 with `2x` score multiplier.
  - **Star Blitz (60s)** — Time attack: `+3.0s` per Perfect drop, `-5.0s` + instant reload per miss.
- **Combo Mastery & Special Blocks**
  - **Star Resonance (`3x`):** Widens Perfect Fit tolerance (`0.14m → 0.20m` with safe micro-centering inside `_integrate_forces()`), boosts lantern emission, and doubles Star Shard rewards.
  - **Galaxy Overdrive (`5x`):** Unlocks a wind-compensated 3D guide beam and spiraling golden summit aura.
  - **Special Architectural Blocks:** Heavy **Anchor Bastion** (`mass = 4.6`, high damping), glowing **Star Prism** (`+5 ✦` / `+10 ✦` in Overdrive), narrow **Obelisk** (`1.85m`), and milestone `2.45m` **Crown Deck**.
- **Workshop Power-Ups & Runtime Palette Swaps**
  - **Chrono Calm (`SLOW-MO`):** `-50%` swing speed for `4.0s` with radial countdown arc and cyan time-dilation vignette (pause-safe).
  - **Golden Brace (`BRACE`):** Locks the top 3 dynamic blocks solid with a golden stabilization ring.
  - **3 Architectural Palettes:** *Sunset* (default), *Aegean Santorini*, and *Obsidian & Gold* — live 3D preview right inside the Workshop.

## Screenshots

<table>
  <tr>
    <td align="center" width="33%"><img src="media/screenshots/01_title.png" alt="Live 3D Title Screen" /><br/><sub><strong>Live 3D Title</strong></sub></td>
    <td align="center" width="33%"><img src="media/screenshots/02_gameplay_combo.png" alt="Star Resonance Combo" /><br/><sub><strong>Star Resonance &amp; Shards</strong></sub></td>
    <td align="center" width="33%"><img src="media/screenshots/03_powerups_action.png" alt="Slow-Mo and Golden Brace" /><br/><sub><strong>Slow-Mo &amp; Golden Brace</strong></sub></td>
  </tr>
  <tr>
    <td align="center" width="33%"><img src="media/screenshots/04_game_modes.png" alt="Instant Arcade Modes" /><br/><sub><strong>Game Modes</strong></sub></td>
    <td align="center" width="33%"><img src="media/screenshots/05_campaign_worlds.png" alt="Campaign World Map" /><br/><sub><strong>Campaign Worlds</strong></sub></td>
    <td align="center" width="33%"><img src="media/screenshots/06_victory_confetti.png" alt="Victory Confetti" /><br/><sub><strong>Victory &amp; Unlocks</strong></sub></td>
  </tr>
</table>

## Verified Engineering Highlights

- **Rendering (`gl_compatibility`):** Tested on physical Android hardware (**Moto G57 Power, Adreno 710, OpenGL ES 3.2**). Concentric non-overlapping backdrop rings render `12` floating rock islets (`r = 15.6..21.4m`) and `22` stylized clouds (`r = 28.5..41.5m`) in **1 `MultiMeshInstance3D` draw call each**.
- **Custom GLSL Shaders:**
  - `assets/shaders/solaris_sky.gdshader` — 4-stop vertical gradient, dual-harmonic twinkling stars, pulsing horizon sun glow, and periodic shooting stars.
  - `assets/shaders/solaris_cloud.gdshader` — Wrap-lit peach/gold sunlit rims with lavender-rose undersides and distance fog fading.
- **Deterministic Jolt Physics 3D:** `10` velocity steps / `4` position steps, `physics_interpolation = true` (transforms always applied before `reset_physics_interpolation()`), strict `1:1:1` `CollisionShape3D` scale, wind cutoff on first block contact, and rolling `FREEZE_MODE_STATIC` freezing (`>= 5` floors below summit) to keep active solver work bounded.
- **Single Android Permission:** Audited with `aapt2 dump permissions` on the exported ARM64 debug APK — requests **only `android.permission.VIBRATE`**. Zero internet, network, storage, camera, or analytics permissions.
- **Mobile-First Audio Pipeline:** `23` `.ogg` Vorbis streams including 2 seamless equal-power crossfaded music loops (`highpass=f=110` to curb phone-speaker rattle, `-19 LUFS`, peak `<= -2.0 dBFS`, `Music` bus `-6.0 dB`) and a dedicated ducked/faded wind-gust loop player.
- **Atomic Persistence (Schema v5):** Saves to `user://tower_to_galaxy_save.json` on Android (`res://.local_save/` on desktop testing) via temp-file write + atomic rename.
- **Automated QA Suite:** Strictly typed GDScript (`untyped_declaration = 2`) verified across **5 automated test scenes** (`test_hud_safe_area`, `test_phase3_gameplay`, `test_phase6_flow`, `test_phase7_campaign`, `test_phase75_modes`) plus a dedicated Jolt `Area3D` vs. static-frozen smoke check.

## Tools & Stack

| Layer | Technology |
| :--- | :--- |
| **Game Engine** | Godot 4.8 (GDScript, strict static typing) |
| **Renderer** | Compatibility (`gl_compatibility` / OpenGL ES 3.x) |
| **3D Physics** | Jolt Physics 3D (`physics_interpolation = true`) |
| **3D Assets** | Sculta 0.5.1 — 11 watertight procedural `.glb` models (zero Draco) |
| **Typography** | Outfit (`SemiBold`, `Bold`, `ExtraBold` — SIL OFL 1.1) |
| **Audio** | 23 `.ogg` Vorbis streams normalized via FFmpeg |
| **Platform** | Android 7.0+ (ARM64 `arm64-v8a`), Adaptive + Monochrome icons |
| **Hosting & CI** | GitHub Pages via GitHub Actions (`.github/workflows/pages.yml`) |

## Install & Build from Source

### Installing the APK (End Users)
1. Visit the [**Latest Release**](https://github.com/jinsu-2005/tower-to-galaxy-android-game/releases/latest) page.
2. Download `TowerToGalaxy_v1.0.0_release.apk` (when published) onto an ARM64 Android phone.
3. Open the file, allow **Install unknown apps** if prompted, and play — **zero internet required**.

*(Note: Debug APKs are never uploaded to public GitHub Releases.)*

### Building Locally (Developers)
1. Install **Godot 4.8** with **Android Export Templates (`4.8.stable`)**, **Android SDK** (`build-tools` + `platform-tools`), and **JDK**.
2. Clone the repository:
   ```sh
   git clone https://github.com/jinsu-2005/tower-to-galaxy-android-game.git
   cd tower-to-galaxy-android-game
   ```
3. Import assets and verify:
   ```sh
   godot --headless --path . --import
   godot --headless --path . res://tests/test_hud_safe_area.tscn
   ```
4. For release signing, export using Godot's environment variables so secrets never touch `export_presets.cfg`:
   ```sh
   # Windows PowerShell (prompt securely for your keystore password)
   $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "<path-to-your-release.keystore>"
   $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "<your-alias>"
   $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = Read-Host -MaskInput "Keystore password"
   godot --headless --path . --export-release "Android" "builds/TowerToGalaxy_v1.0.0_release.apk"
   ```

## Contributing, License & Attributions

- Contributions and bug reports are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).
- Licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).
- Third-party notices and asset attributions are listed in [assets/third_party/ATTRIBUTIONS.md](assets/third_party/ATTRIBUTIONS.md).
- Full engineering design log: [docs/DESIGN_AND_PLAN.md](docs/DESIGN_AND_PLAN.md).

---

<p align="center">
  <sub><strong>Tower to Galaxy v1.0.0</strong> • Created &amp; Designed by <strong>Jinsu J</strong> • 100% Offline • Zero Ads</sub>
</p>
