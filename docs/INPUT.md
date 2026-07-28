# Input bindings

Registered at boot by autoload `InputMapSetup` (`scripts/game/InputMapSetup.gd`).

Action names: `p{n}_left`, `p{n}_right`, `p{n}_up`, `p{n}_down`, `p{n}_jump`, `p{n}_melee`, `p{n}_shoot` for `n` in 1…4.

## Primary devices

| Player | Device | Move | Jump | Melee | Shoot |
|--------|--------|------|------|-------|-------|
| P1 | Keyboard | WASD | Space | J | K |
| P2 | Keyboard | Arrow keys | Enter | `,` | `.` |
| P3 | Gamepad 0 | D-pad + left stick | A | X | B |
| P4 | Gamepad 1 | D-pad + left stick | A | X | B |

Gamepad button labels follow Xbox-style indices (`JOY_BUTTON_A/B/X`). Stick deadzone for actions: `0.5`.

## Keyboard fallbacks (no pads)

Unique keys so all four can be tested on one keyboard:

| Player | Move | Jump | Melee | Shoot |
|--------|------|------|-------|-------|
| P3 | T/F/G/H (up/left/down/right) | R | C | V |
| P4 | I/U/;/O (up/left/down/right) | P | `[` | `]` |

Primary pad bindings still work when controllers are connected.

To change bindings for class demos, edit `InputMapSetup.gd` (the autoload rebuilds its actions each launch).
