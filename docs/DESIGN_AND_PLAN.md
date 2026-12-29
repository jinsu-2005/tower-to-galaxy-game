# Solaris Spire — Game Design & Engineering Plan (Godot 4.8 + Sculta)

## 1. Executive Summary
- **Title:** **Tower to Galaxy** *(formerly Solaris Spire; folder/internal filenames preserved for UID stability)*
- **Genre:** Stylized 3D One-Thumb Precision Physics Tower Stacker (Hyper-Casual Arcade with Cozy Architectural Craft)
- **Target Platform:** Android (ARM64 `arm64-v8a`, Package ID `com.jinsuj.towertogalaxy`, `version/name = "1.0.0"`, `version/code = 10000`, Portrait `9:16` / `20:9` mobile screens) + Windows Desktop Test Build
- **Engine & Stack:** Standard **Godot 4.8** (strictly typed **GDScript**), **Compatibility (`gl_compatibility`)** renderer, **Jolt Physics 3D**, and **Sculta (`sculta-3d` 0.5.1)** procedural watertight `.glb` assets.

---

## 2. Core Addictive Loop ("One More Floor")
1. **Anticipate:** A brass astrolabe pendulum gantry arcs smoothly above the summit of your architectural tower, suspending the next handcrafted story block.
2. **Release (One-Thumb Tap):** Tap anywhere (or press `Space` / Left-Click on desktop) to disengage the brass clasp. Input is immediately state-locked to prevent double-taps.
3. **Physics Impact & Settle (Jolt 3D):**
   - The released block drops as a real Jolt `RigidBody3D` onto the summit below.
   - **Standard Drop Tolerance & Perfect Fit:**
     - **Base Perfect Fit window:** Horizontal XZ error `<= 0.14m` relative to the top deck center.
     - **Triggers:** `45ms` hit-stop, golden ring shockwave VFX, particle spark burst, subtle visual squash-and-stretch spring (on the **visual mesh child only**, never scaling the `CollisionShape3D`), haptic micro-pulse (`Input.vibrate_handheld`), rising pentatonic harmonic chime, and a clean micro-centering snap performed safely **inside `_integrate_forces()`** (or when setting the frozen rest transform followed by `reset_physics_interpolation()`).
   - **Combo Resonance (`3+` consecutive Perfects — *Solar Resonance*):**
     - **Exact definition of forgiveness ("recovery width"):** Because standard story blocks are fixed `2.20m × 0.95m × 2.20m` meshes (and we strictly forbid non-uniform scaling on `CollisionShape3D`), *Solar Resonance* does **not** resize the block mesh or collider. Instead, it widens the **Perfect Fit tolerance window** from `0.14m` → **`0.20m`** (and adds a gentler micro-centering pull up to `0.06m` for near-perfect landings inside `_integrate_forces()`), ignites warm golden `lantern_glass` cores, escalates score multipliers (`x2 → x3 → x5`), and doubles **Sun Shard** awards.
     - For physical slab widening, only the milestone **Gilded Crown Deck** (every 10th floor) uses a separate pre-authored **`2.45m × 0.95m × 2.45m`** `.glb` + matching `BoxShape3D`.
   - **Off-Center Save (`> Perfect window` up to `0.95m`):** Real Jolt physics resolves the overhang and weight shift. If the block settles cleanly within linear/angular velocity thresholds (`|v| < 0.08 m/s`, `|ω| < 0.12 rad/s` for `0.22s`), the tower stands with a dramatic `"CLOSE CALL!"` callout and the climb continues.
   - **Collapse / Miss:** If the block tips over (`tilt > 48°`) or drops below the summit failure plane (`y < summit_y - 1.5m`), it tumbles into the drifting clouds, the camera frames the fall, and a **zero-loading, single-tap instant retry** resets the spire in `<100ms`.
