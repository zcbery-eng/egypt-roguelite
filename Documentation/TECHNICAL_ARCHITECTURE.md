# TECHNICAL ARCHITECTURE & DEVELOPMENT BLUEPRINT

Version: 0.1

## 1. DEVELOPMENT ENVIRONMENT

### Game Engine
Godot 4.8 (stable), Forward+ renderer.

The base resolution is 1920x1080. Pixel art is drawn at one third of that (640x360) and scaled up by 3; see `ART_DIRECTION.md`.

### Primary Programming Language
GDScript.

### Development Assistance
Claude Code.

### Version Control
Git and GitHub.

### Target Platform
Windows PC initially.

Additional platforms may be considered later.

## 2. ARCHITECTURAL PHILOSOPHY

The project should use a modular architecture.

Gameplay systems should be separated into independent components with clearly defined responsibilities.

Avoid creating unnecessarily large scripts that control unrelated systems.

Prioritize:
- Maintainability.
- Readability.
- Reusability.
- Independent testing.
- Scalability.
- Clear documentation.

Avoid premature optimization and unnecessary architectural complexity.

## 3. PROJECT STRUCTURE

```text
egypt-roguelite/
├── CLAUDE.md
├── Documentation/
├── Assets/              Source art. Not imported by Godot.
└── game/                Godot project root (res://)
    ├── project.godot
    ├── progress/        What is kept between runs: ankhs and their drops, saving
    ├── run/             The run: room order, transitions, results
    ├── sanctuary/       The safe room between runs: main scene, weapon stands, shrine
    ├── blessings/       Rewards: shared scripts, one folder per god
    ├── player/          Player scene, movement and attack scripts
    ├── combat/          Shared health, hitbox, hurtbox and attack data
    ├── weapons/         Weapon data, one folder per weapon
    ├── enemies/         One folder per enemy type
    ├── camera/          Follow camera, placed under the player in each level
    ├── hazards/         Traps
    ├── audio/           Sound playback and placeholder sounds
    ├── settings/        Volume and screen mode, saved apart from progress
    ├── ui/              Health bars, the player's display, card choice, pause and developer menus
    ├── tests/           Automated checks. Left out of builds.
    └── levels/
        ├── temple/      The Sunken Temple: its rooms, lamp and art
        ├── shared/      Room script and pieces used by several levels
        ├── tomb/        The tomb: its rooms, doorways and art
        └── test/        Movement, combat and enemy test rooms and their props
```

Files are grouped by feature: a scene, its script, and its own resources share a folder (for example, `game/player/player.tscn` and `game/player/player.gd`). Create folders only when they are needed.

Conventions:
- Use lowercase snake_case names inside `game/`. Exported builds are case-sensitive.
- Commit `.uid` and `.import` files. Do not commit `.godot/`.
- Binary art, audio and fonts are stored in Git LFS (see `.gitattributes`).
- Test builds use the "Windows Playtest" export preset and go to `build/windows/`, which Git ignores. The preset leaves out `levels/test/` and `tests/`. Builds open in full screen; running from the editor stays windowed. Send `Documentation/PLAYTEST_GUIDE.txt` with each build.

### Automated Checks

`game/tests/` holds scripts that play the real rooms with simulated input. Run them after changing gameplay code, from the repository folder:

```powershell
& "$HOME\Godot\4.8\Godot_v4.8-stable_win64_console.exe" --headless --path game --script res://tests/run_all.gd
```

- Add `-- dodge` to run only the files with "dodge" in their name. Logs go to `game/.godot/test_logs/`.
- Each `test_*.gd` file extends `test_case.gd` and overrides `run()`. New files are found automatically.
- Many checks expect the current tuning values. When a value changes on purpose, update its check in the same change.
- They cannot judge how the game feels, looks or sounds. Play it as well.

## 4. PLAYER ARCHITECTURE

