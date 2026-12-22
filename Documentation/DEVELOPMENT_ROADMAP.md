# DEVELOPMENT ROADMAP

Status: Stages 1 and 2 are built. Stage 3 is approved. Milestones 15 to 19 are built and being evaluated.

The Game Design Document says what the game should become. This document says what to build next, and what to leave for later.

## STAGE 1: CORE PROTOTYPE (built, being evaluated)

Milestones 1-8 in `TECHNICAL_ARCHITECTURE.md`: movement, combat, dodge, one enemy, health and one finished tomb room.

Added after the first playtest build: an air dash (on trial, may become an unlock) and a downward light attack in the air.

### Evaluation

Stage 2 starts once these are answered, using the playtest build and `PLAYTEST_GUIDE.txt`:

- Do players want to replay the tomb?
- Do deaths feel fair?
- Can a new player understand the game without help?

Fix problems with movement, combat or readability first. Every later room and enemy depends on them.

## STAGE 2: ONE SHORT RUN

**Question to answer:** does a run feel different each time, and do players want another one?

**Target:** a run of about 5-8 minutes: several rooms, a reward after each, and a guardian at the end. Death starts a new run.

Each milestone is playable and evaluated before the next begins.

### Milestone 9: Connected Rooms (built, being evaluated)
- Three handcrafted rooms in a fixed order: the current tomb and two smaller new ones.
- Health carries over between rooms and does not refill. Dying returns to the first room.
- Players can leave a room without defeating every enemy.
- Done when a player can go from the first room to the last without noticing the joins.

### Milestone 10: Rewards (built, being evaluated)
- After each room, choose one of three rewards that last until death.
- Start with about six. Most should change how the player fights, not just raise numbers. One option can restore health.
- Example: "After a dodge, your next heavy attack staggers any enemy."
- Done when two runs with different rewards feel different to play.

### Milestone 11: Second Enemy (built, being evaluated)
- One enemy that asks for a different answer than the undead warrior, such as a low, fast scarab swarm.
- Share code between enemies only where both really need it.
- Done when mixed groups make players change tactics.

### Milestone 12: Second Weapon (built, being evaluated)
- One weapon with a clearly different rhythm from the khopesh, such as dual daggers.
- Done when testers disagree about which weapon is better.

### Milestone 13: Varied Runs (built, being evaluated)
- A pool of about six handcrafted rooms. Each run picks some of them in a random order, with harder rooms later.
- Simple ordering only. Branching maps and secret rooms come later.
- Done when every possible order can be completed.

### Milestone 14: Tomb Guardian (built, being evaluated)
- One boss with a few readable attacks and a second phase, ending the run.
- Done when players lose to it, understand why, and try again.

Playtest build 7 contains the whole stage. The stage question still needs answers from outside testers; collect them while Stage 3 is built.

## STAGE 3: REASONS TO RETURN

**Question to answer:** after a death, do players start another run because of what they might unlock or try next?

**Target:** death leads to a small sanctuary. Runs earn a currency that is kept, and it buys new options: weapons, blessings and moves. Unlocks add choices, not bigger numbers, so winning still depends on skill.

Each milestone is playable and evaluated before the next begins.

### Milestone 15: The Sanctuary (built, being evaluated)
- One small, safe room where the game starts and where every run ends, won or lost.
- The player picks a weapon from a rack and starts a run through a portal. This replaces the weapon cards at the start of a run.
- Starting another run stays quick: a few seconds from arriving to leaving.
- Done when dying, returning and leaving again feels like one smooth loop.

### Milestone 16: Currency and Saving (built, being evaluated)
- Defeated enemies and the guardian drop a currency that is kept after death once collected.
- The game saves it, along with the last weapon used. A missing or damaged save starts fresh instead of crashing.
- Done when progress survives closing the game.

