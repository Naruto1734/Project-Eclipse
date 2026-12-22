# Project Eclipse / The Ashfall Breach — Alpha 1.0

Godot 4.x mobile-first 3D action-survival RPG scaffold. Alpha 1.0 runs with procedural geometry and synthesized audio fallbacks, plus wired texture/model/audio banks generated for a 500 MB+ export.

## Scope

- Four discrete maps: `Subway_SafeHouse`, `Ashfall_Outskirts`, `District_1_Ruins`, `Lab_Checkpoint_Arena`.
- Touch HUD plus PC keyboard/mouse through one named InputMap action set.
- Health, stats, inventory, weapons, Aberrant AI, pet commands and modular boss phases.
- Low/Medium/High material/texture and post-FX presets; Mobile renderer on Android, Compatibility renderer on iOS for pre-A12 devices such as iPhone 7.
- Manifest-wired textures, zone model slots, six-way audio variations and generated 500 MB+ asset banks.
- JSON save/load, skills, player/pet gear, weapon upgrades and an ad-free Custom Store with simulated purchase hooks.
- Full `AudioManager`/`AudioDatabase` bus architecture with procedural fallbacks for every documented cue.

## Mobile release variants

The `alpha-1.0` release publishes two unsigned iOS IPAs with different bundle identifiers, so both can be installed side by side:

- `ProjectEclipseAlpha1_iOS15.ipa` — **Alpha 1.0 for iOS 15**; Compatibility renderer for iPhone 7 / iOS 15.8.8 and other pre-A12 devices.
- `ProjectEclipseAlpha1_A12Plus.ipa` — **A12+ Mobile**; Mobile/Metal renderer for iPhone XS/XR and newer.

Both declare iOS 15.0 as the minimum version with no upper bound. Android keeps the Mobile renderer.

## Run

1. Install Godot 4.3 or newer.
2. Open `project.godot` in Godot.
3. Press **Play**. The title screen offers New Game, Continue and Settings.
4. For touch testing, enable mobile-style controls from HUD → Settings → Touch Controls, or run on a device.

The source checkout runs without the large banks; CI generates them before mobile export. See `docs/MANUAL_GODOT_STEPS.md` for exact asset drop paths and manual export instructions.

## Map flow

| Map | Purpose |
| --- | --- |
| `Subway_SafeHouse` | Safe prologue, movement/door/locker tutorial, starter pistol, bandage, energy drink. No enemies. |
| `Ashfall_Outskirts` | Ruined street, cover, loot, two aggressive Ash-Pups and one weakened pup for the first Neural Collar tame. |
| `District_1_Ruins` | Semi-open hub with enterable buildings, rooftop/alley loot, roaming Aberrants, workbench, kiosks and Custom Store. |
| `Lab_Checkpoint_Arena` | Sealed boss arena. Vorgath first; Director Aris Thorne → The Husk → Sovereign of Ash after progression. |

## Input summary

| Action | PC | Touch |
| --- | --- | --- |
| Move | `WASD` | Left virtual stick |
| Sprint | `Shift` | Push stick past outer ring |
| Jump | `Space` | Jump button |
| Dodge | `Alt` / `V` | Dodge button |
| Look / aim | Hold RMB + mouse | Drag right-side look pad |
| Fire | LMB | Fire button |
| Reload | `R` | Reload button |
| Weapon slots | `1`–`5` / wheel | Weapon cycle button |
| Interact | `E` | Context button |
| Medkit / drink | `Q` / `F` | Quick-tap icons |
| Tame / command | `T` / `G` | Tame / Command buttons |
| Menu | `Tab` or `I` | Top menu button |

Full details live in `docs/CONTROLS.md`.

## Important files

- `project.godot` — renderer, autoloads and all named InputMap actions.
- `CLAUDE.md` — build rules and canonical story/system requirements.
- `docs/API_CONTRACT.md` — exact interfaces used across subsystems.
- `docs/MANUAL_GODOT_STEPS.md` — editor-only asset/import/export work.
- `docs/FILE_MANIFEST.md` — file-by-file explanation.
- `docs/AUDIO_CUE_MAP.md` — audio cue slots and fallback policy.
- `export_presets.cfg` — Android 12+ and iOS 15+ (through current iOS) presets.

## Monetization

No ads of any kind. `StoreManager` sells cosmetic skins, pet bundles, starter packs and future expansion unlocks through a sandbox purchase adapter. Replace only the adapter hooks with a real store SDK when ready.

## Save data

`user://eclipse_alpha1_save.json` stores player state, progression, inventory, graphics preset and owned store products. Use Settings → Delete Save to reset Alpha progress.
