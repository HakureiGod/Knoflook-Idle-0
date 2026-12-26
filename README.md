# Knoflook Idle

An idle mining game for Android, upright and played with one thumb, made with Godot 4.8. This is the
rebuild; the first version is at https://github.com/HakureiGod/Knoflook-Idle.

Status: **Milestone 2 (Workers and Workshop)**, step 7 of 7: the second gate and its boss. Milestones 0 and 1 are done. The whole plan is in `docs/plan.md`.

## Testing on a phone

GitHub builds both at every change to `main`, after the tests pass:

- **Web page:** https://hakureigod.github.io/Knoflook-Idle-0/ (quick checks; slower than the app)
- **Android app:** https://github.com/HakureiGod/Knoflook-Idle-0/releases/download/test-app/knoflook-idle.apk

The start screen shows the version and build number. The number is the same on the web page and in the app.

### GitHub settings (once)

1. **Settings → Pages → Source:** GitHub Actions.
2. **Settings → Secrets and variables → Actions → New repository secret:** name `ANDROID_SIGNING_KEY`,
   value the one line `password:keystore as base64`. Keep a copy somewhere safe: an app signed with another
   key can't be installed over the old one. Without the secret, only the web page is built.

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

## Art

The pictures sit on sheets in `game/assets/art/`, and `game/content/art.json` gives each one its name and place. Change
a picture on its sheet and it shows up in the game at the next build. In the game, **Your art** on the start screen
shows them all. What still has to be drawn is in `docs/missing-art.md`.