### Milestone 17: First Unlocks (built, being evaluated)
- A shrine in the sanctuary sells permanent unlocks.
- First unlock: the air dash. New players start without it.
- Some existing blessings start locked, so the shrine has more than one thing to offer.
- Done when players save up for something they want.

### Milestone 18: Third Weapon (built, being evaluated)
- A weapon with a different rhythm from the khopesh and the daggers, bought at the shrine.
- Done when testers want to buy it, and some keep using it.

### Milestone 19: More Blessings (built, being evaluated)
- About four new blessings, some of them bought at the shrine.
- Done when players who have unlocked them build runs that were not possible before.

Then make a new playtest build and evaluate the stage question before planning Stage 4.

## LEFT FOR LATER

These depend on runs being fun first:

- Permanent stat upgrades, weapon upgrades and a sanctuary that grows.
- Branching maps, secret rooms and shortcuts.
- Other regions, more weapons and more bosses.
- Story, characters and dialogue.
- Final music and sound.

## TECHNICAL CHANGES STAGE 2 NEEDS

- **Run scene and room contract (done).** See "Current Implementation" in `TECHNICAL_ARCHITECTURE.md`.
- **Run data (Milestones 9-10).** Health and rewards belong to the run and are discarded on death. Keep them separate from any future permanent data.
- **Rewards and player script (done).** Blessings are Resources with separate effect scenes. Jumping and dodging have their own components.
- **Automated checks (done).** They are in `game/tests/`. Milestone 9 changes code that nearly all of them cover, so keep them passing.

## TECHNICAL CHANGES STAGE 3 NEEDS

- **Scene flow (Milestone 15).** Done. Every run ends in the sanctuary, which is now the main scene.
- **Permanent data (Milestone 16).** Done for ankhs and the last weapon; unlocks follow in Milestone 17. `Progress` is a class with shared values rather than an autoload. Run data stays on the run and is still discarded.
- **Checks must never touch a player's save (Milestone 16).** Done. They use their own save file.
- **Unlocks (Milestone 17).** Done for blessings, the air dash and weapons. Blessings that need it, such as Set, must not be offered without it.

## DECIDED

- Players do not need to defeat every enemy to leave a room.
- Health does not refill between rooms.
- Defeating every enemy in a room earns its reward.
- Rewards are blessings from Egyptian gods. Healing is one of them, so it is only sometimes offered.
- First six: Sekhmet, Horus, Set, Sobek, Anubis and Isis.
- The second enemy is a scarab swarm.
- The second weapon is dual daggers. The player chooses a weapon in the sanctuary before each run.
- A run is the antechamber, two of four middle rooms in rising difficulty, then the burial chamber. The middle rooms are the trap hall, the shaft, the tomb and the arena.
- Touching an enemy does half of its attack damage, unless it is staggered.
- Warriors follow the player down to lower floors. Swarms do not.
- The guardian is an animated sarcophagus, fought in its own hall after the burial chamber. Below half health it breaks open and the mummy-king inside fights on.
- Stage 3 is a hub with permanent unlocks. A second region comes later.
- Permanent unlocks are new options, not stat upgrades.
- The air dash becomes an unlock.
- The currency is called ankhs. Players keep all of it when they die.
- Enemies drop ankhs on the ground. They fly to a nearby player, and clearing the room brings in the rest. Leaving an uncleared room loses the ones left behind.
- The shrine sells the air dash (60 ankhs), Anubis (100), the spear (150), Set (120, after the air dash), Thoth (100) and Osiris (150). Clearing a whole run earns 100 to 122. Everything else, including the khopesh and the daggers, is there from the start.
- Four more blessings: Ra and Bastet from the start, Thoth and Osiris from the shrine. Osiris prevents one death per run.
- The third weapon is a spear: the longest reach, but slow and narrow, with less damage over time than the khopesh.

## OPEN DECISIONS

| Decision | Needed before | Suggestion |
|---|---|---|
| Is a five-room run too long? | Stage 2 evaluation | Cut to one middle room if runs pass about 10 minutes |
