# Knoflook Idle (Godot rebuild)

An idle mining game for Android phones, upright and played with one thumb. Rebuilt from zero in
Godot 4.8 with GDScript. The full plan is `docs/plan.md`: read it before starting any work.

**Now:** Milestone 3 (Forest) has started: the first questions are answered and its nine steps are in `docs/plan.md`. Step 1, the look, is chosen: three looks, one for each region. Step 2, walking and chopping with paths between three clearings (0.3.1-alpha), is approved. Step 3, Workers in the Forest (0.3.2-alpha), is approved. Step 4, the Sawmill and Crafting (0.3.4-alpha), is approved. Step 5, the Base, was built in three parts: the buildings, the tickets, and the reel for boss chests. Part 1, the Storehouse and the Barracks (0.3.5-alpha), is approved. In between, on his wish: stretches of 10 rows in the mine (0.3.6-alpha), and a star at the top that shows all your levels (0.3.8-alpha), both built. Part 2 of the Base, the Worker tickets (0.3.10-alpha, with a bigger show and an album), is approved. Part 3, the reel for boss chests (0.3.11-alpha), is approved, and with it step 5. Step 6, more to find, comes in three parts: day and night with plants and the campfire; animals, the golden deer, ruins and shrines; the travelling merchant. All questions for it are answered. Part 1 (0.3.12-alpha) is approved. Part 2 (0.3.13-alpha) is approved. Part 3 (0.3.14-alpha) is approved, and with it step 6. Step 7, the Willow marsh, comes in three parts: the place; willow things; life. All questions for it are answered. Part 1 (0.3.15-alpha) is built and waits for his verdict. All answers are in the plan. The gates of Milestone 0 (23 December 2026), Milestone 1, the mine (24 December 2026) and Milestone 2, Workers and Workshop (27 December 2026, 0.2.14-alpha) are met. Update this line whenever a step is finished.

## Working with Dennis

- You are the senior developer. Explain an approach in plain words before building it, in small steps.
- He usually works from his phone and is new to GitHub. Explain GitHub steps one click at a time.
- Do one step of the plan at a time. After each step say what to test on the phone, then wait for his verdict.
- At the start of every milestone, ask him questions first and write its step list from the answers.
- Before every addition, also inside a step, ask him detailed questions about how it should look, feel and work.
  Build it only after his answers.
- A gate in the plan is his call. Never start the next milestone before he says the gate is met.
- A new idea halfway goes under "Later ideas" in `docs/plan.md`, unless he wants it now.
- When a decision changes, update `docs/plan.md` in the same commit.
- Commit and push yourself, to `main`, after the tests pass. Never put a key or password in the repository.

## Where to copy from

Clone these outside this repository, only to read. Never push to them from here.

| Repository | Use it for |
| --- | --- |
| https://github.com/HakureiGod/knoflook-nights | Working Godot 4.8 base: GitHub builds (`.github/`), `tools/`, export presets, test runner, outline and sprite shaders, fonts, `docs/conventions.md` |
| https://github.com/HakureiGod/Knoflook-Idle | The old HTML game: sprites and behaviour |
| https://github.com/HakureiGod/Knoflook-Pond | Walking, water and casting, for Milestone 4 |

- When copying from Nights, replace its names everywhere: app name, `com.knoflook.nights`, the APK file
  name, the web address and the key alias. The package name here is `com.knoflook.idle`.
- The old game's sprites are PNGs in base64, most of them inside `window.SPRITES` in `src/data.html`. Its
  comments say which are his drawings and which are recolours. More art is in `art/`.
- The old code is a reference for how things looked and felt. Don't port its structure.
- The old game keeps running and is not changed.

## How the code is built

1. **Core** (`game/core/`): items and gold, skills, Workers, gates and unlocks, the clock, saving. No scenes or nodes.
2. **Areas** (`game/areas/<name>/`): each has the same five parts: content, rules, view, window, tests.
3. **Screens** (`game/screens/`): tabs, windows, buttons and lists, made once and used by every area.

- Areas never call each other, only the core. A new area is one folder plus one line in the area list.
- Rules run without a screen. The same rules play live, catch up time away, and run in tests.
- Time away is replayed in time order for all areas together, never one area after another.
- All balance numbers, recipes, gates and unlocks live in JSON content files, not in code.
- A save has a version number, a backup and a part per area. Old saves keep loading, and a part the
  game doesn't know is kept.
- Split a file before it passes 400 lines.
- For the rest, follow the code style in Nights' `docs/conventions.md`: static types, `##` comments, call down and signal up.

## Look

- One pixel size, flat colours, outlines of exactly one solid pixel, no smoothing or anti-aliasing.
- The chosen look ("Mix"): the old art with light on dug edges, flat shadows, a light and a dark side on
  trees, and in the mine darkness with flat rings of warm light around Workers. No soft gradients.
- The mine is flat 2D. The areas are small 3D worlds with flat sprites in them.
- In 3D views items may scale with distance, but Workers always keep their own pixel size.
- His sprites come first. Anything missing gets a simple placeholder and goes on the list in `docs/missing-art.md`.
- A tab, button or number stays hidden until the player can use it. One window at a time.
- 60 fps on his phone, measured in the app and not on the web page.

## Tests and versions

- Every rule gets a test. GitHub runs them at every push, and a failing build is not published.
- One test proves that every mine gate can be met with what is open at that point.
- The version is set only in `game/project.godot`, starting at `0.0.1-alpha`. The middle number is the
  milestone and the last number goes up with every step or fix. Tell him the new version each time.
