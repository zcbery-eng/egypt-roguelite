# ART DIRECTION

The game uses pixel art. The Game Design Document defines the mood: dark fantasy with vibrant mythological accents. This document defines how to draw it. The player and the undead warrior are the references.

## 1. PIXEL GRID

- One art pixel is 3x3 screen pixels, so the 1920x1080 base screen is 640x360 art pixels.
- Set sprites to a scale of 3 with nearest-neighbor texture filtering.
- Never mix scales, and never rotate or stretch a sprite in the engine. Draw rotated frames instead.

## 2. CHARACTERS

- Human-sized characters are about 48 art pixels tall, not counting raised weapons.
- Draw characters facing right. The game mirrors them.
- Use a one-pixel dark outline around the whole character, never pure black.
- Light comes from the front and above. Use about three shades per material.
- Keep one bright accent per character, such as the warrior's turquoise eyes.
- Weapons must be readable at game size. Make blades thicker than is realistic.

### The Player

- Wears a jackal mask, a lapis and gold kilt, gold armor and a turquoise scarf.
- The scarf shows movement: it streams back when running or dodging, hangs when rising and flies up when falling.
- The player's slashes are turquoise. Enemy slashes are gold.

## 3. PALETTE

The shared palette is in `Assets/pixel_art/pixel_canvas.js`. Add a color only when no existing one works.

| Use | Colors, light to dark |
|---|---|
| Outline | `#1a1210` |
| Gold | `#f7dca0` `#f6d67c` `#d9a441` `#8f6426` |
| Bronze | `#b5803f` `#6d4621` |
| Linen | `#dcc79a` `#b39a6e` `#77613f` |
| Bone | `#eadfbd` `#a8966f` |
| Lapis | `#2f57a0` `#182e5c` |
| Spirit light | `#5ff2e2` `#1f8f8a` |
| Crimson cloth | `#a82a38` `#64161f` |
| Skin | `#a0623c` `#74422a` `#4a291b` |
| Jackal mask | `#8a82a3` `#5a5369` `#322d3d` |
| Crocodile hide | `#8f9a4a` `#5f6b32` `#39431f` |
| Turquoise cloth | `#35b5ad` `#1f8f8a` `#17595c` |

Keep rooms darker and less saturated than characters. Save bright turquoise and gold for enemies, magic and rewards.

### Rooms

- Surfaces the player can stand on are light sandstone or gold with a bright top edge. Heavy structure is darker.
- The far wall, columns and wall paintings stay very dark and low in contrast, so characters and platforms stand out.
- Torches give warm pools of light on the far wall only. They never light or hide characters.
- Every door is the same gold doorway. The way in is shut with stone. The way on is an open passage with warm light at its far end, fading toward the player. Only the last door of a floor holds the turning turquoise spiral. The oasis has its own portal: the same spiral in an overgrown arch.
- Red is reserved for danger, such as a trap about to strike.
- The exit uses bright spirit light, so it can be recognized from a distance.
- The sanctuary is the one place under the open sky: a calm oasis at dusk, with waterfalls and falling sand on both sides. Leave wide gaps between the things players use, and keep the dunes behind them dark.
- What players use in the oasis looks grown over rather than built: rounded, weathered sandstone with gold inlay, ivy, grass at its foot, and turquoise light. Something waiting to be taken floats and is lit; when it is gone or locked, the light dims.
- Oasis plants are blue lotus and feathery papyrus, drawn by `plants.js`. Leave a few empty columns beside a plant so it can sway.

| Use | Colors, light to dark |
|---|---|
| Sandstone | `#cfaa70` `#a07c4e` `#7d5f3c` `#5f472e` `#422f1e` |
| Heavy structure | `#443425` `#33271c` `#241b14` |
| Columns | `#3a2e23` `#2b221a` `#1f1814` |
| Far wall | `#221b17` `#1c1613` `#16110f` |
| Temple: wet stone | `#a3b8a2` `#6f9187` `#4a6c69` `#2f4a4c` |
| Temple: structure | `#2a4346` `#1f3336` `#172629` `#0e181b` |
| Temple: columns | `#20393e` `#192c31` |
| Temple: far wall | `#14242b` `#111d23` `#0c161b` |
| Judgement: black marble | `#6f6880` `#484257` `#312d3e` `#211e2b` |
| Judgement: columns | `#2b2738` `#201d2b` |
| Judgement: far wall | `#1b1824` `#15121c` `#0f0d15` |
| Oasis: dusk sky, low to high | `#b9764e` `#9a5748` `#78444f` `#573752` `#3a2c52` `#252348` `#171a38` `#0f1228` |
| Oasis: dunes and pyramids | `#7a4a4c` `#4f3546` `#3e2b3d` `#2b2030` |

