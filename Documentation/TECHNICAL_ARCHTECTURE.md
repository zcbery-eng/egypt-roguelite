# TECHNICAL ARCHITECTURE & DEVELOPMENT BLUEPRINT

Version: 0.1

## 1. DEVELOPMENT ENVIRONMENT

### Game Engine
Godot 4.x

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

## 3. PROPOSED PROJECT STRUCTURE

```text
Egyptian_Roguelite/
│
├── project.godot
│
├── assets/
│   ├── characters/
│   ├── enemies/
│   ├── environments/
│   ├── weapons/
│   ├── effects/
│   ├── audio/
│   ├── UI/
│   └── fonts/
│
├── scenes/
│   ├── player/
│   ├── enemies/
│   ├── weapons/
│   ├── environments/
│   ├── rooms/
│   ├── bosses/
│   ├── UI/
│   └── hub/
│
├── scripts/
│   ├── player/
│   ├── combat/
│   ├── enemies/
│   ├── weapons/
│   ├── progression/
│   ├── generation/
│   ├── systems/
│   └── utilities/
│
├── resources/
│   ├── weapons/
│   ├── enemies/
│   ├── abilities/
│   └── upgrades/
│
├── documentation/
│
└── README.md
```

This is an initial organizational proposal, not a requirement to create every directory immediately.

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

The game should eventually include a reliable save/load system.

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

### Milestone 3: Combat Foundation
- Basic melee weapon.
- Light attacks.
- Heavy attacks.
- Hit detection.
- Damage application.

### Milestone 4: Player Defense
- Dodge mechanic.
- Invulnerability frames.
- Damage reception.
- Health system.

### Milestone 5: First Enemy
- Enemy movement.
- Player detection.
- Attack behavior.
- Health and death.
- Damage reactions.

### Milestone 6: First Playable Room
Combine the implemented systems into a single playable environment.

### Milestone 7: Combat and Movement Polish
Evaluate:
- Movement responsiveness.
- Attack timing.
- Enemy reactions.
- Dodge responsiveness.
- Overall combat satisfaction.

Further development should depend on the results of this milestone.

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