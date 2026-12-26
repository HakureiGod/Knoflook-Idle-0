# Conventions

The code style comes from Knoflook Nights. The game plan is in `docs/plan.md`.

## Folders (inside `game/`)

| Folder | What goes in it |
| --- | --- |
| `core/` | Rules and state shared by every area, without scenes or nodes, so they can be tested |
| `areas/` | One folder per area, each with its own content, rules, view, window and tests |
| `screens/` | Tabs, windows, buttons and lists, made once and used by every area |
| `content/` | Numbers that belong to no single area, such as the mine gates, as JSON |
| `assets/` | Art, fonts, shaders, and later sound |
| `tests/` | The test runner and the tests of the core and the project: every `test_*.gd` runs |

## Code

- Static types everywhere; tabs for indentation; `##` comments on classes and public functions.
- Call down, signal up: a parent calls its children, a child emits a signal.
- Files and folders `snake_case`, classes and nodes `PascalCase`, constants `CONSTANT_CASE`,
  private members `_like_this`, signals in the past tense.
- Split a file before it passes 400 lines.

## Adding an area

A folder in `areas/` and its name on a line in `areas/areas.json`. No other file changes. The folder holds:

| File | What it does |
| --- | --- |
| `content.json` | `title`, `picture`, its own numbers, and its `items` and `unlocks` (an unlock with the area's own name opens it) |
| `rules.gd` | Extends `AreaRules` |
| `view.gd` | Extends `AreaView`: draws what the rules say, and passes taps on. When it goes away, `Listeners` makes its parts stop listening to the rules |
| `window.gd` | Extends `GameWindow`: opened with Info |
| `tests/` | `test_*.gd`, run with all the others |

The mine and the Workshop have `"own_tab": true`: each gets its own tab (in `play_screen.gd`) instead of a card, and needs no window.

The card on the Surface, the red dot, saving and time away then work by themselves.

## Rules of an area

Extend `AreaRules` (`core/area_rules.gd`). Start work and pay for it in `begin()`, let time pass in `run()`, and
use `earn()` and `spend()` so it shows up in the window when you come back. Screens reach the running game
through `Session.game`.

## Version

`MAJOR.MINOR.PATCH-stage`, set only in `game/project.godot` (`config/version`). MINOR is the milestone,
and PATCH goes up with every step or fix.
