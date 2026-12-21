# DEVELOPMENT ROADMAP

Status: approved. Milestones 9 to 14 are built. Milestone 14 needs to be played by hand, then Stage 2 is evaluated.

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

Then make a new playtest build and evaluate the stage question before planning Stage 3.

## LEFT FOR LATER

These depend on runs being fun first:

- The hub, permanent progression, currency and saving.
- Branching maps, secret rooms and shortcuts.
- Other regions, more weapons and more bosses.
- Story, characters and dialogue.
- Final music and sound.

## TECHNICAL CHANGES STAGE 2 NEEDS

- **Run scene and room contract (done).** See "Current Implementation" in `TECHNICAL_ARCHITECTURE.md`.
- **Run data (Milestones 9-10).** Health and rewards belong to the run and are discarded on death. Keep them separate from any future permanent data.
- **Rewards and player script (done).** Blessings are Resources with separate effect scenes. Jumping and dodging have their own components.
- **Automated checks (done).** They are in `game/tests/`. Milestone 9 changes code that nearly all of them cover, so keep them passing.

## DECIDED

- Players do not need to defeat every enemy to leave a room.
- Health does not refill between rooms.
- Defeating every enemy in a room earns its reward.
- Rewards are blessings from Egyptian gods. Healing is one of them, so it is only sometimes offered.
- First six: Sekhmet, Horus, Set, Sobek, Anubis and Isis.
- The second enemy is a scarab swarm.
- The second weapon is dual daggers. The player chooses a weapon at the start of each run.
- A run is the antechamber, two of four middle rooms in rising difficulty, then the burial chamber. The middle rooms are the trap hall, the shaft, the tomb and the arena.
- Touching an enemy does half of its attack damage, unless it is staggered.
- Warriors follow the player down to lower floors. Swarms do not.
- The guardian is an animated sarcophagus, fought in its own hall after the burial chamber. Below half health it breaks open and the mummy-king inside fights on.

## OPEN DECISIONS

| Decision | Needed before | Suggestion |
|---|---|---|
| Is a five-room run too long? | Stage 2 evaluation | Cut to one middle room if runs pass about 10 minutes |