4. **Milestone & Escalation:**
   - Every **10 floors**, a pre-authored **Gilded Crown Deck** (`2.45m × 0.95m × 2.45m`) resets your stacking margin as a rewarding milestone checkpoint.
   - Difficulty scales smoothly: pendulum speed rises gracefully, subtle axis oscillation keeps timing fresh past Floor 15, and swing amplitude widens slightly without ever feeling unfair.
   - **Dynamic Sky Moods:** Climbing transitions smoothly across 4 curated lighting moods:
     - **Floors 0–9 (Sunlit Morning):** Warm ivory/cerulean sky, golden sunlight, crisp travertine & terracotta.
     - **Floors 10–19 (Amber Courtyard):** Apricot sunset gradient, warm long shadows.
     - **Floors 20–29 (Twilight Indigo):** Rich cobalt dusk where glowing amber `lantern_glass` windows pop.
     - **Floors 30+ (Starlit Zenith):** Deep midnight indigo with radiant `metal_brass` and `lantern_glass` accents.
5. **Meta-Progression (Zero Friction):**
   - Persistent tracking of **Best Floor**, **Best Score**, **Best Perfect Streak**, and **Sun Shards**.
   - **3 Unlockable Architectural Palettes** (toggleable right on the title/retry overlay):
     - *Sunlit Terracotta* (Default)
     - *Aegean Cobalt* (Unlock at Floor 12 or 40 Shards)
     - *Obsidian & Brass* (Unlock at Floor 25 or 100 Shards)

---

## 3. Visual & Art Direction + Palette-Swap Architecture
- **Mood:** Monument Valley meets Mediterranean Solar Observatory — carved travertine limestone, warm terracotta ceramic, walnut cedar timber, brushed brass hardware, and luminous amber lantern glass.
- **Compatibility (`gl_compatibility` / OpenGL ES 3.0) Discipline:**
  - Readability comes primarily from **albedo contrast, crisp chamfered silhouettes, stepped overhangs, and roughness separation** (matte stone `0.82` vs. satin ceramic `0.48` vs. brushed brass `0.28`).
  - Subtle `ProceduralSkyMaterial` + `TONE_MAPPER_AGX` + mild glow bloom (emissive energy `> 1.0` on `lantern_glass`) + 1 shadow-casting `DirectionalLight3D` (`directional_shadow_max_distance = 48.0`) + lightweight depth fog. No Forward+-only features (no SDFGI, VoxelGI, SSR, volumetric fog).

### Standardized Material Slots (Zero Re-Export Palette Swapping)
Every Sculta `.sculta` script assigns **only these 7 canonical material slot names** via `mat("<slot>", ...)`. In Godot, `PaletteCatalog` builds & caches one shared `StandardMaterial3D` per `(palette_id, slot_name)` and applies overrides onto imported `MeshInstance3D` surfaces by matching `material.resource_name` (works identically across all `.glb` files with zero re-exports and zero extra draw-state churn):

| Material Slot | Role | Roughness / Metallic | *Sunlit Terracotta* (Default) | *Aegean Cobalt* | *Obsidian & Brass* |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `stone_primary` | Main walls, deck caps, corner piers | `0.82` / `0.00` | `#E8DEC8` (Warm Travertine) | `#EDF1F5` (Whitewash Plaster) | `#3A3D45` (Honed Basalt) |
| `stone_shadow` | Plinths, recessed backing, rock spire | `0.90` / `0.00` | `#B29D82` (Sandstone) | `#9EAFC4` (Weathered Slate) | `#23262E` (Deep Slate) |
| `accent_ceramic` | Cornices, friezes, dado bands | `0.46` / `0.05` | `#C76342` (Terracotta) | `#2A5F9E` (Aegean Cobalt) | `#8A3B36` (Cinnabar Glaze) |
| `metal_brass` | Rings, sills, mullions, inlays | `0.26` / `0.88` | `#D4A148` (Brushed Brass) | `#C7CDD6` (Brushed Silver) | `#E2B357` (Antique Gold) |
| `wood_cedar` | Beams, lintels, yoke, shutters | `0.64` / `0.00` | `#6E452E` (Warm Cedar) | `#4F5A69` (Driftwood) | `#423026` (Charred Oak) |
| `lantern_glass` | Recessed windows, crystal core (emissive) | `0.18` / `0.05` | `#FFD87D` (Amber Glow) | `#8BE0FF` (Lagoon Glow) | `#FFBD61` (Molten Gold) |
| `foliage_moss` | Island shrubs & planter accents | `0.80` / `0.00` | `#5B8052` (Olive Sage) | `#4A8A70` (Sea Pine) | `#3E5C52` (Jade Moss) |

