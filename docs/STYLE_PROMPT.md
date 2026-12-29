# Solaris Spire — Visual Style Reference Prompt (`style_reference.png`)

> **Target Output:** `docs/style_reference.png` (`9:16` portrait).
> **Pipeline Guarantee:** Every shape, proportion, material finish, and lighting cue maps directly to our 8 existing watertight Sculta `.glb` assets + Godot 4.8 `gl_compatibility` (OpenGL ES 3.0) rendering with zero surface textures.

---

## 1. Tightened Image Generation Prompt (`9:16` Portrait)

```text
Vertical 9:16 mobile 3D video game screenshot composition of a vibrant Mediterranean architectural tower-stacking game in the clean minimalist geometric low-poly art style of Monument Valley. Elevated three-quarter perspective camera looking at a solar-observatory tower built on a floating sanctuary island against a glowing coral-sunset-to-violet-twilight sky. Pure untextured solid-color low-poly 3D game rendering with razor-clean architectural chamfers, smooth matte stone surfaces, satin ceramic accent bands, bright polished gold brass trim, warm chestnut wood details, faceted green foliage, and softly glowing warm amber lantern windows. Every stacked story has a completely flat square top deck.

Lower third: A floating chamfered-square sanctuary island with a flat sunlit ivory top deck, an inlaid polished-gold circular compass ring framing the tower base, a bright sunset-coral rim, four short ivory-and-gold corner bollards with tiny glowing amber orbs, and compact coral side planters with faceted low-poly green cypress cones. Underneath hangs a faceted tapered sandstone rock spire sliced by one horizontal sunset-coral mineral band, flanked by two tiny floating rock shards and tipped with a small gold cone.

Center: Five distinct, crisp, flat-topped square architectural stories stacked cleanly atop the island with playful alternating accent colors and slight natural alignment variety:
- Floor 1: Sunlit ivory walls, three deeply recessed glowing amber rectangular windows with thin gold frames, and a bright sunset-coral top cornice band.
- Floor 2: Ivory walls with two deep rounded Romanesque arches framing glowing amber windows, a slender gold center pillar, and bright Aegean teal corner trim.
- Floor 3: Open lantern gallery with broad glowing amber glass bays behind slim gold vertical bars, ivory corner piers, and a vibrant marigold gold top frieze.
- Floor 4: Twin recessed arched windows with coastal azure blue corner trim and gold upper band.
- Floor 5: Slightly wider ceremonial crown deck belted top and bottom by bold polished-gold cornice bands, with a sunset-coral frieze and four small arched glowing amber windows.

Upper third: Hanging on a thin vertical golden cable from the top center at a gentle 8-degree swing is a mechanical brass astrolabe crane hook with concentric gold rings orbiting a tiny glowing amber sphere and a wooden spreader bar gripping a 6th suspended Aegean-teal lantern story mid-air, ready to drop.

Background & Lighting: One small glowing golden-amber diamond crystal with a gold ring floats near the upper tower. Five smaller distant floating faceted sandstone pillars recede into soft atmospheric haze on the sides, surrounded by clean stylized low-poly clouds tinted peach-gold on top and lavender underneath, plus sparse floating golden dust motes. Warm peach-apricot horizon blending smoothly into coral-rose, dusk violet, and starry twilight indigo at the top. Strong warm golden directional sunlight from the upper front-left casts crisp shadows while cool lavender-blue ambient sky light tints all shaded faces violet-blue. Clean real-time 3D game look, vibrant harmonious colors, completely free of HUD, UI, text, buttons, or logos.
```

---

## 2. Godot 4.8 `PaletteCatalog` Hex Reference (Default Sunlit Palette)

| Canonical Material Slot | Target Hex | Roughness / Metallic | Notes |
| :--- | :--- | :--- | :--- |
| `stone_primary` | `#FFF4E3` | `0.85` / `0.00` | Warm sunlit ivory |
| `stone_shadow` | `#DEC6AA` | `0.90` / `0.00` | Warm sandstone |
| `metal_brass` | `#F5C14E` | `0.26` / `0.85` | Bright polished gold |
| `wood_cedar` | `#9E5634` | `0.75` / `0.00` | Rich warm chestnut |
| `foliage_moss` | `#45A859` | `0.80` / `0.00` | Vibrant sunlit green |
| `lantern_glass` | `#FFE694` + `#FFB347` emission | `0.18` / `0.05` | Emission `0.75` baseline → `2.2` on 3+ *Solar Resonance* |
| `accent_ceramic` (per-floor rotation) | `#EB6350` Coral · `#2CA8A4` Teal · `#F4AC3B` Marigold · `#3F84C8` Azure · `#DC5F84` Rose | `0.46` / `0.05` | Rotates across consecutive floors |

---

## 3. Phase 3 Technical Note: Custom 4-Stop Sky Shader (`gl_compatibility`)
Built-in `ProceduralSkyMaterial` provides a clean two-tone sky-to-horizon gradient, not a 4-stop sunset band with subtle zenith stars. In **Phase 3**, we will author a lightweight native `shader_type sky` (`assets/shaders/solaris_sky.gdshader`) driving smooth 4-stop vertical gradients (**Horizon → Lower Band → Upper Dusk → Zenith**) + subtle twinkling zenith stars + sun disc glow, 100% compatible and fast on Android OpenGL ES 3.0 (`gl_compatibility`).