The player should be implemented as a modular CharacterBody2D-based scene.

Potential responsibilities:

### Player Controller
- Horizontal movement.
- Acceleration and deceleration.
- Jumping.
- Gravity.
- Air control.
- Ground detection.
- Future wall interactions.

### Player Combat
- Attack input.
- Attack states.
- Attack combinations.
- Hit detection.
- Damage application.
- Attack cooldowns.

### Player Health
- Health tracking.
- Damage reception.
- Invulnerability frames.
- Death handling.

### Player Dodge
- Dodge input.
- Movement during dodge.
- Invulnerability windows.
- Cooldowns.

The exact scene and script hierarchy should be established after reviewing the initial Godot project requirements.

## 5. COMBAT ARCHITECTURE

Combat should be designed to support multiple weapon types.

Avoid hardcoding individual weapon behavior directly into the player controller.

Potential components:

- Weapon base scene.
- Weapon-specific resources.
- Attack definitions.
- Hitbox components.
- Hurtbox components.
- Damage calculation.
- Combat state management.

Weapon characteristics should be configurable through reusable resources where practical.

The architecture should eventually support:
- Different attack speeds.
- Different damage values.
- Attack combinations.
- Different attack ranges.
- Special abilities.
- Weapon-specific animations.

### Current Implementation

- `WeaponData` holds a weapon's light combo (any number of attacks, in order), its heavy attack and an optional downward light attack. `AttackData` holds one attack's damage, timing, reach, forward step, knockback, hit-stop, and when a dodge or another attack can interrupt it. Both are read-only; never store run or swing state in them.
- Each weapon also has a `player_sheet`: the whole player drawn holding it. All sheets share the same rows and frame counts, so `PlayerVisual` only swaps the texture. Change weapons with `PlayerCombat.equip()`.
- To add a weapon, create its `.tres`, sheet and `stand_sprite`, then add a `WeaponStand` for it to `sanctuary.tscn`.
- `CardChoice` (`ui/card_choice.gd`) offers any `CardData`: a title, text and icon. `choose_or_leave()` adds a note below each card, such as a price, and lets the player leave. `WeaponData` and `BlessingData` both extend it.
- The player takes a weapon from a stand in the sanctuary by pressing up. The sanctuary passes it to the run in `Run.chosen_weapon` and saves its `id`. A run opened on its own uses the khopesh.
- `Player` decides when an attack may start or be interrupted. `PlayerCombat` runs the attack.
- `PlayerVisual` shows the player's sprite frames. It only reads from `Player` and `PlayerCombat` and never affects them. `AttackData.animation` names the animation an attack uses; a new name must be added to `PlayerVisual.ATTACKS`.
- `Hitbox` hits each `Hurtbox` once per swing, and `Hurtbox` passes damage to `Health`. Enemies should reuse all three.
- Solid walls block hits; one-way platforms do not.
- Hit-stop freezes only the attacker and the target, not the whole game.
- Holding down with a light attack in the air uses the weapon's `down_attack`. It ends on landing and restarts the combo. Heavy attacks have no downward version.
- `PlayerDodge` holds the settings and timing for the ground dodge, air dash and dodge jump. `Player` decides when they start and moves the body.
- `PlayerJump` holds the settings and timing for jumping, falling and bouncing, in the same way.
- The air dash uses the dodge button in the air, once per landing. It never grants invulnerability, by design, and gives no dodge-jump boost. `air_dash_enabled` turns it off, so it can become an unlock later. A dodge press just above the ground waits for a normal dodge on landing.
- Light attacks can be dodge-canceled once they can no longer hit; combo finishers shortly after that. Heavy attacks can be canceled only late in recovery.
- A light or heavy attack can follow a light attack early. Heavy attacks and combo finishers play out their recovery unless dodged. Dodging, using a heavy attack, or pausing too long restarts the combo.
- `Hurtbox` also tracks temporary invulnerability. The player gets it at the start of a ground dodge and after being hit.
- Being hit interrupts the player's attack or dodge and briefly removes control. `Player` emits `died` at zero health; the current level decides what happens next. Test rooms restart.
- Feedback: `AttackData` sets screen shake, swing sound and hit sound. `Hurtbox` plays the hit sound and spawns sparks in its own `spark_color`. `FollowCamera` shakes when the player lands or takes a hit; its `shake_scale` reduces or disables shake.
- `HealthBar` shows any `Health`. Add one to an enemy scene after its `Health` node and assign it; the player's display connects its own.
- `WaterSurface` draws a pool's surface as columns on springs. Stir it through `Water`: `splash()` grows with the speed given, `wade()` is one step, `ripple()` makes waves only. The player's `Wader` node calls the first two when their feet cross the surface; add one to an enemy to give it the same.
- Let water end under a bank or behind a wall, never in the open: its last few columns stay flat.
- `Ambience` (`audio/ambience.gd`) plays the looping background sounds below it, fades them, and keeps going while the game is paused. A loop's end is stored in its `.wav`; see `Assets/audio/oasis_sounds.js`.
- Play one-shot sounds with `SoundEffect.play_from()`, which takes a volume from 0 to 1. Sounds in `audio/placeholder/` are generated stand-ins, to be replaced once there is a sound direction.
- Physics layers: 1 world, 2 one-way platforms, 3 player, 4 enemies, 5 enemy hurtboxes, 6 player hurtbox. A hitbox's collision mask decides who it can hurt.