### Full 8-Asset Roster & Pivot / Collider Alignment Contract
> **Alignment Rule (CRITICAL):** Godot's `BoxShape3D` is centered at `(0, 0, 0)` (for height `0.95m`, it spans `Y = -0.475m` to `+0.475m`).
> - All **stackable story blocks** are authored in Sculta **centered on `Z = 0`** (`-0.475m` to `+0.475m` → Godot `Y = -0.475m` to `+0.475m`), so `MeshInstance3D` mounts at `position = (0, 0, 0)` with **zero offset** inside `RigidBody3D`.
> - Top and bottom contact faces are **strictly flat** (`2.20m × 2.20m` for standard stories; `2.45m × 2.45m` for `block_crown.glb`). Decorative cornice trim stays subtle (`<= 0.04m` per side) so the true landing edge remains visually unmistakable.
> - **Floating Island Base (`pedestal.glb`)** has its flat landing deck at **`Y = 0.00m`** (`Z = 0.00` in Sculta) and hangs downward (`Y = -3.60m .. 0.00m`), so Tower Story #1 rests cleanly with `position.y = +0.475m`.

| # | Asset File | Status | Role | Godot Y-up Footprint / Height | Origin / Pivot | Collider |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `pedestal.glb` | **Phase 2B Verified** | Floating Sanctuary Island Base | Landing deck `3.96 × 3.96m`; compass ring `r=1.64..1.74m`; bollards at `±1.64m`; rock mass `Y=-3.71..0.00m` | Center of top flat deck `(0, 0, 0)` | **`BoxShape3D(2.45, 0.70, 2.45)`** centered `(0, -0.35, 0)` (see Pad Strategy below) |
| 2 | `block_terracotta.glb` | **Phase 2A Verified** | Mid-Tower Story — Tier 1 (Terracotta Loggia) | `2.20 × 0.95 × 2.20m` (cornice `2.28m`) | Center (`Y = -0.475..+0.475`) | `BoxShape3D(2.20, 0.95, 2.20)` at `(0,0,0)` |
| 3 | `block_archway.glb` | **Phase 2A Verified** | Mid-Tower Story — Tier 2 (Arched Colonnade) | `2.20 × 0.95 × 2.20m` (trim `2.26m`) | Center (`Y = -0.475..+0.475`) | `BoxShape3D(2.20, 0.95, 2.20)` at `(0,0,0)` |
| 4 | `block_lantern.glb` | **Phase 2B Verified** | Mid-Tower Story — Tier 3 (Lantern Gallery) | `2.20 × 0.95 × 2.20m` (frieze `2.26m`) | Center (`Y = -0.475..+0.475`) | `BoxShape3D(2.20, 0.95, 2.20)` at `(0,0,0)` |
| 5 | `block_crown.glb` | **Phase 2B Verified** | Milestone Crown Deck (Every 10th Floor) | `2.45 × 0.95 × 2.45m` (cornice `2.51m`, **flat underside `2.45m`, chamfer `0.02m`**) | Center (`Y = -0.475..+0.475`) | Single `BoxShape3D(2.45, 0.95, 2.45)` at `(0,0,0)` |
| 6 | `crane_hook.glb` | **Phase 2B Verified** | Pendulum Astrolabe Clasp | `1.24 × 0.948 × 0.421m` (`Y = -0.82..+0.128`) | **Upper cable pivot:** `(0, 0, 0)` · **Lower grasp plane:** **`Y = -0.82m`** (suspended block center sits at **`Y = -1.295m`**) | Visual only (kinematic gantry) |
| 7 | `sun_shard.glb` | **Phase 2B Verified** | Floating Bonus Collectible | `0.546 × 0.55 × 0.546m` (**1 mesh, 1 slot: `lantern_glass`**) | Geometric center `(0, 0, 0)` | `SphereShape3D(0.32)` (`Area3D`) / `MultiMesh` ready |
| 8 | `sky_pillar.glb` | **Phase 2B Verified** | Background Parallax Floating Islets | `2.802 × 5.20 × 2.774m` (**1 mesh, 1 slot: `stone_shadow`**) | Flat top terrace `(0, 0, 0)` (hangs `-Y`) | Visual only / `MultiMesh` ready |
| 9 | `block_anchor.glb` | **Phase 7 New** | Heavy Fortified Anchor Bastion | `2.20 × 0.95 × 2.20m` (brass clamps `<= 2.26m`) | Center (`Y = -0.475..+0.475`) | `BoxShape3D(2.20, 0.95, 2.20)` at `(0,0,0)` (higher mass `4.6`, high angular damp `1.65`, dampens wobble below) |
| 10 | `block_prism.glb` | **Phase 7 New** | Faceted Solar Prism Gallery | `2.20 × 0.95 × 2.20m` (gold ribs `<= 2.26m`) | Center (`Y = -0.475..+0.475`) | `BoxShape3D(2.20, 0.95, 2.20)` at `(0,0,0)` (~15% faster swing, awards `+5 ✦` / `+10 ✦` in Overdrive) |
| 11 | `block_obelisk.glb` | **Phase 7 New** | Narrow Precision Obelisk Tier | **`1.85 × 0.95 × 1.85m`** (crown collar `<= 1.91m`) | Center (`Y = -0.475..+0.475`) | **`BoxShape3D(1.85, 0.95, 1.85)`** at `(0,0,0)` (strict `1:1:1` scale, awards `2x` floor score) |