The temple follows the same rules in cold colors: pale wet stone to stand on, turquoise lamps instead of torches. Water is drawn in front of everything in it, but warnings above enemies stay in front of the water.
| Wall paintings | `#3d2c1d` `#1d3436` `#3c201c` |
| Danger and flame | `#ff9a3c` `#e8483c` `#a82a38` |

### Interface

- Announcements open under a small winged sun, like the ones painted on the tomb walls, over a soft shadow instead of a box. Death uses the same sun, setting red. Golden light marks a blessing; turquoise light marks spirits and portals.
- Each god has a round medallion: gold rim, dark blue field (linen for Anubis) and one clear symbol. It is dim while the blessing is not ready. Turquoise sparks mean a hit was blocked. Draw them with `node Assets/pixel_art/blessings.js game`.

- Use the same pixel size, outline and gold, lapis and turquoise as the characters.
- Health is crimson. Lost health shows in pale gold for a moment, then drains.
- Enemy health bars appear only after a hit. Show bars, not numbers.

## 4. ANIMATION

- Gameplay decides timing. Frames follow the state's progress, so retuning an attack never desynchronizes its animation.
- The player falls face down, turns into spirit light, and gets up from the same pose in the sanctuary. Low poses are drawn by `drawLow()` in `player.js`.
- An attack needs a warning pose with a clearly different silhouette, a slash arc that matches its real reach, and a visible recovery.
- Walk frames follow distance traveled, so feet do not slide.
- Scarabs are lapis and gold, and turn red while gathering and rushing.
- The crocodile is olive green with a gold collar. In hiding, only its eyes keep their color; the rest is a murky shape under the water. Its eye glows red before a lunge.
- The temple priest wears a crocodile mask, pale robes and a gold and lapis headcloth. Water gathers at the tip of its staff before a bolt.
- Petsuchos is a crocodile in Sobek's crown: horns, a red sun and two plumes, with a gold and lapis collar. Its eyes glow red before every attack.
- Anubis is black-skinned and about twice the player's height, with gold and lapis, a linen kilt and a staff-blade. The blade glows red before each strike. His shadow is violet, and only its warning is red. Violet smoke marks where he leaves and arrives.
- Hits flash the sprite white. A reddish tint means an enemy cannot be staggered.
- A faded player cannot be hit.
- Undead collapse into linen and sand. The player dissolves into spirit light and leaves the mask behind.

The undead warrior uses 4 idle, 8 walk, 4 warning, 2 strike, 4 recovery, 3 stagger and 5 death frames. The player has 76 frames; every attack also has an airborne version. Each weapon has its own player sheet with the same rows and frame counts.

## 5. FILES

- A sprite sheet has one animation per row and equal-sized frames, with the body centered and the feet at the bottom.
- Sheets live beside the scene that uses them. Their sources live in `Assets/`.
- `player.js` and `undead_warrior.js` in `Assets/pixel_art/` draw the sheets from posable parts, and `tomb.js` draws the tomb rooms, platform and trap. Run them with Node after editing:

```text
node Assets/pixel_art/undead_warrior.js game/enemies/undead_warrior/undead_warrior.png
node Assets/pixel_art/scarab_swarm.js game/enemies/scarab_swarm/scarab_swarm.png
node Assets/pixel_art/crocodile.js game/enemies/crocodile/crocodile.png
node Assets/pixel_art/temple_priest.js game/enemies/temple_priest/temple_priest.png game/enemies/temple_priest/water_bolt.png
node Assets/pixel_art/anubis.js game/enemies/anubis/anubis.png
node Assets/pixel_art/judgement_hall.js game
node Assets/pixel_art/tomb_guardian.js game
node Assets/pixel_art/player.js khopesh game/player/player_khopesh.png
node Assets/pixel_art/player.js daggers game/player/player_daggers.png
node Assets/pixel_art/player.js spear game/player/player_spear.png
node Assets/pixel_art/weapons.js game
node Assets/pixel_art/sanctuary.js game
node Assets/pixel_art/oasis.js game
node Assets/pixel_art/notice.js game
node Assets/pixel_art/tomb.js game
node Assets/pixel_art/temple.js game
node Assets/pixel_art/sobek_hall.js game
node Assets/pixel_art/sacred_crocodile.js game/enemies/sacred_crocodile/sacred_crocodile.png
node Assets/pixel_art/hud.js game/ui/player_health_frame.png
node Assets/pixel_art/fonts.js game
node Assets/pixel_art/pause_menu.js game
```

## 6. TEXT

- The game has its own two fonts, drawn in `Assets/pixel_art/fonts.js`: `text.ttf` for reading and `heading.ttf` for titles and names.
- `game/ui/game_theme.tres` applies them everywhere. Give a label the `Heading` type variation to use the heading font.
- Never set a font size. The theme's size of 30 makes one font pixel match one art pixel.
- Headings have capitals only, plus digits and `! ? . , : ' -`. Add other characters to the script when needed.
