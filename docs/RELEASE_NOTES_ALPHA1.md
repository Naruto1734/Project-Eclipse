## Project Eclipse / The Ashfall Breach — Alpha 1.0

First playable alpha of the Godot 4 Mobile-renderer 3D action-survival RPG.

### Included

- Four maps: `Subway_SafeHouse` → `Ashfall_Outskirts` → `District_1_Ruins` → `Lab_Checkpoint_Arena`.
- Touch controls, PC keyboard/mouse and gamepad routed through one InputMap action set.
- Combat, dodge i-frames, Aberrant taming, pet commands, modular three-form bosses.
- Skills, gear, weapon upgrades, JSON save/load, ad-free custom store and Low/Medium/High graphics presets.
- Procedural geometry and synthesized audio, so the game runs with no external assets.

### Build notes

- `project_eclipse_alpha1.apk` — Android 12+ (API 31+), arm64-v8a, **unsigned release/test build**. Install with `adb install -r` after enabling unknown sources, or sign it with your own keystore for distribution.
- `ProjectEclipseAlpha1.ipa` — **unsigned iOS export**. It cannot be installed on a device as-is; on a Mac, sign it with your Apple Developer certificate and provisioning profile, or re-export from Godot with signing configured.

### Known limitations

- Placeholder art/audio; the `assets/` folders are import-ready slots for final production files.
- Store purchases are sandbox-only; no real billing SDK.
- No ads by design.
- The IPA is unsigned because no Apple signing certificate or provisioning profile was provided.

Full documentation is in the repository: `README.md`, `docs/API_CONTRACT.md`, `docs/CONTROLS.md`, `docs/AUDIO_CUE_MAP.md`, `docs/MANUAL_GODOT_STEPS.md` and `docs/FILE_MANIFEST.md`.