## 6. ENEMY ARCHITECTURE

Enemies should have reusable components.

Potential components:

- Enemy movement.
- Enemy health.
- Enemy detection.
- Enemy attack behavior.
- Enemy damage reception.
- Enemy death behavior.

Enemy behavior should support distinct attack patterns.

Avoid building an unnecessarily complicated universal AI framework before multiple enemy types actually require it.

### Current Implementation

- `Enemy` (`enemies/enemy.gd`) is the shared ground enemy, with a small state machine: patrol, alert, chase, windup, strike, recover, staggered, dead.
- `EnemyVisual` shows its sprite frames. It has no clock of its own: the enemy passes it the progress of the current state, so animations follow attack timing and pause during hit-stop.
- It reuses `Health`, `Hurtbox`, `Hitbox` and `AttackData`. Every enemy sprite sheet must use the same seven rows.
- The undead warrior uses `Enemy` as it is, with its own settings. `ScarabSwarm` extends it, changing only how it moves while attacking: it rushes forward and stops at walls and ledges.
- `Crocodile` extends `Enemy` for deep and shallow water. It lies still at the surface, harmless to touch, until a player in the water comes near. From then on it hunts them for the rest of the room: through every connected pool, over drops, and along the surface below a player who is out of the water. It lunges only at players in the water. Place it 45 pixels (`float_depth`) below the surface.
- When something solid blocks its way, it tries nearby heights (or spots to the side) until one is open. It swims straight otherwise, so a maze would defeat it. A trough whose rim is above the water still holds it.
- `TemplePriest` extends `Enemy` for attacks from a distance. It backs away from a close player at a quarter of their speed, never off a ledge, and its strike throws a `Projectile` at where the player is at that moment. Its stagger resistance is 1, so any hit interrupts a cast.
- To change how an enemy falls, when touching it hurts or how its strike lands, override `_apply_gravity()`, `_hurts_to_touch()` or `_strike()`.
- The swarm's hurtbox is 44 pixels tall, taller than its body, so every khopesh attack reaches it. Its body, which hurts to touch, stays low enough to jump over.
- With `follows_off_ledges` on (the undead warrior), a chasing enemy drops off ledges and through one-way platforms when the player is lower down. It patrols wherever it ends up. Patrolling enemies and swarms stay on their floor.
- Stagger: an attack interrupts an enemy when its `stagger_power` is at least the enemy's `stagger_resistance`. Weaker hits deal damage without interrupting or knocking back. After recovering, an enemy is briefly immune (`stagger_immunity`), so repeated heavy attacks cannot lock it in place.
- Touching an enemy costs `contact_damage_ratio` (half) of its attack's damage, through a second `Hitbox` marked `is_contact`. Staggered and defeated enemies are safe to touch. `Hurtbox.ignores_contact` turns it off; Set's air dash uses this.
- The player's grounded attacks stop stepping forward just before an enemy (`PlayerCombat.is_enemy_ahead()`), so a combo never walks into contact damage.
- An enemy needs a clear view to notice the player or start an attack. Once chasing, it keeps going without one.
- Enemies find the player through the `player` group and emit `died` when defeated. The level decides what happens next.
- `TombGuardian` (`enemies/tomb_guardian/`) is the boss. It does not extend `Enemy`: it never patrols, chases or staggers. It reuses `Health`, `Hurtbox`, `Hitbox` and `AttackData`, and has its own states: asleep, waking, rest, then one attack (hop slam, swipe, swarm release, and once freed a charge), with an opening after each.
- Below half health it breaks open: briefly invulnerable, then it swaps to the mummy-king's sheet and smaller body, leaves the empty coffin as a sprite, and divides its times by `freed_speed`. Its two sheets use their own rows (`ANIMATIONS`), not `EnemyVisual`'s.
- Slams send a `Shockwave` along the floor each way, which ends at walls. While charging, only its front hurts, so a dodge through it can clear its back.
- Its `BossBar` (`ui/boss_bar.tscn`) shows its name and health across the top of the screen once it wakes. Its swarms die with it.
- `Anubis` (`enemies/anubis/`) is a second boss, built like the guardian but separate from it. He plays chains of moves (`Move`: sweep, back sweep, thrust, ambush, plunge) chosen in `_pick_chain()`, then pauses in `RECOVER`, when he is harmless to touch. Chains grow longer below half health.
- `AnubisShadow` repeats his thrust or plunge once and fades. It has no health. Both use `AnubisVisual` and one sheet.
- At zero health Anubis kneels instead of dying, but still emits `died`, so rooms, ankhs and blessings treat it as a defeat. He expects a flat floor.
- His Hall of Judgement (`levels/judgement/`) is in `last_rooms` of `temple_region.tres` for now. To move him, move that entry to another region.
- `SacredCrocodile` (`enemies/sacred_crocodile/`) is Petsuchos, the temple's boss, built the same way. It asks `Water.at()` whether it can swim, and `_pick_move()` chooses among the moves that suit the water. Touching it hurts only while it warns of an attack. During a leap its hurtbox stands upright.
- `Tide` (`levels/temple/tide.gd`) raises and lowers a room's `Water` between two heights, moving the gauges' pointers and opening the spouts first. The Hall of Sobek connects the boss's `woke`, `enraged` and `died` signals to its `start()`, `hurry()` and `stop()`; neither script knows the other.

