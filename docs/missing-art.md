# Missing art

What the plan needs and the old game has no drawing for, by milestone. Until Dennis draws one, the game
uses a simple placeholder. Cross a line out when its drawing is in.

Every picture that does exist is on a sheet in `game/assets/art/`, with its name in `game/content/art.json`.
In the game: **Your art** on the start screen.

"Only a placeholder" means the old game had a small picture made in code, not a drawing.

## Milestone 1: the mine

| What | Now |
| --- | --- |
| Pickaxe on its own, and in copper | Only a small grey one (`prof_mining`) and the one on the Mine button |
| Pickaxe parts: 2 heads, 2 handles (later 3 and 3) | Nothing |
| You, digging: swinging the pickaxe | The Worker stands and faces left or right, but has no digging pictures |
| Side cave: hollow-sounding wall, the room inside | Nothing |
| Old gate handle | Nothing |
| The sealed gate | The mine door (`door_frame`, `door_bars`) can start it |
| Events: gold rush, gas leak, cave-in | Nothing |
| Secrets: shell, fish and tooth fossils, old notes | Only a placeholder, except the skull; the notes have nothing |
| Second phase of the first boss | The boss block has a calm and an attacking face |

## Milestone 2: Workers and Workshop

| What | Now |
| --- | --- |
| Bars, in every metal | Copper, bronze and iron: a placeholder |
| Anvil, and its button | A placeholder, and your small furnace on the Workshop button |
| Drill upgrades: Engine, Tank, Cart, in copper, bronze and iron | A placeholder of 15 x 13; the bits are yours, bronze is a recolour |
| Talents and traits | Only a placeholder |
| Helmet and chestplate as items: only the chestplate | A placeholder, see The Workshop |
| Buttons for Mine, Workers, Workshop, Surface and More | Only the Upgrades, Inventory and Shop buttons |
| The Caverns: its own blocks, drops and puddles | Your blocks in blue-grey; the water is drawn in code |
| The crystal seal in the gate at 250 m, dark and lit | Drawn by a script; the stone around it is yours, in cold blue |
| The Mirror Golem: stones of its face, brows, eyes, mouth, arm stones, open hand, fist, dull copy, spikes, shard | Drawn by a script (sheet `golem.png`) |
| Slimes of The Caverns | Your blue slime, in green |
| Bats | Your own, from Knoflook Nights, with a thin light edge |
| Cave animals for the book: blind fish, glow worm, cave crab, snail, white spider | A placeholder of about 16 x 10; the bat is yours |
| Big piece of iron, big piece of amber | A placeholder of 18 x 13 |
| Underground pool with bubbles, glow worms on the blocks, flood water | Drawn in code |

## Milestone 3: Forest

| What | Now |
| --- | --- |
| Willow: big, young, stump | A placeholder of 46 x 56, 24 x 29 and 20 x 15 (sheet `marsh.png`) |
| Silver willow: big, young, stump | The same in other colours (sheet `marsh.png`) |
| Willow and silver willow logs and planks | The oak ones in other colours (sheet `marsh.png`) |
| Reed (2), water lily pads (2) | A placeholder of 14 x 22 and 15 x 7 (sheet `marsh.png`) |
| The bridge: a plank from above (2) and a post | A placeholder of 8 x 34 and 7 x 19 (sheet `marsh.png`) |
| Rabbit, pheasant, deer, hedgehog, fox, golden deer: eating (2), looking up, running (2) | A placeholder, from 18 to 34 wide (sheet `animals.png`) |
| Feather, antler, quill, clover | A placeholder of about 12 x 12 (sheet `animals.png`) |
| The cart of the merchant, with a bell, wheels turning (2) | A placeholder of 48 x 36 (sheet `trader.png`); he himself is yours |
| Six old notes | A placeholder of 16 x 15 (sheet `animals.png`) |
| The broken shrine | Made from your column by a script; the whole one and the ruin are yours |
| Logs, planks and beams | A placeholder; the oak log is 15 x 9 (sheet `forest.png`) |
| Stump and young tree of the new oak | Made from his new oak by a script (sheet `forest.png`) |
| The blue oak and its log | His oak in other colours, made by the game; the log is a placeholder |
| The big fallen tree over a path | His oak, turned by the game |
| The falling oak, and you swinging the axe | His oak and his axe, turned in steps by the game |
| Region bosses | Only a placeholder |
| Sawmill and Crafting buttons | Only the small saw (`prof_sawmill`) |
| Storehouse and Barracks | Only placeholders, see "Sawmill" below |
| Crystal Caves: blocks and the mirror boss | Nothing |