### Pedestal Landing Pad Collider vs. Outer Island Rim (Phase 3 Decision)
- **Flat Deck vs. Playable Collider:** Visual deck is `3.96m × 3.96m` at `Y = 0.00` so `compass_ring` (`r = 1.64..1.74m`) visibly frames Floor 1 (`2.20m`, corner `r = 1.556m`, cornice `1.612m`) and corner bollards (`±1.64m`, inner corner `r = 2.12m`) sit clear of the ring.
- **Tipping Margin:** Use a **`BoxShape3D(2.45, 0.70, 2.45)`** centered at `(0, -0.35, 0)` as the playable Floor 1 foundation collider (`2.45m` gives a gently forgiving Floor 1 landing margin vs. Floor 2+ `2.20m` blocks, matching the Milestone Crown deck width!).
- **Preventing Rim Clipping on Failed Drops:** On a failed Floor 1 miss where a block drops past the `2.45m` pad, trigger game-over immediately once its tilt exceeds `48°` or `position.y < -0.55m`, **disable its collision layer against the island rock/bollards**, and apply a subtle outward radial tumble impulse away from `(0, 0, 0)` so falling blocks arc dramatically off the cliff instead of clipping visibly through the sandstone or cypress trees.

---

## 4. Technical & Engineering Architecture (Godot 4.8 + Android)

### Engine Settings
- **Viewport:** `720 × 1280` portrait (`display/window/handheld/orientation = 1` Portrait), `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`.
- **Renderer:** `rendering/renderer/rendering_method = "gl_compatibility"` and `rendering_method.mobile = "gl_compatibility"`, `import_etc2_astc = true`.
- **3D Physics:** `physics/3d/physics_engine = "Jolt Physics"`, `velocity_steps = 10`, `position_steps = 4`, `sleep_velocity_threshold = 0.04`, `sleep_time_threshold = 0.35`, `physics_interpolation = true`. Strict `1:1:1` uniform scaling on all `CollisionShape3D` nodes.
- **GDScript Strictness:** Static typing (`untyped_declaration = 2`), tabs-only indentation, typed signals, verified via `gd_check.py` + `run_godot.py smoke`.

