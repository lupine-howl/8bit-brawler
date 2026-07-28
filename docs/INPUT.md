# Input bindings

Registered at boot by autoload `InputMapSetup` (`scripts/game/InputMapSetup.gd`).

Action names: `p{n}_left`, `p{n}_right`, `p{n}_up`, `p{n}_down`, `p{n}_jump`, `p{n}_melee`, `p{n}_shoot` for `n` in 1…4.

| Player | Device | Move | Jump | Melee | Shoot |
|--------|--------|------|------|-------|-------|
| P1 | Keyboard | WASD | Space | J | K |
| P2 | Keyboard | Arrow keys | Enter | `,` | `.` |
| P3 | Gamepad 0 | D-pad + left stick | A | X | B |
| P4 | Gamepad 1 | D-pad + left stick | A | X | B |

Gamepad button labels follow Xbox-style indices (`JOY_BUTTON_A/B/X`). Stick deadzone for actions: `0.5`.

To change bindings for class demos, edit `InputMapSetup.gd` (or override actions in Project Settings → Input Map after boot — note the autoload rebuilds its actions each launch).