## Milestone 4: Fishing

| What | Now |
| --- | --- |
| The Pale One, and the boss fish of each water | Nothing drawn |
| Large pictures of carp, eel, golden carp and glowfin | Only the small fish, recoloured |
| Fishing rod, bobber, hook and lines | Only a placeholder |
| Cooking and Aquarium | Nothing |
| Deep lantern, and fish oil | Only a placeholder for the oil |
| The Deep Dark: blocks and the boss that puts out your lantern | Nothing |

## Milestone 5: Farm and pens

| What | Now |
| --- | --- |
| Crops as items: all but carrot and tomato | Only a placeholder |
| Crops growing on the field, in 4 stages | Only a placeholder |
| Chicken and cow | Only a placeholder |
| Egg and milk | Only a placeholder |
| Meals, with the cooling meal | Only a placeholder |
| Herbalist and Canteen | Nothing |
| Heat suit | Nothing |
| Magma Depths: blocks and boss | Nothing |

## Milestone 6: Dungeon

| What | Now |
| --- | --- |
| Three floor bosses, and enemies besides slimes | Only a placeholder |
| Two more floor themes | One set of dungeon tiles |
| Vault key, relics and charms | Only a placeholder; the key has nothing |
| Training hall | Nothing |
| Climbing gear | Nothing |
| The Abyss: blocks and boss | Nothing |

## Milestone 7: Raid

| What | Now |
| --- | --- |
| Stone colossus and Ancient wyrm | Only a placeholder for a raid boss |
| Titan heart | Nothing |
| Stone keep | Nothing |
| Core drill | Nothing |
| The Core: blocks and boss | Nothing |

## Cracks (Milestone 1)

Blocks that hold up other blocks show cracks instead of a lower top. I made these in code
(`game/areas/mine/cracks.gd`). Wanted: 3 see-through pictures of 32 x 32, each with more cracks.

## Stone floor (Milestone 1)

The floor under a room uses the top and bottom of your boss block. Wanted, if you want your own:
1 picture of 192 x 32. The cracks over it are the ones above.

## Ores and gold (Milestone 1)

Made in code for now: the hand that shows the first tap (`game/areas/mine/hand.gd`, 12 x 14) and the
small lock in the bag (`game/screens/play/bag_window.gd`, 7 x 8).

## Pickaxe parts (Milestone 1)

Made in code in the colours of your own pickaxe (`game/areas/mine/pickaxe_picture.gd`). Wanted, each see-through:

| Part | Size now |
| --- | --- |
| Hammer head | 16 x 7 |
| Chisel head | 16 x 8 |
| Long handle | 4 x 16 |
| Light handle | 4 x 8 |
| A small gem in the head, per gem | 4 x 4 |

## Power moves (Milestone 1)

Made in code (`game/areas/mine/crystals.gd`):

| Picture | Size now |
| --- | --- |
| Charge crystal, full | 15 x 19 |
| Charge crystal, empty | 15 x 19 |

## Side caves and the collection book (Milestone 1)

Made by Claude on `game/assets/art/finds.png`, orange in the art overview: 5 fossils (your skull is the sixth), 18
artifacts, a tent and a crate. Each is 9 to 28 wide. Draw over them, or send your own.
The glowing crack (`game/areas/mine/cave_picture.gd`) is made in code, about 12 x 32.

## The mystery door (Milestone 1)

Your own door. The vault behind it uses your blocks, coins and gems, so nothing is missing. Welcome if you like: a heap
of gold, about 42 x 24 (`game/areas/mine/vault_picture.gd` makes it from coins now).

## The first boss (Milestone 1)

The boss, its faces, its fist and its health bar are yours. Made in code (`game/areas/mine/boss_signs.gd`):