## 7. LEVEL ARCHITECTURE

### Room-Based Design

Individual rooms should be independently designed Godot scenes.

Rooms should eventually support:
- Entrance and exit points.
- Enemy spawn locations.
- Environmental hazards.
- Treasure locations.
- Room identifiers.
- Room connections.

### Procedural Assembly

Procedural generation should connect handcrafted room templates.

The generation system should account for:
- Room connectivity.
- Valid entrance and exit placement.
- Player navigation.
- Vertical movement requirements.
- Encounter difficulty.
- Optional exploration paths.

Procedural generation is not part of the first prototype.

### Current Implementation

- The sanctuary is an open oasis. Its sky and dunes are `Parallax2D` layers, whose pictures must be wide enough for the room's `bounds`. Falling water uses `FallingStream`. Sand runs down the ledges by `flowing_sand.gdshader`, along a path stored in `sand_flow.png`: red is the strand and green the distance along it. To move a ledge, change `FALLS` and `LANDINGS` in `oasis.js`. `sway.gdshader` moves the plants. Its pools are ordinary `Water`, too shallow to swim in. The ground's collision shape follows the line drawn in `oasis.js`; change both together.
- `sanctuary/sanctuary.tscn` is the main scene. It has its own player and loads the run with it, so the portal opens without a wait. Every run ends by returning here.
- `Run` (`run/run.tscn`) keeps the player, camera and health display, and swaps rooms beneath them, so anything on the player carries over. It pauses the game during the short fade.
- Dying plays `DeathScreen` (`ui/death/death_screen.tscn`): it darkens everything but a double of the player, and ends in black. `Run.has_fallen` then tells the sanctuary to start with the player on the ground (`Player.rise()`). Both waits can be cut short by pressing a button.
- Dying, or leaving the last room, shows the result and returns to the sanctuary. The run scene is freed, which discards all run data.
- To try any room, press ~ and pick it in the developer menu. `DevMenu` (`ui/dev_menu.tscn`) is in the run and the sanctuary, and works only in debug builds, so exported releases do not have it. It lists every room of the run's `regions` and starts a new run there through `Run.first_level`. The run is a real one: ankhs earned are saved. `start_room` on `Run` still works for checks; leave it at 0. Rooms contain no player, so they cannot be played on their own.
- Every room uses `Room` (`levels/shared/room.gd`) and needs `Entrance`, `Exit` and `Enemies` nodes, plus `bounds` for the camera (at least 1920x1080) and `entrance_facing`. Enemies should not notice a player standing at the entrance.
- `Run` plays its `regions` in order. Each is a `RegionData` file (`levels/tomb/tomb_region.tres`, `levels/temple/temple_region.tres`) that picks its own rooms: an optional `first_room`, `middle_count` rooms from `middle_rooms`, and `last_rooms`. To add a room, add it to its region's file. Keep `middle_rooms` sorted from easiest to hardest: picks keep that order, so difficulty rises. `fixed_rooms` plays an exact list instead, for testing.
- The trap hall, shaft, arena and guardian's hall are written by a layout script rather than by hand, so their scenes have short generated IDs. Editing them in Godot is fine.
- `test_rooms.gd` walks each middle room from entrance to exit. Give a new room a route there.
- Rooms may put their exits in the same spot. On the first tick after a room change the new exit can report the player from where they left the old room, so `Room` asks physics afresh before counting the exit as reached.
- Anything in a room's `Enemies` node with a `died` signal counts toward clearing it. With `sealed_until_cleared` (the guardian's hall), the exit does nothing until the room is cleared; its `Exit/Seal` sprite then fades away.
- When a cleared room earns a blessing, a `BlessingLight` flies from the last enemy to the door and stays there. `Notice` (`ui/notice/notice.tscn`) announces it, and the name of each new region: call `announce(title, subtitle)`.
- Defeating every enemy in a room, except the last room, earns a choice of three blessings at its exit. Nothing is offered otherwise.
- `BlessingData` is a read-only card with a heal or an effect. Its title is the god's name. `BlessingSet`, on the player, holds the ones gathered in this run.
- A lasting effect is a scene extending `BlessingEffect`. It listens to the player and may use these hooks: `PlayerCombat.next_heavy`, `PlayerCombat.swung`, `PlayerCombat.damage_bonuses`, `Hurtbox.blocks_left`, `Health.heal()`, `Health.last_stand`, `Player.bounce()`. It must not change shared weapon or attack data; duplicate it instead.
- Extra damage goes through the player's `DamageBonuses`. Give it to every `Hitbox` or `Projectile` that strikes for the player, so blessings also count hits made by other blessings.
- `Projectile` (`combat/projectile.gd`) is an attack that travels on its own: the guardian's shockwave, Ra's blade of sunlight and the priest's bolt. It flies level unless given a `heading`, and passes through targets unless `bursts_on_hit` is on. Add an enemy's projectiles to its room, so they disappear with it.
- To add a blessing, create its folder and add its `.tres` file to `blessing_pool` in `run.tscn`. Numbers live on the effect, so update the card text with them.
- Exits use `passage_doorway.tscn`, except in the guardian's hall, which has its own portal. The last room of each region gets the portal instead: `Run` calls `Room.show_portal()`, since the order differs each run.
- Entering a new region restores a third of full health (`REGION_HEAL`) and shows the region's name. Nothing else heals automatically during a run.
- Test rooms still contain their own player and restart themselves.
- Each solid is a body with a collision shape and a `Visual` sprite anchored to the same corner. Change both when resizing one. Long pieces repeat their texture through the sprite's region, measured in art pixels (one third of screen pixels).
- `Water` (`levels/shared/water.tscn`) is a pool: set its position to the left end of the surface and its `size`. The player and enemies ask `Water.at()` every tick whether their middle is under water, so nothing has to be undone when a room changes. Its movement settings replace the player's, so normal movement stays as tuned.
- In water, a jump reaches 380 pixels instead of 220. A ledge the player must climb out to needs a step no more than 200 pixels below it.
- Play one temple room on its own with `levels/test/water_test.tscn`, a run with only that room.
- Tomb-only art is in `levels/tomb/art/`, temple art in `levels/temple/art/`. `Background` holds the far wall, columns, paintings and torches, and has no collision.
- Every required jump is possible with a normal jump. Keep it that way: dodge-jump and air-dash reach is for optional paths only.
- Test rooms place the follow camera under the player and set its limits. In a run, the camera takes its limits from the room.

