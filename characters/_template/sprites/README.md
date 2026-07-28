# Sprites + SpriteFrames

Edit **`frames.tres`** in Godot (SpriteFrames dock):

1. Select an animation (`idle`, `run`, `jump`, `double_jump`, `fall`, `climb`, `shoot`, `melee`, `hurt`, `win`)
2. Add frames from PNGs here, or **Add frames from SpriteSheet**
3. Set **Speed (FPS)** and **Loop**

After copying `_template` into `characters/custom/<id>/`, open `frames.tres` once and save it so paths point at **your** folder (not `_template`).

## Expected loose PNGs

| File | Notes |
|------|--------|
| `idle.png` | standing |
| `run.png` | unlocks move (needs 2+ frames in `frames.tres`) |
| `jump.png` | unlocks jump |
| `double_jump.png` | unlocks double jump |
| `fall.png` | presentation |
| `climb.png` | unlocks ladder climb |
| `shoot.png` | unlocks shoot |
| `melee.png` | unlocks melee |
| `hurt.png` | presentation |
| `win.png` | presentation |

The loose `*.png` files are optional sources / one-frame fallbacks if `frames.tres` is missing. Template stubs are **1 frame** on purpose — add a second frame to unlock each move.

Import tip: select PNGs → Import → **Filter = Nearest** → Reimport.