| Picture | Size now |
| --- | --- |
| Heart, full and empty | 13 x 11 |
| A falling rock, now a piece of the boss with an outline | 20 x 20 |
| Big chest, closed and open, in the colours of your chest (sheet `finds.png`) | 37 x 28 and 37 x 36 |
| Old gate handle, 3 pictures of it turning (sheet `finds.png`) | 17 x 17 |
| Small gate, for the icon beside your depth (sheet `finds.png`) | 13 x 12 |
| Small gold star, for the button with your levels (sheet `finds.png`) | 13 x 12 |
| Map, for the button with waiting events (sheet `finds.png`) | 14 x 10 |
| Trophy of the Gatekeeper (sheet `finds.png`) | 17 x 16 |
| Trophy of the Mirror Golem (sheet `golem.png`) | 19 x 16 |
| The Mirror shield, a round mirror with a crystal edge (sheet `golem.png`) | 19 x 19 |
| Oak beams (sheet `golem.png`) | 16 x 13 |
| Heavy handle (`game/areas/mine/pickaxe_picture.gd`) | 7 x 12 |
| A stunned face for the boss, now the calm face with stars | about 60 x 33 |

Your plain shield is used for blocking, until you win the Mirror shield.

## The Workshop (Milestone 2)

The small furnace on the button is yours. Made by Claude on `game/assets/art/workshop.png`, in your colours:

| Picture | Size now |
| --- | --- |
| Large furnace, like the one on your Furnace button; its flames are made in code | 50 x 52 |
| A piece of chimney | 18 x 32 |
| Anvil, and the stump under it | 30 x 15 and 25 x 10 |
| Hammer | 13 x 14 |
| Copper bar and bronze bar | 14 x 8 |
| Bronze gear | 19 x 19 |
| Shelf | 34 x 9 |
| Copper and bronze chestplate as items; the helmets are your own worn ones | 15 x 13 |
| Ore magnet | 13 x 12 |
| Bright lantern | 13 x 15 |
| Copper and bronze pickaxe: yours, recoloured (`game/areas/mine/pickaxe_picture.gd`) | 16 x 15 |

## Workers (Milestone 2)

Their bodies and faces are yours. Made in code or borrowed for now:

| Picture | Size now |
| --- | --- |
| A waving hand (`game/areas/mine/crew_digger.gd`) | 5 x 5 |
| A pile of fallen rocks, now your darkest blocks with cracks | 32 x 32 each, 4 of them |
| A thrown rock (`game/areas/mine/helper_show.gd`), now a piece of a block with an outline | 9 x 9 |
| The crew axes in copper, bronze and iron: your axe, recoloured (`game/screens/workers/axe_picture.gd`) | 14 x 17 |
| The small sign above a Worker in the Forest who stopped or has a worn axe (`game/areas/forest/crew_show.gd`) | 20 x 23 |

## Sawmill (Milestone 3)

The small saw on the sign and the button is yours. Made by Claude on `game/assets/art/sawmill.png`:

| Picture | Size now |
| --- | --- |
| Sawmill: the table | 66 x 30 |
| Round saw blade, in 3 turns | 27 x 27 |
| Drive wheel, in 2 turns | 15 x 15 |
| Sign on a post, for a place to build | 34 x 40 |
| Oak plank and blue oak plank | 18 x 9 |
| Oak beam and blue oak beam | 20 x 13 |

Made by Claude on `game/assets/art/workbench.png`:

| Picture | Size now |
| --- | --- |
| Workbench | 52 x 30 |
| Sled for logs, pulled to the right | 34 x 16 |

Made by Claude on `game/assets/art/base.png`:

| Picture | Size now |
| --- | --- |
| Storehouse, 3 levels | 62 x 50, 72 x 62, 80 x 76 |
| Barracks, 3 levels | 64 x 50, 76 x 62, 84 x 78 |
| Sign for each of them | 34 x 40 |

Your copper, bronze and iron axes are your own axe with other colours. The oak and blue oak handles are the handles from
before with other colours.

## Campfire and plants (Milestone 3)

Your own: herb, berries, mushroom, glowcap and goldleaf. Made by Claude on `game/assets/art/camp.png`:

| Picture | Size now |
| --- | --- |
| Campfire with a pot, in 3 pictures | 38 x 36 |
| Moonflower | 14 x 18 |
| Bowls: herb soup, berry jam, mushroom stew, glow soup, golden stew, moon tea | 18 x 15 |
| You, bending down to pick something | Your Worker, tilted in code |
