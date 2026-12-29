# Third-Party Asset Attributions — Tower to Galaxy

## Game Engine
- **Godot Engine 4.8** — https://godotengine.org/
- **License:** MIT License (with Jolt Physics 3D included in Godot 4.8)

## Typography
- **Outfit Font Family (SIL Open Font License 1.1)**
  - Bundled Files: `assets/fonts/Outfit-SemiBold.ttf`, `assets/fonts/Outfit-Bold.ttf`, `assets/fonts/Outfit-ExtraBold.ttf`
  - Source: https://github.com/Outfitio/Outfit-Fonts (via Google Fonts)
  - License: SIL Open Font License 1.1 (`assets/third_party/OUTFIT_OFL.txt`)

## Procedural 3D Assets, Shaders, UI Icons & SFX
- **3D Models (`.glb`):** Authored procedurally for *Tower to Galaxy* using **Sculta (`sculta-3d` 0.5.1)** with zero external textures and zero Draco compression.
- **Shaders & Vector Icons:** Original GLSL shaders (`solaris_sky.gdshader`, `solaris_cloud.gdshader`) and 21 geometric SVG UI icons authored specifically for this project.
- **Sound Effects (`.ogg`):** 21 original procedural sound effects and seamless wind-gust loop synthesized programmatically and normalized via FFmpeg.

## AI-Assisted Concepting & Music Loops
- **Launcher Icon Artwork:** Refined from an AI-assisted concept illustration into watermark-free adaptive foreground/background/legacy layers, paired with an original pure-white geometric monochrome vector silhouette for Android 13+ Material You themed icons.
- **Background Music Loops (`bgm_sky_ambient.ogg`, `bgm_arcade_upbeat.ogg`):** Processed from AI-assisted instrumental tracks into seamless equal-power crossfaded Vorbis loops (`highpass=f=110`, normalized to `-19 LUFS`, peak `<= -2.0 dBFS`, `Music` bus `-6.0 dB`).
