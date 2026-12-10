# Art Cohesion & Crouch Sprite Task for Codex CLI

## Part 1: Player Crouch Sprite (Reference `assets/sprites/player_rambo.png`)
Generate `assets/sprites/player_rambo_crouch.png` (**64x64** RGBA PNG, true transparent background alpha=0, facing RIGHT):
- Must match `assets/sprites/player_rambo.png` in exact Japanese arcade pixel-art style, proportions, red headband, olive vest, pants, and SMG.
- Pose: Rambo **kneeling / crouching low** on one knee, aiming his submachine gun forward (right), aligned to the bottom-center of the 64x64 frame so switching between standing and crouching looks seamless.

## Part 2: Unified Sunny Daytime City Street Master -> Separate Transparent Objects
To eliminate visual mismatch between buildings, road, and street props:
1. First generate ONE cohesive 2D side-scrolling Japanese arcade pixel-art **master street scene** (`assets/sprites/master_street_scene.png`, sunny clear blue sky, fluffy clouds, 3 varied-height urban buildings side-by-side with flat rooftops, sidewalk & asphalt road, a streetlight, a trash can, and a utility pole) so every element shares the **exact same lighting, palette, orthographic 2D side-view, and pixel density**.
2. Then cleanly separate/extract (or edit/cut out with exact matte removal and zero white/sky halo) each element into the following **1:1 scale-consistent** PNGs in `assets/sprites/`:
   - `assets/sprites/bg_city_sky.png` — **640x360** RGB/RGBA PNG (clear sunny sky, clouds, distant city skyline from the master scene).
   - `assets/sprites/ground_city.png` — **64x64** RGB/RGBA PNG (horizontally tileable sidewalk curb + asphalt road from the master scene).
   - `assets/sprites/building_low.png` — **128x72** RGBA PNG (low 1-2 story shop/building, flat walkable roof flush near top edge, **true transparent alpha=0** outside building).
   - `assets/sprites/building_mid.png` — **156x120** RGBA PNG (medium 3-story apartment building, flat walkable roof flush near top edge, **true transparent alpha=0** outside building).
   - `assets/sprites/building_tall.png` — **156x168** RGBA PNG (tall 4-5 story office building, flat walkable roof flush near top edge, **true transparent alpha=0** outside building).
   - `assets/sprites/prop_streetlight.png` — **48x112** RGBA PNG (**true transparent alpha=0** background, no halo).
   - `assets/sprites/prop_trashcan.png` — **32x36** RGBA PNG (**true transparent alpha=0** background, no halo).
   - `assets/sprites/prop_utility_pole.png` — **64x144** RGBA PNG (**true transparent alpha=0** background, no halo).

## Verification
After generating, run a quick Python/Pillow check to confirm:
- Every file exists at its exact dimensions.
- Every character, building, and prop PNG is `RGBA` and has transparent pixels (`alpha == 0`) on the background/corners with no leftover opaque backdrop.
Do NOT edit any `.gd` or `.tscn` files.