### Phase 3 Physics, Interpolation & Performance Safeguards
- **`Area3D` vs. `FREEZE_MODE_STATIC` Check:** API lookup on Godot 4.8 confirmed there is no `areas_detect_static_bodies` setting, **which does NOT by itself prove static-frozen `Area3D` overlap behavior in Jolt** — Phase 3 MUST run a dedicated live headless smoke test verifying `Area3D.body_entered` / `get_overlapping_bodies()` against both dynamic and `FREEZE_MODE_STATIC` `RigidBody3D` blocks.
- **Safe `physics_interpolation` & Perfect-Fit Micro-Snap:**
  - Never write raw `global_position` mid-simulation on an active dynamic `RigidBody3D`.
  - Apply any Perfect-Fit micro-centering snap **inside `_integrate_forces(state: PhysicsDirectBodyState3D)`** (or immediately after setting `freeze = true` and `FREEZE_MODE_STATIC`), and whenever teleporting/repositioning a node across frames (e.g., instant retry reset or initial drop spawn), **always set the transform FIRST, then call `reset_physics_interpolation()`**.
- **Rolling Freeze vs. Rendering Cost:**
  - Freezing settled stories `>= 5` floors below the summit (`freeze = true`, `freeze_mode = FREEZE_MODE_STATIC`) bounds **active Jolt physics solver cost** to `O(1)` (`<= 4` dynamic bodies), **not** draw calls or scene memory.
  - Before freezing floor `N - 5`, verify the entire top window (`N-4 .. N`) has fully settled (`|v| < 0.05`, `|ω| < 0.08`) so we never create a sudden shearing seam between a moving floor `N-4` and a freshly frozen floor `N-5`.
  - For very tall towers (`40+` floors), combine **depth fog** with **`visibility_range_end`** (distance culling) and/or **`MultiMeshInstance3D`** proxy slabs for distant submerged stories so draw calls stay low on budget Android GPUs.
- **Input Debouncing & Android Lifecycle:**
  - Strict state machine (`TITLE`, `AIMING`, `DROPPING`, `SETTLING`, `GAME_OVER`, `PAUSED`) rejects taps outside `AIMING`.
  - Handles `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_RESUMED`, and `NOTIFICATION_WM_GO_BACK_REQUEST` (`quit_on_go_back = false`).

### Storage, Self-Contained Godot & Save Architecture
- **Godot `_sc_` Mode:** Self-contained Godot mode keeps editor settings, shader/import caches, and export templates inside `<GODOT_HOME>\editor_data\` (GPU driver shader caches, `%TEMP%`, and the Android debug keystore remain at OS-default locations).
- **Android Save (`OS.get_name() == "Android"`):** Atomic JSON write (`save.tmp` → rename to `user://tower_to_galaxy_save.json`), schema-versioned (`"version": 5`).
- **Windows Desktop Save:** `res://.local_save/tower_to_galaxy_save.json` (gitignored, `.gdignore` protected).

