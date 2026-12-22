# Controls — Alpha 1.0

All input is normalized through named actions in `project.godot`. Touch controls call `InputRouter` methods that feed the same actions/vectors used by keyboard and mouse. Controls follow a BGMI/GTA-style open-world layout: movement on the left, camera/look on the right, action buttons clustered near the right thumb.

## Movement

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | `WASD` | Left stick | Left virtual joystick |
| Sprint | `Shift` | L3 / left stick click | Push left stick beyond 0.85 radius |
| Jump | `Space` | A / Cross | Jump button |
| Dodge roll | `Alt` or `V` | B / Circle | Dodge button |
| Crouch (hold) | `Ctrl` or `C` | — | Crouch button |

Dodge grants brief invulnerability. Sprint and dodge consume stamina; low stamina triggers occasional panting and reduces sprint effectiveness.

## Camera / Combat

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Look / aim camera | Mouse move while aiming (hold RMB) | Right stick | Drag right-side look pad |
| Aim (ADS) | Hold Right Mouse Button | LT | Hold AIM button |
| Fire | Left Mouse Button | RT | Hold FIRE button |
| Reload | `R` | X / Square | Reload button |
| Weapon slots | `1` Pistol, `2` SMG, `3` Shotgun, `4` AR, `5` Sniper | — | — |
| Cycle weapon | Mouse wheel down | RB | WEAPON button |

The Neural Tamer is unlocked/cycled with the remaining weapon slot and uses Neural Collars as ammunition. It weakens small Aberrants instead of dealing lethal damage.

## Interaction and survival

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Interact | `E` | A / X (context) | INTERACT button |
| Medkit | `Q` | D-pad up | Medkit quick icon |
| Energy drink / water / tactical drink | `F` | D-pad down | Drink quick icon |
| Tame weakened Aberrant | `T` | D-pad left | TAME button |
| Cycle pet command Follow/Attack/Guard | `G` | D-pad right | COMMAND button |

Interact covers doors, lockers, chests, crates, pickups, workbench/kiosks and zone gates. The on-screen prompt appears only when a nearby node in the `interactable` group is in range.

## Menus

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Main menu | `Tab` or `I` | Start | Top menu button |
| Pause / settings | `Esc` | Back/Select | Pause button |

Menu tabs: Skill Points, Player Gear, Pet Gear, Custom Store, Settings. Settings contains graphics presets, bus volumes, touch-control toggle, save and delete-save actions.

## Test notes

- PC uses a third-person look mode: hold **RMB** to look/aim (mouse captured) and release to free cursor for UI.
- Touch uses a right-side **look pad** (drag to rotate camera) like BGMI, plus dedicated AIM/FIRE/JUMP/DODGE buttons.
- Virtual sticks/pad support mouse dragging on PC so touch controls can be tested without a device.
- If two inputs compete, keyboard/mouse digital input wins when a key is pressed; otherwise the last virtual input value is used.
