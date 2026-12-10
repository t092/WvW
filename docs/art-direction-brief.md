# Art Direction Brief — VwV (Japanese Arcade City Edition)

- **Engine & Renderer:** Godot 4.7.2 (`gl_compatibility`), nearest-neighbor texture filtering (`default_texture_filter=0`).
- **Resolution:** Native `640x360` viewport scaled 2x to `1280x720`.
- **View & Style:** **Japanese arcade video game pixel-art style** (16-bit/32-bit classic SNK/Capcom run-and-gun aesthetic): expressive proportions, dynamic stances, cel-like 2-3 tone pixel shading, crisp 1px dark outlines (`#14101c`), vibrant readable colors.
- **Setting & Lighting:** **Bright, clear sunny daytime city** (`#5ec8ff` to `#bfeaff` clear sky, crisp white cumulus clouds, warm sunlight, clean shadows).
- **Characters (RGBA PNGs, true transparent background, facing RIGHT):**
  - **Player (Rambo):** Japanese arcade action hero, red headband with flowing tails, muscular, olive tactical tank top, ammo belt, combat boots, holding SMG.
  - **Enemy Soldiers (3 variants):** Consistent **yellow military uniform** & helmet/cap, Japanese arcade proportions, differentiated by **Pistol**, **SMG**, and **RPG**.
  - **Boss (Gatling Muscle Soldier):** Larger `128x128` Japanese arcade boss sprite, **shirtless** muscular torso, **crossed brass ammo belts**, **camouflage shorts**, holding a massive **Gatling minigun**.
- **City Environment & Props:**
  - **Background (`bg_city_sky.png`):** Clear sunny daytime sky, fluffy clouds, distant city skyline silhouettes in soft atmospheric blue.
  - **Ground (`ground_city.png`):** Urban sidewalk curb + asphalt road tile.
  - **Buildings (`building_low.png`, `building_mid.png`, `building_tall.png`):** Varied-height Japanese/urban city buildings (shops, apartments, concrete office/brick buildings) with windows, AC units, awnings, and flat walkable rooftops.
  - **Roadside Props (RGBA transparent):** Streetlight (`prop_streetlight.png`), trash can (`prop_trashcan.png`), utility/telephone pole (`prop_utility_pole.png`).