### Phase 5 Android Export Strategy Note
- **Test non-Gradle debug `.apk` first:** Avoids Gradle/AGP version conflicts if Godot 4.8's built-in APK packager + `apksigner` work cleanly with our installed JDK (`C:\Program Files\Java\jdk-22`; note Android Studio's `jbr\bin\` is missing `java.exe`).
- **If Gradle is required** (for Play Store `.aab` bundles or native Android plugins), verify whether JDK 17 is needed if JDK 22 throws Gradle/AGP compatibility errors, and keep `GRADLE_USER_HOME` on your build cache drive.
- **Export Templates Check:** When installing Godot 4.8 export templates in Phase 5, check whether Android-only templates are offered vs. the full `.tpz` pack (installed into `<GODOT_HOME>\editor_data\export_templates\4.8.stable\`).

---

## 5. Folder Architecture
```text
<project_root>\
├── project.godot
├── icon.svg
├── .gitignore
├── docs\
│   └── DESIGN_AND_PLAN.md
├── sculta_src\
│   ├── scripts\                # parametric .sculta source files (Z-up)
│   └── previews\               # 4-view studio .png renders inspected before import
├── assets\
│   ├── models\                 # watertight Y-up .glb exports from Sculta (no Draco)
│   ├── audio\                  # normalized .ogg SFX & ambient loop (Phase 4)
│   ├── shaders\                # Compatibility-safe ring wave & glint shaders
│   └── third_party\            # MIT attributions
├── game\
│   ├── default_bus_layout.tres
│   ├── events.gd               # Autoload: typed signal bus
│   ├── save_manager.gd         # Autoload: desktop (.local_save) / Android (user://) JSON persistence
│   ├── audio_manager.gd        # Autoload (Phase 4)
│   └── palette_catalog.gd      # Material slot palette definitions & cache
├── spire\
│   ├── main.tscn / main.gd
│   ├── crane_rig.tscn / crane_rig.gd
│   ├── tower_block.tscn / tower_block.gd
│   ├── spire_camera.tscn / spire_camera.gd
│   ├── sky_mood.gd
│   └── vfx\
├── ui\
│   ├── safe_area_container.gd
│   ├── hud.tscn / hud.gd
│   └── theme\
├── tests\
└── builds\
```

---

## 6. Execution Roadmap
- **Phase 1 (Complete):** Environment/toolchain audit, local workspace skills + rules + MCP config on `D:`, initial `project.godot` + core autoloads + minimal boot scene verified via `gd_check.py` and `run_godot.py smoke`.
- **Phase 2A (Current Vertical Slice):** Author **3 models** (`pedestal.glb`, `block_terracotta.glb`, `block_archway.glb`), render 4-view `.png` previews in `sculta_src\previews\`, visually inspect, export watertight `.glb`s, import into Godot with full log scan, verify exact AABBs and canonical material slots.
- **Phase 2B (Complete — Ready for Visual Review):** Author remaining 5 assets (`block_lantern.glb`, `block_crown.glb`, `crane_hook.glb`, `sun_shard.glb`, `sky_pillar.glb`), fix `pedestal.glb` `compass_ring` / bollard clearance, set up local `sculta-bin`, verify all 8 `.glb` imports (`0` errors/warnings) and 7-slot palette override (`60/60` surfaces).
- **Phase 3:** Build playable core loop (pendulum gantry, Jolt drop & deterministic settle, Perfect snap via `_integrate_forces`, *Solar Resonance* tolerance bonus, rolling freeze with settle check, milestone crowns, camera tracking, 4-phase sky moods, palette-swapper runtime hook), verify zero errors via `gd_check.py` & `run_godot.py smoke`.
- **Phase 4 (Complete):** Safe-area responsive mobile HUD, floating score/combo popups, 3D impact spark & dust bursts, Android haptics, 9 procedural `.ogg` audio tracks (`111 KB` total), and desktop/Android persistent save & palette unlocks.
- **Phase 5 (Complete):** Automated QA, selective Godot 4.8 Android export templates inside `<GODOT_HOME>\editor_data\`, self-contained editor settings, `build-tools;36.1.0`, signed ARM64 debug APK (`26.83 MB`), verified live on **Moto G57 Power (Adreno 710, OpenGL ES 3.2 Compatibility)**.
- **Phase 6 (Complete — v0.6.0):** Fixed Moto G57 Power live-test findings (authoritative single-source Sun Shard sync between HUD and Game Over, immediate stale-pill clearing on modals, Floor 0 lower-altitude clouds/pillars + crisp score crest pill + lifted drop hint), single persistent 3D world state machine (`SPLASH → TITLE → MAP → PLAYING → PAUSED → GAMEOVER / VICTORY`), **Created by Jinsu J** branding (skippable Splash, orbiting live 3D Title screen, dynamic version signature, Settings & Credits), 3D beveled zero-jitter buttons, 13 geometric SVG icons, Visual Color-Swatch Workshop cards, rolling Game Over score, and signed ARM64 `v0.6.0` APK (`26.88 MB`).
- **Phase 7 (Complete — v0.7.0):**
  - **Sanctuary Campaign (4 Worlds / 16 Handcrafted Levels)** (`game/level_catalog.gd`) with `1★/2★/3★` persistence, 3 new watertight Sculta special blocks (`block_anchor.glb`, `block_prism.glb`, `1.85m` `block_obelisk.glb`), dynamic supporting-width physics math, Wind Gusts (strict mid-air cutoff on first contact), 5x Solar Overdrive + wind-compensated 3D guide beam, Workshop Power-Ups (`Chrono Calm` & `Golden Brace`), verified live on Moto G57 Power (Adreno 710).
- **Phase 7.5 (Current — v0.8.0): Pro Mobile UI/Typography Overhaul & Instant Arcade Modes:**
  - **Typography & Mobile Accessibility (`1 dp = 1.625 Godot px` on `1080×2400`):** Bundled static OFL **Outfit** `.ttf` weights (`SemiBold`, `Bold`, `ExtraBold`, zero `variation_embolden`) with `tnum` tabular numerals on scores/timers, hard `>= 22px` minimum font floor across the entire UI tree, `>= 78px` (`48dp`) minimum touch targets with `>= 14–16px` gaps, and WCAG-verified contrast (`#161B33` deep navy on gold `#F5C14E`, crisp white on dark navy/coral/deep teal).
  - **Icon-First Zero-Clutter UI:** 7 new dedicated geometric SVGs (`hourglass`, `shield`, `music`, `vibrate`, `bolt`, `lock`, `check`), 4-zone Hero Title Screen (`PLAY` hero CTA + `MODES` / `WORKSHOP` + top-right `80×80px` circular Settings), `88×88px` floating circular lower-left/lower-right Power-Ups with input isolation, visual zero-sentence Workshop cards with live shard-unlock refresh, 3 chunky `104×104px` Settings toggle tiles, and tabbed 1-World-at-a-time Campaign Map with **independent per-world openers** (`L1, L5, L9, L13` unlocked immediately).
  - **4 Instant Arcade Modes (`MODES` screen, all unlocked immediately):** **Endless Zenith**, **Gale Trial** (Wind Gusts from Floor 1), **Obelisk Precision** (`1.85m` Obelisks + `2x` score from Floor 1), and **Solar Blitz (60s)** (`+3.0s` per Perfect, `-5.0s` + instant reload per miss/tumble until `0.0s`).