## 8. PROGRESSION ARCHITECTURE

Progression should eventually be separated from temporary run data.

### Persistent Data
- Unlocked weapons.
- Permanent upgrades.
- Discovered regions.
- Hub progression.
- Narrative discoveries.

### Run Data
- Current health.
- Current weapon.
- Temporary upgrades.
- Run currency.
- Encounter progress.

### Current Implementation

- `Progress` (`progress/progress.gd`) holds what is kept between runs: ankhs, unlocks and the last weapon. It is a class with shared values, not an autoload, so checks can choose its file before anything loads. Call `load_once()` before reading and `save()` after changing something.
- It saves to `user://progress.json`, which on Windows is `%APPDATA%\Godot\app_userdata\Egyptian Roguelite`. Delete the file to start fresh.
- Saving happens when a weapon is taken, on every room change, when a run ends and when the game closes. Stopping the game from Godot's editor skips the last one.
- A new file is written first, then swapped in. A damaged save, or one from a newer version, is renamed to `progress.json.damaged` and progress starts fresh.
- Raise `VERSION` only when old files can no longer be read, and convert them. Never change a weapon's `id` once released.
- An enemy's `ankhs` value is what it drops in a run. `Run` scatters `AnkhDrop`s when the room reports the defeat, so enemies the guardian summons drop nothing. Ankhs count once collected.
- Drops fly to a player who is near, and all of them do once the room is cleared. A cleared room always pays in full, even if the player leaves or dies first. Drops left in an uncleared room are lost.
- `UnlockData` is something the shrine sells for good: an id, a price, the card that shows it and an optional earlier unlock it needs. `Progress.is_unlocked(id)` tells whether it is owned.
- To sell a blessing or a weapon, set its `unlock_id`, add an `UnlockData` in `progress/unlocks/` that uses it as its card, and add that to `unlocks` in `shrine.tscn`. The shrine shows the first three that are not owned.
- The air dash is the unlock `Progress.AIR_DASH`. `Run` and `Sanctuary` turn it on for their player; test rooms always have it.
- A weapon needs a stand in the sanctuary. Until it is bought, the stand shows its shadow and points to the shrine.
- In the sanctuary, anything used by pressing up extends `Station`, which shows its text and listens for the press. `prompt_lift` raises the text above something tall.
- Give text under a `Control` a `layout_mode`, as `station.tscn` does (Godot's editor adds it by itself). Without it, exporting resets the text's position in scenes that inherit it, which shows only in the exported game. When testing exports, delete `.godot/exported` first: it keeps old results.
- Checks start runs with everything unlocked. Set `has_unlocks = false` to play as a new player, as the room routes do.
- `Settings` (`settings/settings.gd`) holds volume and screen mode, in `user://settings.cfg`, apart from progress. The screen mode is saved only once the player picks one.
- `PauseMenu` (`ui/pause_menu.tscn`) is in the run and the sanctuary. It opens only while nothing else has paused the game. Turn off `is_enabled` before a scene ends on a timer.
- Checks use their own save and settings files in `.godot/`, set in `test_case.gd`. Base every check on it.

## 9. DATA-DRIVEN DESIGN

Where appropriate, use Godot Resources for configurable game data.

Examples:
- Weapon definitions.
- Enemy statistics.
- Upgrade definitions.
- Ability definitions.

This should allow new content to be added without rewriting existing gameplay systems.

## 10. DEVELOPMENT WORKFLOW

Claude Code should work incrementally.

For each development task:

1. Inspect the existing project.
2. Review relevant documentation.
3. Identify affected systems.
4. Propose an implementation approach.
5. Implement the requested functionality.
6. Check for errors.
7. Explain what changed.
8. Identify anything requiring manual testing in Godot.
9. Update documentation when architecture changes.

Do not rewrite working systems without a clear reason.

Do not introduce dependencies without explaining why they are needed.

Do not assume that code is functioning correctly simply because it has been generated.

## 11. VERSION CONTROL

Git should be used from the beginning.

Recommended practices:
- Commit working milestones.
- Use descriptive commit messages.
- Avoid committing temporary files.
- Keep project documentation under version control.
- Avoid making large unrelated changes in a single commit.

## 12. INITIAL DEVELOPMENT MILESTONES

### Milestone 1: Project Foundation
- Create Godot project.
- Establish directory structure.
- Configure project settings.
- Create initial test environment.

### Milestone 2: Player Movement
- Horizontal movement.
- Jumping.
- Gravity.
- Acceleration and deceleration.
- Ground detection.

### Milestone 3: Dodge Movement
Built before attacks so attack timing can be designed around it.
- Player state machine (one state controls the player at a time).
- Ground dodge with a cooldown.

### Milestone 4: Combat Foundation
- Basic melee weapon.
- Light attacks.
- Heavy attacks.
- Hit detection.
- Damage application.

### Milestone 5: Player Defense
- Dodge invulnerability frames.
- Damage reception.
- Health system.

### Milestone 6: First Enemy
- Enemy movement.
- Player detection.
- Attack behavior.
- Health and death.
- Damage reactions.

### Milestone 7: First Playable Room
Combine the implemented systems into a single playable environment.

### Milestone 8: Combat and Movement Polish
Evaluate:
- Movement responsiveness.
- Attack timing.
- Enemy reactions.
- Dodge responsiveness.
- Overall combat satisfaction.

Further development should depend on the results of this milestone. Proposed later milestones are in `DEVELOPMENT_ROADMAP.md`.

## 13. IMPORTANT DEVELOPMENT CONSTRAINTS

- Do not implement the entire game at once.
- Do not introduce procedural generation prematurely.
- Do not build complex progression systems before core gameplay exists.
- Do not create placeholder architecture for systems that are not yet needed.
- Do not silently change established design decisions.
- Ask for clarification when a significant design decision is unresolved.
- Preserve existing working functionality.
- Prefer small, testable implementations.
- Explain architectural decisions and tradeoffs.