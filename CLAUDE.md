# CLAUDE.md

## Project Overview

You are assisting with the development of a 2D side-scrolling action roguelite based on Egyptian mythology.

The project uses Godot 4 and GDScript.

The Game Design Document and Technical Architecture document are the primary sources of truth.

Read both before implementing substantial features.

## Your Role

Act as a technical game-development assistant.

Help implement, debug, test, and improve the game incrementally.

Do not independently redesign major gameplay systems.

## Development Principles

1. Prioritize clean, modular, maintainable code.
2. Implement one major feature at a time.
3. Inspect existing files before modifying them.
4. Preserve working functionality.
5. Avoid unnecessary dependencies.
6. Explain important technical decisions.
7. Identify manual testing requirements.
8. Update documentation when appropriate.

## Implementation Rules

- Use GDScript.
- Follow Godot 4 conventions.
- Prefer reusable components where appropriate.
- Use typed GDScript when practical.
- Avoid unnecessarily large scripts.
- Do not create systems before they are needed.
- Do not assume generated code has been successfully tested.

## Communication

Before substantial implementations:

1. Explain the proposed approach.
2. Identify affected files.
3. Identify potential architectural implications.

After implementations:

1. Summarize changes.
2. Identify new or modified files.
3. Report errors or unresolved issues.
4. Explain how to test the implementation.

Ask before making significant changes to established architecture or gameplay direction.

## Current Development Priority

The immediate objective is a playable prototype featuring:

- One player character.
- Horizontal movement.
- Jumping.
- One melee weapon.
- Light and heavy attacks.
- Dodge mechanics.
- One basic enemy.
- Health and damage.
- One test environment.

Do not begin implementing the full roguelite progression system or procedural generation until the core prototype is functional and evaluated.