- **Phase 8 (Complete — v1.0.0 Commercial Release Packaging):**
  - **Version Scheme (Monotonic Play Store Code):** `version/code = MAJOR * 10000 + MINOR * 100 + PATCH` → `v1.0.0` uses `version/code = 10000` (future patches increment cleanly: `1.0.1 = 10001`, `1.1.0 = 10100`, `2.0.0 = 20000`).
  - **Live-Phone UI Tightening:** Capped 2×2 Arcade Mode (`278px`) and Campaign Medallion (`266px`) heights vertically centered in safe area so `20:9` screens (`720×1600`) show zero vertical voids; locked Campaign levels keep `54px` numbers visible alongside an inline lock icon; unearned `★★★` star slots use crisp outlined `icon_star_empty.svg`; dedicated `icon_restart.svg` & `icon_grid.svg` replace reused Pause/GameOver icons; full-bleed modal scrim moved cleanly above gameplay `TopBar`; uniform `108×38px` Workshop active/equip/lock pills; `0.15s` `delta`-driven panel fade/scale transitions with zero blackouts over the live 3D spire.
  - **Expanded Procedural `.ogg` Audio Suite (19 Streams):** Added normalized Anchor slam, Solar Prism crystal chime, Solar Overdrive swell, Solar Blitz low-time tick & time-up cadence, sequential `1★/2★/3★` star-stamp chimes, Level Complete fanfare, and seamless crossfaded `sfx_wind_loop.ogg` routed through a dedicated looping `AudioStreamPlayer` (`WindGustLoop`, separate from the 8-voice SFX pool) with automatic duck/fade on Pause/GameOver/Title/Victory and leak-free `_exit_tree()` teardown.
  - **Android Adaptive Icon & Seamless Boot:** 4x-supersampled `launcher_foreground.png` (`432×432`, safe-circle margin), `launcher_background.png` (`432×432`), `launcher_monochrome.png` (`432×432`, Android 13+ themed), `launcher_legacy.png` (`192×192`), and `boot_splash_emblem.png` paired with `boot_splash/bg_color = #252A54` matching the `"A JINSU J GAME"` intro overlay.
  - **Release Hygiene & Private Signing:** Desktop palette hotkeys (`1/2/3`) guarded behind `OS.is_debug_build()`; `tests/`, `docs/`, `sculta_src/`, `.local_save/`, and `*.md` excluded from exports; release keystore kept strictly outside the project repository, passed interactively via Godot 4.8's `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` / `USER` / `PASSWORD` env vars (never stored in plaintext in `export_presets.cfg`; `export_credentials.cfg` gitignored).
