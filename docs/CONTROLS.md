# Controls — Alpha 1.0

All input is normalized through named actions in `project.godot`. Touch controls call `InputRouter` methods that feed the same actions/vectors used by keyboard and mouse.

## Movement

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | `WASD` | Left stick | Left virtual joystick |
| Sprint | `Shift` | Left stick click | Push left stick beyond 0.85 radius |
| Dodge roll | `Space` | B | Dodge button |
| Jump (extra) | `J` | Y | Optional touch button if enabled |
| Crouch (extra) | `Ctrl` or `C` | — | Optional touch toggle |

Dodge grants brief invulnerability. Sprint and dodge consume stamina; low stamina triggers occasional panting and reduces sprint effectiveness.

## Combat

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Aim | Hold right mouse | Left trigger | Aim stick / Aim button |
| Fire | Left mouse | Right trigger | Fire button |
| Reload | `R` | X | Reload button |
| Weapon slots | `1` Pistol, `2` SMG, `3` Shotgun, `4` AR, `5` Sniper | — | Cycle button |
| Cycle weapon | Mouse wheel down | Right shoulder | Cycle button |

The Neural Tamer is unlocked/cycled with the remaining weapon slot and uses Neural Collars as ammunition. It weakens small Aberrants instead of dealing lethal damage.

## Interaction and survival

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Interact | `E` | A | Context button |
| Medkit | `Q` | D-pad up | Medkit quick icon |
| Energy drink / water / tactical drink | `F` | D-pad down | Drink quick icon |
| Tame weakened Aberrant | `T` | D-pad left | Tame button |
| Cycle pet command Follow/Attack/Guard | `G` | D-pad right | Command button |

Interact covers doors, lockers, chests, crates, pickups, workbench/kiosks and zone gates. The on-screen prompt appears only when a nearby node in the `interactable` group is in range.

## Menus

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Main menu | `Tab` or `I` | Start | Top menu button |
| Pause / settings | `Esc` | Back/Select | Pause button |

Menu tabs: Skill Points, Player Gear, Pet Gear, Custom Store, Settings. Settings contains graphics presets, bus volumes, touch-control toggle, save and delete-save actions.

## Test notes

- Mouse cursor stays visible until aiming; right mouse enters aim mode.
- Virtual sticks support mouse dragging on PC so touch controls can be tested without a device.
- If two inputs compete, keyboard/mouse digital input wins when a key is pressed; otherwise the last virtual stick value is used.
