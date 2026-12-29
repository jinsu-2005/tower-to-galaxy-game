# Contributing to Tower to Galaxy

Thanks for your interest in **Tower to Galaxy**! Contributions, bug reports, and tuning suggestions are welcome.

## Reporting Bugs

Please open a GitHub Issue and include:
1. **Device model & Android version** (e.g., Android 15, ARM64).
2. **Game version** (shown on the Title footer and inside Settings, e.g., `v1.0.0`).
3. **Mode / Level** (e.g., Campaign World 2 Level 7, Star Blitz, Endless Zenith).
4. **Exact steps to reproduce** and what happened vs. what you expected.
5. **Logcat excerpt** (if reporting a crash or visual bug on Android):
   ```sh
   adb logcat -d -s godot AndroidRuntime:E
   ```

## Code Style & Engineering Standards

- **Engine:** Standard **Godot 4.8** + **GDScript** (`gl_compatibility` renderer, **Jolt Physics 3D**).
- **Strict static typing:** The project enforces `gdscript/warnings/untyped_declaration = 2`. Always declare explicit parameter, return, and variable types (`var x: float = 0.0`, `:=` where unambiguous).
- **Indentation:** Tabs only inside `.gd` scripts (matching Godot conventions).
- **Physics hygiene:**
  - Never apply non-uniform scaling to `CollisionShape3D` nodes — configure shape extents directly.
  - When repositioning a node across frames, set its transform **before** calling `reset_physics_interpolation()`.
  - Apply active physics snaps inside `_integrate_forces()`.
- **Frame-rate independence:** Drive all camera orbits, UI animations, particles, and timers via `delta`.
- **Android hygiene:** Respect `DisplayServer.get_display_safe_area()` converted to viewport coordinates, keep interactive controls `>= 78×78 px`, and maintain high text contrast (dark navy `#161B33` on gold `#F5C14E`).
- **Assets & licensing:** Do not submit copyrighted audio, fonts, or textures without a GPL-compatible or permissive license documented in `assets/third_party/ATTRIBUTIONS.md`. Never enable Draco compression on `.glb` models.

## Local Verification Before Opening a Pull Request

Run Godot's headless import, static GDScript check, and all 5 automated QA suites before submitting changes:

```sh
# 1. Headless asset & UID import (confirm 0 errors, 0 warnings)
godot --headless --path . --import

# 2. Static GDScript syntax & typing check (if using EL4CTEO godot-gdscript tools)
python gd_check.py .

# 3. Automated gameplay, UI & safe-area suites
godot --headless --path . res://tests/test_hud_safe_area.tscn
godot --headless --path . res://tests/test_phase3_gameplay.tscn
godot --headless --path . res://tests/test_phase6_flow.tscn
godot --headless --path . res://tests/test_phase7_campaign.tscn
godot --headless --path . res://tests/test_phase75_modes.tscn
```

Keep PRs focused and small, describe what changed and how you verified it, and avoid modifying unrelated scenes or assets.