- **Phase 8.5 (Complete — v1.0.0, `version/code = 10002`): Backdrop Overhaul, Particle Juice, Seamless Campaign Flow & Music Importer:**
  - **Concentric Non-Overlapping Backdrop (`spire/sky_backdrop.gd` + `solaris_cloud.gdshader`):** Clear inner sanctuary `r < 12.0m`, `12` rock islets strictly on `r = 15.5..21.5m` (`>= 28°` angular separation, Title Y-tops `<= -0.35m` below logo & Sun Shard), `22` clouds strictly on outer ring `r = 28.0..42.0m` (`>= 6.5m` radial clearance outside rocks), soft wrap-lit stylized cloud shader with Fresnel rim & horizon fog (`1` `MultiMeshInstance3D` draw call each, zero per-frame allocations, stateless climb wrapping), plus breathing sun-glow pulse, dual-harmonic star twinkle, and `7.5s` periodic shooting stars in `solaris_sky.gdshader`.
  - **Particle Juice & Magnetized Shard Fly-In:** Cached procedural soft-disc & 4-point star-spark textures (`ImpactBurstVfx`), radial sandstone dust wave on `block_anchor` slam, amber crystal burst on `block_prism`, rising spiral gold motes (`SummitAuraVfx`) during 3x *Solar Resonance* / 5x *Solar Overdrive*, falling block slip-trail (`TowerBlock._fall_trail`), island foliage motes (`PedestalIsland`), festive 48-quad Campaign Victory confetti fountain (`ConfettiFountainVfx`), and magnetized quadratic-Bezier HUD shard fly-in orbs (`Events.shard_flyin_requested`) popping the top-left `✦` pill on arrival.
  - **Seamless Campaign Auto-Flow & Unlock Polish:** `SaveManager.last_newly_unlocked_level` drives the `"UNLOCKED: LVL XX"` gold badge on Victory, a `3.5s` `ChronoArcRing` auto-continue countdown on `NEXT LEVEL` (cancelable cleanly on `REPLAY` / `MAP` / exit), and a 2-beat celebratory pulse on the newly unlocked medallion inside `WorldMapPanel`.
  - **Music Loop Pipeline (`import_bgm_loop.py`):** Added `assets/audio_raw/` (gitignored & export-excluded) + reusable equal-power cosine crossfade importer (`highpass=f=110`, 2-pass linear `-19 LUFS`, `<= -2.0 dBFS`, Vorbis `q=4`), converted Google-generated `bgm_sky_ambient.ogg` (`83.24s`) & `bgm_arcade_upbeat.ogg` (`80.05s`), set `Music` bus `-6.0 dB` + `BGM_BASE_DB = -2.0`.
- **Final Rebrand & Release Prep (`Tower to Galaxy v1.0.0`, `com.jinsuj.towertogalaxy`, `version/code = 10000`):**
  - Rebranded app name, package ID, save filename (`tower_to_galaxy_save.json`), Settings Credits (`Created & Designed by Jinsu J` / `Tower to Galaxy • v1.0.0`), Palette (`SUNSET`), Arcade Mode (`STAR BLITZ`), Campaign (`STARLIT COAST`, `Zephyr Peak`, `Galaxy Finale`), and HUD/callout terms (`Star Resonance`, `Galaxy Overdrive`, `Star Prism`, `Star Shards`) with zero visible `Solaris`/`Spire`/`Solar` strings remaining.
  - Preserved `solaris_sky.gdshader`, `sky_backdrop.gd`, both converted Google music loops, `default_bus_layout.tres`, and the `#000000` unified-crest boot splash untouched.
  - Built safe-zone-accurate watermark-free adaptive launcher icons (`launcher_background.png`, `launcher_foreground.png`, pure-white geometric vector `launcher_monochrome.png`, `launcher_legacy.png`) from `assets/icons_raw/app_icon_source.png` (gitignored & excluded from exports).
