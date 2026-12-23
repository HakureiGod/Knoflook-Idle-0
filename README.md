# Knoflook Idle

An idle mining game for Android, upright and played with one thumb, made with Godot 4.8. This is the
rebuild; the first version is at https://github.com/HakureiGod/Knoflook-Idle.

Status: **Milestone 0 (foundation and look)**, step 1 of 6. The whole plan is in `docs/plan.md`.

## Running the game

1. Open Godot 4.8 (standard version, not .NET).
2. Click **Import**, choose `game/project.godot`, then **Import & Edit**.
3. Press **F5**.

## Running the tests

From the `game` folder:

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

See `docs/conventions.md` before writing code.
