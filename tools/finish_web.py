"""Makes the exported web page always show the newest build, and ready for a phone's home screen.

Usage: python3 tools/finish_web.py FOLDER BUILD

Browsers keep files for a while. So the game file gets the build number in its name, and the page
asks for build.json, which is never kept, and reloads itself once when a newer build is online.
"""

import json
import shutil
import sys
from pathlib import Path

HEAD = """<link rel="manifest" href="manifest.webmanifest">
<meta name="theme-color" content="#1c293d">
<script>
fetch("build.json?" + Date.now(), {cache: "no-store"}).then((r) => r.json()).then((newest) => {
	const key = "reloaded_for_" + newest.build;
	if (newest.build !== BUILD && !sessionStorage.getItem(key)) {
		sessionStorage.setItem(key, "1");
		location.replace("?build=" + newest.build);
	}
}).catch(() => {});
</script>
"""

MANIFEST = {
    "name": "Knoflook Idle (test)",
    "short_name": "Idle test",
    "start_url": "./",
    "scope": "./",
    "display": "fullscreen",
    "orientation": "portrait",
    "background_color": "#1c293d",
    "theme_color": "#1c293d",
    "icons": [{"src": "home_icon.png", "sizes": "192x192", "type": "image/png"}],
}


def replace(text: str, old: str, new: str) -> str:
    """Replaces, but stops the build when Godot's page no longer looks as expected."""
    if old not in text:
        sys.exit(f"finish_web: {old!r} is not in index.html; did Godot's export page change?")
    return text.replace(old, new)


def main() -> None:
    folder, build = Path(sys.argv[1]), int(sys.argv[2])
    game_file = f"game-{build}.pck"
    (folder / "index.pck").rename(folder / game_file)

    page = (folder / "index.html").read_text(encoding="utf-8")
    page = replace(page, '"index.pck"', f'"{game_file}"')
    page = replace(page, "const GODOT_CONFIG = {", f'const GODOT_CONFIG = {{"mainPack":"{game_file}",')
    page = replace(page, "</head>", HEAD.replace("BUILD", str(build)) + "</head>")
    (folder / "index.html").write_text(page, encoding="utf-8")

    (folder / "build.json").write_text(json.dumps({"build": build}))
    (folder / "manifest.webmanifest").write_text(json.dumps(MANIFEST, indent=2))
    icon = Path(__file__).parent.parent / "game/assets/icon/icon.png"
    shutil.copy(icon, folder / "home_icon.png")


main()
