# Knoflook Idle rebuild plan

Dec 23, 2026 · @Dennis

Knoflook Idle gets rebuilt from zero in Godot, for Android phones, in parts that are each finished before the next one starts. The look stays; the code, the balance and the clutter do not.

## Summary

The mine is the heart of the game, and the way down is locked. Each new area gives you what you need to open the next layer, so everything you build pulls you deeper. The first real test is small: is digging fun on its own, with nothing else in the game?

| Topic | Plan | Where it comes from |
| --- | --- | --- |
| Goal | Finished areas, more fun mining, less clutter, smooth on the phone, clean code | You chose it |
| Platform | Android phones only, upright, Godot 4.8 and GDScript, like Knoflook Nights | You chose it |
| Look | The old graphical style with more depth and light: a flat 2D mine, and sprites in small 3D worlds for the areas | You chose it |
| Mine | Discoveries, tool builds, better bosses, and depths locked behind requirements | You chose it |
| Workers | Each one levels up individually, and some gates need Workers of a certain level | You chose it |
| Areas | Forest, Fishing, Farm and pens, Dungeon, Raid | You chose it |
| Removed | Hunting grounds and Mountain quarry | You chose it |
| Fishing | Workers fish while you are away; you walk, row and fill your own fishing log | You chose it |
| Idle or active | From digging by hand to leading a crew that digs by itself; playing stays 2 to 3 times as fast, and only you open what is found | You chose it |
| Online | Offline first; sign-in, online saves and leaderboards in the last milestone | You chose it |
| Ascension | Returns, in a late milestone | You chose it |
| Old saves | Everyone starts fresh; old players get a small cosmetic thank-you | You chose it |
| Growing | A foundation where a new area plugs in without changing the old ones | You chose it |
| Order and numbers | The milestones, gates and amounts below | Proposal |

The current HTML game stays online and untouched until the new one is better.

## What the rebuild fixes

Most of these were found while playing and reading the current game for the Forest, Workshop, Dungeon and Farm plans.

| Problem in the current game | Answer in the new one |
| --- | --- |
| Areas were started before the last one was finished | One area per milestone, and nothing new until its gate is met |
| Each area has its own code for walking, crews and time away | One shared system for each, used by every area |
| Stations catch up one after another, so the Anvil misses planks the Sawmill made that same night | Time away is replayed in time order for the whole game at once |
| Forest Workers spent about 8% of their time chopping | Workers go straight to the next job, and a test measures it |
| Areas feel separate from the mine | Every area makes something a mine gate needs |
| Six kinds of currency | Gold for everything, plus ascension points later |
| Much on screen from early on | A tab, button or number only appears once you can use it |
| Checks are run by hand | GitHub runs them at every change; a failing build is not published |

### What replaces Hunting and the Quarry

They also supplied materials, so those move:

- **Stone and granite** come from the mine, as blocks in the deeper layers.
- **Meat** is dropped. Fish and Farm food do all the healing.
- **The hunter’s place in the Raid** goes to the fishing crew.

Both could return one day as a new area, because the foundation allows it.

## The core loop

1. **The mine** gives ore, stone, gems and gold, which pay for Workers.
2. **Workers** gather and make things in the areas and the Workshop, also while you are away.
3. **Areas and Workshop** turn wood, fish, crops and relics into gear, food and beams.
4. **The gate** asks for that gear, a key item and levels. Then its boss wakes up.
5. Behind it are a deeper layer with better ore, and something new to do.

A small gate beside your depth always leads to the next gate. Tap it to see what it still needs and where that comes from. A dot tells you that something changed. Chosen by Dennis on 24 December 2026.

## The mine

You tap or hold to dig, straight down through seven layers you already know. Each layer ends at a sealed gate, so depth is something you earn.

How digging works, chosen on 23 December 2026:

- **You are a Worker** with a lantern and a pickaxe, who finds their own way through the dirt. Every block has to go,
  so where to dig is not a choice. You set the pace and you strike when it counts. Changed on 24 December 2026.
- **Hold or tap anywhere:** holding digs at a steady pace, tapping is up to twice as fast. Where your finger is
  doesn't matter. Without touching, nothing happens until you have the Steady arm. See "From digging yourself to
  leading a crew".
- **The way:** down under you, then column by column from the ground, from the side. With the Chisel from the top.
- **Charges:** digging fills three crystals at the bottom, one per 35 hits. With one ready, your pickaxe glows.
- **Power moves:** a flick uses a charge, and starts where your finger is. Down: a smash through that whole column.
  Sideways: a dash through that whole row. Up: a high leap and a shock that hits the top block of every column.
  Each does 5 times your normal damage. Without a charge you go there and give one normal hit.
- **Good aim pays:** ore broken by a move gives 2 instead of 1. 5 blocks at once is "Nice!", 8 is "Great!", with some
  gold and experience. Columns that fall because of a dash count too.
- **Hits:** the first dirt takes 3 hits, and deeper dirt gets tougher.
- **Breaking** throws pieces of the block and dust, with a small shake, a tick of vibration and a sound.
- **Rooms:** every 10 rows of dirt (60 blocks) lie on a stone floor you can't dig. "12 left" at the top counts the
  blocks that still have to go. When all are gone the floor cracks and collapses, you drop into the
  next room, and you get bonus experience. So you clear everything before you go deeper.
  It was 5 rows until 0.3.6. Dennis asked for longer stretches on 30 December 2026, and chose: 10 rows, every block
  still has to go, and caves, doors and events come less often but give more. The gates stay at 100 and 250 m. The
  camera shows the whole room when you stand at the bottom. An older save starts in a fresh room, about as deep.
- **Ores:** hidden, until one side of the block is open. Then you see them, with a glint now and then, so you can
  aim at them. An ore takes more hits, and you hear it when you hit one.
- **Bag and gold:** what you dig up goes into your bag. There you sell one, all of one kind, or everything.
  A lock keeps an item from being sold; gems are locked from the start.
- **Sharper pickaxe:** gold for +1 damage per hit, more expensive each time. Tool builds go on from here.
- **Learning by doing:** a hand shows the first tap, the bag appears with your first ore, coins fly to your
  gold, and the pickaxe button glows when you can pay for it.
- **Falling dirt:** dirt with nothing under it falls, the whole column up to the first open place. It never
  hurts, never traps you and never stops your digging. A column beside you falls quickly; above you it trembles
  longer. Each block lands with one hit done. When it falls on you, you pop out on top, ride down on it, and go on from there.
- **Looking back:** drag slowly to look up your shaft; the view returns when you dig.

### Gates

Every gate needs all four of its requirements before it opens. At the second gate, part of them already wakes the boss. The depths and amounts are first proposals, to be tuned by playing.

| Gate to | Depth | Gear from the Workshop | Key item | Skill | Workers |
| --- | --- | --- | --- | --- | --- |
| The Caverns | 100 m | Nothing | Old gate handle, found in a side cave | Mining 10 | None |
| Crystal Caves | 250 m | Bronze gear | 20 oak beams, from the Forest | Woodcutting 10 | 2 at level 10 |
| The Deep Dark | 450 m | Deep lantern, burning fish oil | The Pale One, caught in the Cave pool | Fishing 20 | 3 at level 15 |
| Magma Depths | 700 m | Heat suit | 10 cooling meals, from the Farm | Farming 15 | 4 at level 25 |
| The Abyss | 1,000 m | Climbing gear | Vault key, from the Dungeon | Smithing 35 | 5 at level 35 |
| The Core | 1,400 m | Core drill | Titan heart, from the Raid | Mining 60 | 6 at level 45 |

- **Always clear:** a gate lists what it needs from the first time you see it, with progress such as 12/20.
- **Never stuck:** each requirement can be met with what is open at that point. An automatic test proves it.
- **Stays open:** once opened, a gate never closes again, even if you lose a Worker.

**The first gate**, built in step 7 of Milestone 1 with Dennis' answers of 24 December 2026:

- **The boss is the gate.** The floor of the room at 96 to 101 m is the Gatekeeper, asleep, with two sockets: one for the
  handle and one for Mining 10. When you clear that room, what you have goes in. With both, it wakes up.
- **Not ready:** the sockets you miss blink red, and new dirt falls in, so you can dig on right there.
- **The old gate handle** lies in the first side cave you open below 60 m. When you passed them all, a crack
  appears at the gate itself, so nobody gets stuck.
- **Mining 10** comes at about 60 to 65 m by just digging. The first time it only shows that gates look at your level.
- **Opening:** after the chest the handle turns, the gate slides open with light from below, and you fall 3 rooms, to
  120 m, past "The Caverns" in big letters.
- **Behind it:** The Caverns, with 3 hits tougher dirt, and 2 of every ore.

**The second gate**, step 7 of Milestone 2, with Dennis' answers of 26 December 2026. Built in three parts:

1. **The gate with its sockets, built.** The floor of the room at 246 to 251 m is cold stone around a seal of crystal.
   - **Boss now, gate later:** the bronze gear and 2 Workers at level 10 (in the mine or on the Drill, any job counts)
     wake the boss. The 20 oak beams and Woodcutting 10 come after its boss. They need the Forest, so the gate opens in
     Milestone 3.
   - **Dig on in the last room:** that room fills up with new dirt and other ores every time you clear it.
   - **Already deeper than 250 m:** you start in that room again and keep everything.
   - With both sockets full the seal lights up, and something behind it moves.
2. **The first half of the fight, built.** See Bosses.
3. **The second half, and the rewards.** After the win the gate shows two empty sockets, for the beams and Woodcutting.

### The Caverns

Step 6 of Milestone 2, with Dennis' answers of 25 December 2026. Numbers are in `game/areas/mine/content.json`.

**Part 1, built:**

- **Look:** his blocks in cold blue-grey, with falling drops and puddles. Chosen from three examples. The lantern looks
  warmer there.
- **New ores:** iron from 140 m, and amber as the gem of this layer. Silver waits for the Crystal Caves.
- **Iron** is tough but always possible. Your pickaxe and your Workers do a third of their damage on it until you have
  the bronze pickaxe. The Drill and power moves always do all of theirs. Iron always shines a little, so nobody takes
  it for coal.
- **Iron bars:** 2 iron ore and 3 coal, one minute each.
- **Slimes:** about one in 33 broken blocks lets a green slime out. It hops around for 14 seconds and never hurts you.
  4 taps, and you get gold, 3 ore and sometimes a gem. Your Workers leave it alone.

| Iron | What it does |
| --- | --- |
| Your pickaxe | 3.4 times damage, sharpen up to 17 times |
| Your helmet, chestplate | Stops the first three hits; 3 extra hearts |
| Pickaxe, helmet for one Worker | Hits twice as hard; 80% faster while you are away |
| Bit, engine | 130% harder; twice as fast, burns 120% more |
| Tank, cart | 400 coal; 45% chance of one more ore |

**Part 2, built.** His answers of 25 December 2026:

- **New events**, in turns with the four old ones, and only in The Caverns:

| Event | What happens |
| --- | --- |
| Bats | A swarm of 12 flies up, each with gold or ore. Swipe or tap through them and they drop it. The ones you miss fly away with it. No crystal is used while they are there. His own bat from Knoflook Nights |
| Flood | Water rises for 36 seconds. Clear the room in time for gold and 14 extra ore. Too late: it drains away, and you just dig on |
| Glow worms | The lights go out, and a line of worms leads over 12 blocks. Your Worker follows it by itself. At the end lies a big piece of iron or amber |

- **New side caves**, in turns with the four old ones:

| Side cave | What happens |
| --- | --- |
| Underground pool | Bubbles come up in one of 5 spots, 5 times. Tap there in time: gold, ore, a gem or a find. Later you can fish here |
| Slime nest | Three slimes in front of a chest, 3 taps each. They can't hurt you, and there is no hurry. Then the chest opens |
| Iron vein | A wall of iron, with amber at the bottom, that you break yourself |

- **Cave animals:** a fifth page for the book: blind fish, glow worm, cave crab, bat, snail and white spider. You only find
  them behind the gate, and the page is a secret until the first one. Full page: slimes come 50% more often and give 2 more ore.
- **250 m:** the second gate, see Gates.

### Discoveries

The goal is something unexpected about every two minutes of digging.

| Discovery | What happens |
| --- | --- |
| Side caves | A crack in the wall opens a small cave: ore, a chest, a find or an old camp. A trapped Worker joins in Milestone 2 |
| Mystery doors | A choice with a price |
| Events | Something changes the next moments: a gold rush, a cave-in, a gas leak or lights out |
| Secrets | Fossils and artifacts that fill the collection book. No notes and no story |

Each layer has its own set, and only digging yourself can find them. Chosen on 24 December 2026, built in three parts:

1. **Side caves and the collection book**
   - About one room in 4 has a crack in its side wall, with light shining through. Any flick to that side goes for it,
     wherever your finger starts: you dash through that row and break it open, for one crystal.
   - The floor waits: when the room is empty and the cave is still closed, nothing breaks until you went in or pressed
     Skip the cave. Without a crystal you get one there. (Dennis, 24 December 2026)
   - You walk in and the shaft waits. Hold or tap anywhere to do the next thing. When all is done you walk out; a
     flick back takes you out sooner.
   - Inside is a vein of rich ore, a treasure chest, a find, or an old camp that fills all crystals. Every four
     caves have each kind once.
   - The book is a tab in the bag, with 4 sets of 6: fossils (+5% experience), lost kingdom (+5% gold), old miner
     (crystals fill 10% faster) and strange things (+5% ore). A full set works for good. You find them in caves and
     now and then in the dirt, never the same one twice.
2. **Events**
   - About one room in 5, never one with a side cave. First a rumble and its name, then about 30 seconds with a bar
     for the time, also into the next room. You see all four before one comes back. It never costs gold or ore.
   - Gold rush: every block you break gives gold, more the deeper you are.
   - Gas leak: gas fills the room and makes you up to 2.2 times slower. A flick up with a charge blows it all away, for
     a small bonus. Without a charge it only helps a bit.
   - Cave-in: starts when the room is half empty. Loose rocks fill it up again, each with ore in it. Never on you.
   - Lights out: your lantern goes out, 8 blocks of the room turn into ore, and all ore glints in the dark.
3. **Mystery door**
   - About one room in 6, never one with a side cave. It rises from the stone floor of a cleared room, and the floor
     waits. Tap it to go in, or tap beside it to go on.
   - Behind it is a vault. Take 60 gold plus 1 for every metre: always safe. Or dig for more: 1 in 2 for 3 times as
     much and a gem, else it caves in and you get nothing. You never lose what you had.
   - The buttons say exactly this. The luck of a door is fixed, so closing the game doesn't change it.

### Tool builds

Your pickaxe has three parts, and you can swap them at any time. The metal sets its strength; the parts decide how it plays.

| Part | Examples |
| --- | --- |
| Head | Point (strong critical hits), Hammer (breaks blocks around it), Chisel (cracks a whole column) |
| Handle | Long (reaches further), Light (faster), Heavy (more damage to bosses) |
| Gem | One of the nine gems, each with its own effect, such as fire that spreads through coal |

The first parts, built in Milestone 1:

| Part | What it does | Made from |
| --- | --- | --- |
| Hammer | Half damage to the 4 blocks around it | 8 stone, 4 copper ore, 40 gold |
| Chisel | Half damage to the 4 blocks under it | 8 copper ore, 4 coal, 40 gold |
| Long handle | Hits blocks 2 away, without jumping | 8 coal, 4 stone, 25 gold |
| Light handle | Hits a third faster | 6 copper ore, 6 coal, 25 gold |
| Amethyst | Hit an ore, and the rest of its vein lights up | 1 amethyst |
| Topaz | Now and then lightning jumps to 3 other blocks | 1 topaz |

A part you made is yours for good, and swapping is free at any time. Damage from a part has its own colour.

That gives 81 combinations from only 15 parts. A good test of a new part is whether it makes you dig differently.

### Drills

Drills dig by themselves, each with a Worker riding it.

**The first Drill**, step 5 of Milestone 2, with Dennis' answers of 25 December 2026. Numbers are in
`game/areas/mine/content.json` (drill) and `game/areas/workshop/content.json`:

- **Getting it:** an old broken Drill lies in a side cave below 100 m. Repair it on the Anvil with 10 bronze and 10
  copper bars.
- **Rider:** someone you sent home comes back, and you choose which of your two Workers rides. Swapping is free. Their
  level and trait make the Drill better, and they gain experience. Their talents and pickaxe don't work on it; their
  helmet does while you are away.
- **Digging:** down a whole column of its own from the top, then it flies to the next. The last block of a room where
  something waits stays yours. Without parts it digs at 40% of holding.
- **Coal:** you fill the tank. 1 coal is a minute of digging. When it is empty the Drill stands still and asks for more.
- **Away:** at half speed until the tank is empty, and the window tells when it stopped.
- **Window:** tap the Drill in the Workshop, or its button with the gauge in the mine.

| Part | Copper | Bronze |
| --- | --- | --- |
| Bit | 30% harder | 70% harder |
| Engine | 25% faster, burns 30% more | 60% faster, burns 70% more |
| Tank (30 without) | 90 coal | 200 coal |
| Cart: chance of one more ore | 15% | 30% |

Each Drill has its own upgrades, in more metals later:

| Upgrade | What it does |
| --- | --- |
| Bit | Breaks harder rock; made from bars |
| Engine | Digs faster, burns more coal |
| Tank | Runs longer while you are away |
| Cart | Brings more ore |

Other upgrades need Drills before you can get them:

| Upgrade | Needs | Gives |
| --- | --- | --- |
| Hard rock seams | 1 Drill with an iron bit | Rich ore that no pickaxe can break |
| Rail line | 2 Drills | All ore reaches the surface faster |
| Side shafts | 3 Drills | Drills open side caves for you to explore |
| Pump station | 4 Drills with a big Tank | Drains flooded rooms with their own secrets |
| Core drill | 5 Drills and the best bars | The gear for the gate to The Core |

Drills bring in the bulk. Your pickaxe stays the tool for discoveries, rare gems and bosses.

### Bosses

One memorable boss at each gate replaces a boss every 100 m. Holding a finger to block and parry stays.

- Each boss has two phases, clear warnings before every attack, and one trick of its own.
- The trick fits the layer: the Crystal Caves boss makes mirror copies of its hands, and the Deep Dark boss puts out your lantern.
- Gear and food make a fight easier, but good timing can win one early.
- **The controls, chosen by Dennis:** a tap hits, holding is your shield, raising it just before an attack lands is a
  parry. A flick to a side dashes two places, a flick towards the boss spends a crystal on a heavy hit.
- Beaten bosses can be fought again for their materials. Workers can’t do this for you.

**The first boss, the Gatekeeper,** guards the gate at 100 m. Built in three parts:

1. **The fight on the floor.** The stone floor opens its eyes. You have 6 hearts. A punch comes up where you stand (1
   heart, none behind your shield, and you can dash away). A slam hits the whole floor (2 hearts, 1 behind your shield).
   A parry costs nothing and stuns it for 2 seconds, in which every hit counts double. For now only from the test menu.
2. **Wave, falling rocks and the second phase.** In a wave, fists come up one after another from one side to the other
   (1 heart, none behind your shield). At half of its health it tears itself loose and hangs above you: you get 3 hearts
   back, hit it from below and flick up for a heavy hit. Its fists now come down, and a slam drops all of it on you.
   There it also lets 4 rocks fall where you see shadows (1 heart). About half of them hold ore, which is yours unless
   that rock hits you.
3. **Winning, losing and rewards.** The boss wakes up when you clear its room at 100 m; before that it looks like any
   stone floor. You lose nothing when it beats you. A window says what hit you most, with a tip, and you try again at
   once or dig first: then you are thrown into the room above. That room fills up with new dirt and other ores every
   time you clear it (no caves, events or finds), and a button takes you to the boss whenever you want.
   - **First win:** a big chest with 500 gold, 8 of each ore and a gem, the Heavy handle (50% more damage to bosses),
     a fourth crystal for good, and a trophy in the book with your best time.
   - **Fighting again:** with the button beside the trophy. You come back to where you were, win or lose. A win gives
     a small chest: 80 gold, 3 of each ore, and a gem 1 in 4 times.

With a pickaxe you normally have at 100 m, the whole fight takes a bit over a minute, and most people win the first or
second time. Made easier twice on 25 December 2026,
because Dennis found it too hard for a first boss: 6 hearts, 0.4 seconds to parry, 2,000 health instead of 2,800, longer
warnings and more rest between attacks, and it speeds up less.

**The second boss, the Mirror Golem,** guards the gate at 250 m. Changed by Dennis on 26 December 2026: it is part of
the back wall, a face of loose stones, with two floating hands on arms of separate stones. Chosen from three examples.

1. **The first half, built and approved.**
   - **Hands, then the face:** a tap hits the hand near you. A hand has its own health. A beaten hand falls apart, the
     face comes close for 3.5 seconds and takes double damage, and then the hand builds itself up again.
   - **A parry** against a hand makes it fall apart at once.
   - **Fist slam:** follows you, stops for a moment, and comes down (2 hearts, 1 behind your shield).
   - **Sweep:** a hand slides over the floor. 3 hits stop it, and so does your shield (1 heart).
   - **Eye beam:** dotted lines show where it comes. A parry sends it back into its own eyes (1 heart).
   - **Crystal spikes:** grow in 4 of the 6 places, where the floor sparkles. A free place is always one flick away.
   - **Find the real hand:** three hands hang there. Only the real one has a shadow and shines. Hit it and it falls
     apart. A copy breaks and throws shards at you.
   - **Waking up:** the seal lights up, stones push out of the wall and form the face, the eyes open, and the hands
     break out. It does that by itself once, and after that only with the Fight button.
   - With bronze gear the first half takes about 40 seconds. A bit harder than the Gatekeeper: most people should win the
     whole fight in about three tries.
2. **The second half, in the dark, built.** Chosen by Dennis on 26 December 2026.
   - **Lights out:** at half of its health the Golem sucks in air and blows. Your lantern and the seal go out, it is
     black for a second, and then its eyes light up. You get 3 hearts back.
   - **In the dark** you see only its eyes, the crystal on each hand, and a smaller light around you. The marks on the
     floor stay as bright as before.
   - **Two fists at once:** one follows you, the other lands beside you, where a dash to that side ends. So you look
     first, and flick to the other side (2 hearts, 1 behind your shield).
   - **Losing** means starting again from the beginning of the whole fight.
   - With bronze gear the whole fight takes about a minute and a half.
3. **Winning, built.**
   - **It falls to pieces:** light breaks out of its face, the crystals burst, the stones fall one by one, the light
     comes back, and the chest stands between the stones.
   - **First chest:** 2,000 gold, 20 iron ore, 10 coal and 3 amber, a trophy in the book, and the **Mirror shield**: a
     round mirror with a crystal edge. From then on every parry gives you a crystal back, in every boss fight.
   - **Fighting again** from the book: 250 gold, 6 iron ore, 3 coal, and an amber 1 in 3 times.
   - After it the gate shows two empty sockets, for the oak beams and Woodcutting. Its room keeps filling up.

## From digging yourself to leading a crew

The mine starts as work for your own finger and slowly becomes a place that runs by itself, with you in charge. Chosen
by Dennis on 24 December 2026: the first digging by itself comes within 15 minutes, the crew digs in your own shaft,
events wait for you, and late in the game the crew digs and you lead. The amounts are proposals, to be tuned
by playing.

### The six stages

| Stage | When | What digs by itself | What you do | Playing is |
| --- | --- | --- | --- | --- |
| 1. By hand | The first minutes | Nothing | Hold, tap, flick | All of it |
| 2. Steady arm | Milestone 1, about minute 8 | Your own Worker goes on slowly when you let go | The same, but you can look around, sell and upgrade meanwhile | 8 to 3 times as fast |
| 3. First Worker | Milestone 2 | A hired Worker takes a column beside you, also while you are away | Hire, feed, give gear, choose talents | 3 to 4 times as fast |
| 4. First Drill | Milestone 2, The Caverns | A Drill with a rider, through whole columns | Upgrade the Drill, keep its coal filled | 3 times as fast |
| 5. The crew | Milestones 3 to 5 | Up to 5 Workers and 3 Drills | Give orders, open what they found | 2.5 to 3 times as fast |
| 6. You lead | Milestone 6 and later | All normal digging, with 5 Drills and a foreman | Orders, power moves, discoveries, bosses | 2 to 3 times as fast |

**Every new layer sets the crew back.** Behind a gate the rock is much harder, so the crew starts at about half of its
share there. For a while your own pickaxe matters most again, until better bars and levels bring the crew back. So you
become idle in waves, and a new layer always feels like yours first.

### Stage 2: the Steady arm

The first upgrade for yourself. It shows up at 25 m, and you can pay for it at about 45 m.

| Level | Your Worker digs, compared with holding | Price |
| --- | --- | --- |
| 1 | 25% | 60 gold |
| 2 | 35% | 150 gold |
| 3 | 45% | 400 gold |
| 4 | 60% | 1,000 gold |
| 5 | 75% | 2,500 gold |

- It starts 2 seconds after you let go. Touching the screen always takes over at once. It goes on behind an open window.
- You buy it in the pickaxe window. It digs calmly: slow swings, soft sounds, no shaking.
- It brings full ore and experience, but its hits don't fill crystals.
- **Caves, doors and finds are only there when you play** (Dennis, 24 December 2026). In a room it enters there are none.
  Caves and doors you miss that way come later, in one of the next rooms you enter yourself.
- When you let go in a room with a crack or a door, it leaves the last block for you. What you dig past yourself is gone.
- It never wakes the boss: the room above the boss fills up with new dirt until you go down.
- In Milestone 1 it works while the game is open. Digging while the game is closed comes in Milestone 2, together with
  the screen that tells you what happened.
- Holding stays faster than the highest level, and tapping stays about twice as fast as holding.

### Stages 3 to 5: the crew in your shaft

- **Each has a place:** every Worker takes a column of their own, and a Drill goes down a whole column. Nobody takes the
  block you are working on, and nobody gets stuck: falling dirt carries them, like you.
- **What makes them faster:** their level, their pickaxe, their talents and food for Workers; bit, engine and rider for
  Drills.
- **Rooms go faster and faster:** a full room by hand takes about 45 seconds. With a full crew that fits its layer, and
  you playing, about 15.
- **Orders**, one tap at the side of the mine, from the second Worker on:

| Order | What the crew does |
| --- | --- |
| Go deep | The quickest way through each room |
| Get ore | Takes the ores first, and also digs seams in the walls. Goes down at half speed |
| Follow me | Works right next to you: your power moves hit harder, for each Worker beside you |

- **At a gate** the crew cannot go on. It then digs seams in the walls, so a night is never wasted.
- **In a boss fight** the crew steps aside. Bosses are for you.

### Stage 6: you lead

- **The foreman**, your best Worker, chooses the order that brings the next gate closer. You can always overrule it.
- **Rally:** a full set of crystals can be spent at once, to make the whole crew dig three times as fast for 20 seconds.
- **The day changes:** you open the game, open what was found, spend what was earned, lead for a few minutes and fight
  when you are ready. Five minutes is a good visit, and an hour still pays.

### Events wait for you

Changed by Dennis in step 6: caves and doors don't go on a list, they only come when you play.

- An event that comes up while nobody touches the screen doesn't start. You get a note, and it waits.
- A button at the side of the mine shows how many wait. Tap it and choose one: it starts in the room you are in.
- 5 can wait. When it is full, nothing new is added and it says so. More room with a bigger Storehouse is an idea for
  later.
- The crew of Milestone 2 follows the same rules, unless Dennis chooses something else then.

### While you are away

Chosen by Dennis on 25 December 2026, built in Milestone 2, step 3:

- **Where:** Workers first go deeper, about a third of the layer in a full night (36 m to 72 m, for example), and then dig
  ore from the walls, which is harder. A shorter time away goes less deep, and a break of less than about an hour and a
  half leaves your room as it is. Never into the room of a closed gate.
- **Pace:** half speed, for 8 hours at most, which can grow later. Your own Steady arm also digs at half speed.
- **Caves, doors and events** are skipped. When there was a crack or a door in the room you left, it comes back later.
- **Finds:** about one full night in three they found something: a gem, a gold nugget or a lump of ore.
- **Coming back:** your Worker waves from a pile of ore. Tap it, it all flies to you, and a window tells how deep they
  went, what came in, who gained levels and why they stopped. The mine waits until you have read it.
- **Short breaks** under 5 minutes only give a note at the top.
- One night of one Worker is worth about one good upgrade and 5 to 9 levels. The numbers are in
  `game/areas/mine/content.json`, under night.
- Later: Drills stop when their coal is gone, and Workers slow down when the pantry is empty. The window says so.

### What always stays yours

Power moves and crystals, bosses, opening discoveries, finds for the book, rare gems, and building your pickaxe. Hits of
the crew don't fill crystals. Blocks they break give you half of the Mining experience.

### Where each part is built

| Milestone | Added to the mine |
| --- | --- |
| 1. The mine | Step 6: the Steady arm, and events that wait for you |
| 2. Workers and Workshop | The first two Workers in your shaft, time away, the return screen, the first Drill, Go deep and Get ore |
| 3. Forest | The third Worker, a second Drill and the rail line, Follow me, a longer list with the Storehouse |
| 4. Fishing | The fourth Worker, a third Drill, and Drills that open the way to side caves for you |
| 5. Farm and pens | The fifth Worker, a fourth Drill, meals that make the crew faster |
| 6. Dungeon | The fifth Drill, the foreman and the rally |
| 8. The long game | Ascension perks that let you start with some of this |

### How we know it works

Three robot players play every layer in the tests: one that never touches the screen, one that only holds, and one that
taps and uses power moves.

- Playing has to be 2 to 4 times as fast as not touching, in every layer from Milestone 2 on.
- The robot that never touches the screen also gets to every gate in the end, except that it cannot beat its boss.
- No upgrade for the crew makes your own pickaxe useless: your hits stay at least a third of the total while you play.

## Workers and time away

### Your first Worker (chosen by Dennis, 24 December 2026)

- **Where:** the first side cave you open deeper than 30 m. You hear calls through the wall. The handle of the gate goes
  first when you still miss it past 60 m. If you walk out without choosing, they are in the next cave.
- **Freeing them:** three Workers wave behind fallen rocks, twice as tough as the dirt there. You break the rocks, and
  choose who joins you for nothing. The other two walk home, and can be hired later.
- **Each is different:** a name, a colour, a face, a rarity and a trait. The first three are common, with Quick hands (a
  quarter faster), Strong arms (hits ore twice as hard) or Golden touch (1 in 4 ores gives one more).
- **In the shaft:** they dig a column of their own from the top, at a quarter of your holding speed, and then take the
  next free one. They never touch your column, unless it is the last one with more than one block.
- **What it gives:** all ore goes in your bag, you get half of the Mining experience, and the Worker their own. No crystals.
- **Power moves:** they jump up in time, and cheer when 5 blocks or more break.
- **When you let go:** the Steady arm still digs, and your Worker digs on. Rooms you don't dig yourself have no caves or
  doors; those come later. In a room with a crack, a door or the boss next, the last block is for you.
- **Behind another tab** only your Worker digs on. While the game is closed, see "While you are away".
- **In a boss fight** they step aside.

### Levels and talents (chosen by Dennis, 25 December 2026)

- **Levels** go from 1 to 50 and give 3% speed and 3% strength in turns. At level 50 a Worker digs at about 75% of your
  speed, before talents. A small cheer in the mine shows every level.
- **Pace:** about 20 minutes of playing to level 10, about two hours to level 20, and level 50 is for the long run.
- **Talents** at level 10, 20, 30 and 40 change what a Worker does. Each time you pick one of two: the first fits their
  trait, the second is for everybody. The numbers are in `game/content/workers.json`.

| Level | Quick hands | Strong arms | Golden touch | Everybody |
| --- | --- | --- | --- | --- |
| 10 | Double tap | Crushing blow | Nose for ore | Whole row |
| 20 | Quick feet | Shatter | Gold dust | Rock throw |
| 30 | Rhythm | Follow through | Lucky vein | Second wind |
| 40 | Whirlwind | Quake | Treasure | Team spirit |

- **Choosing** is when you want: a red dot on the Workers tab, and Choose a talent on their card. The first pick is free,
  changing costs 50, 150, 400 or 1,000 gold.
- **Their page** shows a big picture, speed, strength and the whole path, also the talents that come later.

Workers are people you raise, not numbers you buy. A handful of strong ones you know by name should matter more than a crowd.

- **Own level:** every Worker gains experience from the job they do, from level 1 to 50.
- **Choices:** at levels 10, 20, 30 and 40 you pick one of two talents, so two miners can end up different.
- **One home for all:** a single Workers tab shows who does what. Any Worker can do any job, and their traits make them better at some.
- **Catching up:** new Workers level faster up to the level of your best one, so a late hire is never useless.
- **Kept from the current game:** faces, rarities, gear, traits and one shared pantry.

|  | Workers while you are away | You, playing |
| --- | --- | --- |
| Speed | Half of their normal pace | Full pace, plus your own digging |
| Limit | 8 hours, longer with a bigger Storehouse | None |
| Finds | Ore, logs, common fish, crops | Also rare finds, side caves, bosses and new log entries |
| Needs | Food in the pantry | Nothing |

When you return, one screen shows what was made, who gained levels and what ran out. Half pace and 8 hours are starting points for balance.

## The areas

Five areas, each with something for Workers to do while you are away and something only you can do.

| Area | Workers do | You do | First version | Added later |
| --- | --- | --- | --- | --- |
| Forest | Chop the trees you choose | Chop with good timing, find rare plants, fight region bosses | Greenwood, Willow marsh | Maple hills, Yew vale, Elder grove |
| Fishing | Fish from boats, day and night | Walk, row, cast, fight the fish, fill the log | The lake, Willow river, Cave pool | Mountain lake, Misty marsh, Sunken quarry, Storm bay |
| Farm and pens | Plant, water, harvest, collect | Swipe to farm, breed animals, find hybrids | 3 fields, 6 crops, chickens and cows | More crops, sheep, orchard, slimes, season events |
| Dungeon | Fight in your party | Choose the party, rooms and fight moves | 3 floor themes with bosses | 4 more themes, daily run, curses |
| Raid | Every crew fights together | Prepare supplies, lead the phases | Stone colossus, Ancient wyrm | Hollow king, Deep titan |

### Forest

Chosen by Dennis on 27 December 2026:

- **Feeling:** a calm walk. A quiet, green place after the dark mine, without any hurry. Only the boss is exciting.
- **World:** small clearings of about two screens, joined by paths. A small 3D world with flat sprites.
- **Looks:** every region gets its own, chosen from three pictures on 27 December 2026. The Greenwood is a deep forest with
  beams of sunlight and glowcaps at night. The Willow marsh is an open, sunny meadow with water. The Maple hills are an
  autumn forest with a brown path, the ruin and the shrine.
- **Walking:** tap the ground and you walk there. Tap a tree and you walk to it and start chopping.
- **Chopping:** you swing by yourself, about 8 swings for an oak. The axe flashes white at its highest: a tap then is a
  strong hit, and good ones in a row hit harder. The fifth is one big swing that also hits the trees beside it. A miss
  only starts the row again. Doing nothing also works, only slower.
- **A tree falls** over, breaks into logs that slide to you, and leaves a stump. A young tree grows from it, and after
  three minutes it is big again.
- **Your axe** is in your hand, with its own sharpness for gold. Later it also comes in copper, bronze and iron.
- **His own tree:** Dennis drew a new, bigger oak on 27 December 2026. The Forest uses it everywhere.
- **Paths (chosen by Dennis on 27 December 2026):** one forest without loading. You walk along a path and the next
  clearing comes into view. The Greenwood has three clearings: your camp, which becomes the Base; the oaks, with more
  trees; and the deep clearing, which is darker and has the tougher blue oaks with better logs.
- **A closed path** has a big fallen tree over it. You chop it once, from Woodcutting level 3 and level 7.
- **Regions:** the Greenwood and the Willow marsh in Milestone 3, the Maple hills in a later one.
- **Opens:** when the Mirror Golem is beaten and the gate asks for oak beams. Then the Surface tab appears.
- **Workers:** a Worker gets the job Forest. You choose which trees they chop and how many logs to stop at. They go on
  while you are away.
- **Workers in the Forest, chosen by Dennis on 27 December 2026:**
  - At your log limit they stop. They don't go back to the mine by themselves.
  - Their traits also help with trees, such as Strong arms.
  - Each needs an axe of their own, and it wears out with use. The first one lasts about one night (8 hours). A worn
    axe is blunt: they go on at half speed.
  - A worn axe is sharpened for gold. Each time it lasts a bit shorter, until you make a new one at the Anvil. Better
    metal lasts longer.
  - They can chop in the same clearing as you, or in another one.
  - Their orders are on their page, on the Workers tab: the job, a clearing you opened, the kind of tree and the log limit.
  - You see them walk and chop, in their own colour and with their own axe. The logs slide to them, and all go in your bag.
  - They choose a tree where nobody is. If you tap theirs, you chop it together and it falls faster.
  - The first axe is a copper one, made at the Anvil from copper bars and a few oak logs.
  - Every trait and talent has a version for trees.
  - The log limit is how many you have. They start again by themselves when you used some.
  - Someone who stopped or has a worn axe: a red dot on the Workers tab, a line on their card, and a small sign above
    their head in the Forest. No note at the top.
  - Woodcutting: as in the mine. You get half of the experience from their trees, and all of it from a tree you chop
    together. They get their own.
- **Workers in the Forest, built (0.3.2-alpha).** Every Worker can chop there at the same time; the mine and the Drill keep
  room for one, so there they swap. While you are away they chop at about a third of their speed. One night then brings
  about 6,000 to 8,500 gold in logs with a copper or bronze axe, like a night in the mine; the price of logs went down for that.
- **To find:** plants and mushrooms, animals (with a golden deer now and then), ruins and shrines, a travelling merchant.
- **Day and night:** slowly from one to the other, with your lantern and glowing mushrooms in the dark. No weather yet.
- **Sawmill:** beside the Furnace in the Workshop, and it works like the Furnace.
- **Sawmill and Crafting, chosen by Dennis on 27 December 2026.** Built in two parts: first the wider Workshop with the
  Sawmill, then the workbench.
  - **Room:** the Workshop becomes one wider room. You swipe sideways from the Furnace and the Anvil to the Sawmill and the
    workbench.
  - **Getting the Sawmill:** an empty spot with a sign. You bring oak logs and gold, and see it being built.
  - **Sawing:** logs become planks, and planks become beams. Each kind of wood has its own. It works like the Furnace: you
    put wood in, it saws by itself, also while you are away, and you take it out.
  - **Crafting** is a skill of its own. Sawing and making things give experience. Higher levels open new things to make and
    make sawing faster.
  - **Workbench:** for everything made of wood. The Anvil stays for metal. First: better axes for you (copper, bronze and
    iron), handles for your pickaxe, and a sled for logs. The axes of your Workers move there from the Anvil.
  - **Your new axe** starts without sharpness, but is much stronger by itself.
  - **Handles:** oak and blue oak versions of the Long, Light and Heavy handle, each a bit better.
  - **Sled:** it follows you through the Forest and fills up with logs. Each tree you chop gives one extra log.
  - **Oak** is for the first things, buildings and the gate. **Blue oak** is for iron tools and the best handles.
  - A Worker at the Sawmill comes later, with the Base.
  - **Part 1, built (0.3.3-alpha).** The Sawmill costs 40 oak logs and 500 gold. Two logs make a plank and four planks make
    a beam. Oak beams open at Crafting level 3, blue oak planks at 5 and blue oak beams at 8. Every level makes sawing 2%
    faster. 160 oak logs are enough for the 20 beams of the gate, which takes them in step 9.
  - **Part 2, built (0.3.4-alpha).** The workbench stands beside the Sawmill and makes one thing at a time, also while you
    are away. It teaches Crafting too. Your axes: copper (Crafting 2, 240%), bronze (5, 420%) and iron (9, 720%); a full
    sharp old axe hits for 220%. A new one is always stronger than the one before at its sharpest. Handles: oak
    (Crafting 4) and blue oak (9). Long also hits 10% or 25% harder, Light is 50% or 70% faster, and Heavy does 75% or
    100% more damage to bosses. A better handle takes the place of the plain one at once. The sled (Crafting 4) gives one extra
    log for each tree you chop yourself. Crew axes moved here from the Anvil; bronze ones now need Crafting 4 and iron ones 8.
- **The Base:** the first clearing is your own place. You build the Storehouse (more room for waiting events and wood) and
  the Barracks (a third Worker) from planks, and see them stand there.
- **Worker tickets and the reel, chosen by Dennis on 27 December 2026,** for step 5, the Base. The examples are
  `docs/examples/ticket_reel.gif` and `docs/examples/chest_reel.gif`.
  - **Ticket:** used at the Barracks. It tears in two, a reel of Workers spins and stops on yours, who jumps out with rays in
    the colour of their rarity, and then their name and trait. A rarer Worker gets a bigger show.
  - **Big chests,** such as those of bosses: the same reel, with prizes. The main prize gets the show, and the rest flies
    out after it. Small chests in the side caves open quickly, without a reel.
  - **Fair:** a tap skips it. The prize is known before the reel spins, and it never pretends that you almost won something
    better. The chances are shown beside the button. Tickets are only earned by playing, never bought with real money.
  - **Where tickets come from:** a random drop from blocks, and a reward in different places. They are rare.
  - **Rarity:** a higher one has higher base stats and better traits.
  - **Barracks full:** a warning, and you have to fire a Worker before someone new can join.
- **The Base in detail, chosen by Dennis on 29 December 2026.** Built in three parts: first the two buildings, then the
  tickets with the rarities, then the reel for boss chests.
  - **Buildings:** fixed spots with a sign on your camp. Three levels each, and each level looks different: oak planks, then
    beams, then blue oak.
  - **Storehouse:** more waiting events (8, and more with each level), longer time away (10 and then 12 hours), higher
    limits for the logs of your Workers, and you see your piles grow beside it.
  - **Barracks:** room for 3, 4 and 5 Workers. Tickets are opened there.
  - **Tickets come from:** blocks, trees and side caves, about 1 a day in all with normal playing. The first win from each
    boss always gives one, also for bosses beaten before the Barracks was there. Beating a boss again gives one about 1 in 10
    times. Every 10th level of Mining, Woodcutting and Crafting gives one.
  - **Chances:** Common 55%, Uncommon 27%, Rare 12%, Epic 5%, Legendary 1%.
  - **Stronger at the same level:** speed and damage +8% for Uncommon, +18% Rare, +30% Epic, +50% Legendary.
  - **Traits:** Uncommon and Rare have the three traits of now, but stronger. Epic and Legendary also have their own, such as
    an axe that never gets blunt, or finding gems.
  - **Barracks full:** a warning, and you fire a Worker before the ticket opens. The game asks if you are sure.
  - **Firing:** the pickaxe, helmet and axe come back to you. The new Worker starts with half of the experience.
  - **Reel for chests:** every boss chest, also when you beat the boss again. Gold, ores, gems and now and then a ticket.
  - **Part 1, built (0.3.5-alpha).** Storehouse: 8, 10 and 12 waiting events, 10, 12 and 14 hours away, and log limits up to
    2500, 5000 and 10000. Barracks: 3, 4 and 5 beds. The first extra bed is for the friend who went home after the side
    cave; the others wait for the tickets. Prices are in `game/content/base.json`. The buildings belong to the core, as they
    change more than one area.
  - **Part 2, built (0.3.9-alpha).** Tickets, rarities, traits, firing and the reel. Numbers in `game/content/tickets.json`
    and `game/content/workers.json`.
    - Tickets exist from the moment you have a Barracks. Levels from before that give none; bosses from before do.
    - Blocks and trees: one in about 4 hours of digging or chopping, by time and not by block, so a strong pickaxe doesn't
      find more. Workers who work while you are away: one in about 2 nights. A chest in a side cave 1 in 140, another side
      cave 1 in 280.
    - Traits only for Epic and Legendary: Sharp edge (the axe never gets blunt, and hits harder) and Gem finder. Only for
      Legendary: Born hero, a bit of all three normal traits.
    - You can only fire someone when all beds are taken and you have a ticket. The new Worker gets the same job.
    - **More exciting (0.3.10-alpha), his choices:** you tear the ticket yourself with a swipe; the reel ticks slower and
      higher and zooms in; a dark shape stands in a beam of light that climbs through the rarities and stops at the real
      one; the Worker lands big. Epic: slow motion and lightning. Legendary: black first, then gold everywhere. Own
      sounds, vibration, and "Open the next one" at the end.
    - Still fair: all cards on the reel have the same colour, and the beam never goes a step further than it should.
    - **Worker album**, in the Barracks and in the bag: every rarity and trait you ever had, 20 in all. A full row lets all
      Workers learn faster: 2, 3, 4, 5 and 6%.
    - The show zooms in as a whole, like a camera, so a Worker is bigger there than anywhere else.
  - **Part 3, built (0.3.11-alpha).** The chest of a boss: you tap it open, the reel stops at an extra prize, and that jumps
    out with everything that was always in it.
    - Chances: gold 40%, ore 28%, gems 17%, a Worker ticket 10%, a mountain of gold 5%. Amounts in
      `game/areas/mine/content.json`, for each boss its own. Without a Barracks, 5 gems take the place of the ticket.
    - The ticket for beating a boss again (1 in 10) is this one now. The first win still always gives one.
- **Boss:** the biggest oak wakes up. Roots come out of the ground and branches sweep; you walk around it and chop its
  roots.

**More to find** (step 6, Dennis' answers of 30 December 2026). Something every 2 or 3 minutes. It comes in three parts.

- **Part 1, built (0.3.12-alpha): day and night, plants, and the campfire.**
  - A full day takes 20 minutes, 13 of day and 7 of night, and one slowly turns into the other. It goes on while you are
    away. A small bar at the top left shows how far the day is.
  - At night your lantern shines, just like the fire, the houses and the Workers. Fireflies fly, and glowcaps open. The
    trees stay the same.
  - You tap a plant, walk there, bend down and pick it. By day and night: herbs and mushrooms. Only by day: berries. Only at
    night: glowcaps. Rare, about one in half an hour of picking: the goldleaf by day and the moonflower at night. They sparkle, also at
    the edge of the screen. A few plants always stand around, more when more clearings are open.
  - At the campfire on your camp you cook meals: harder chopping, more experience, more ore, faster crystals, all together
    for a goldleaf, or faster Workers for a moonflower. One meal at a time, for 10 or 15 minutes, only while you play. More
    of the same makes it last longer, up to 30 minutes. A bowl at the top left shows it. Plants can also be sold.
  - After a night each Worker in the Forest brings a common plant for every hour. The rest is only for you.
- **Part 2, built (0.3.13-alpha): animals, the golden deer, ruins and the shrine.**
  - Animals: walk when it eats, stand still when it looks up. Then it leaves a gift, such as a feather or an antler. Nobody
    gets hurt. One about every 5 minutes, and some only at night.
  - The golden deer, about once in a few days: it runs ahead and waits for you, and ends at something special such as a chest.
  - Ruins hide finds and old notes for your book. A shrine is broken: bring wood and stone once, and after that choose one
    blessing a day.
  - How it became: by day a rabbit, a pheasant or a deer comes, at night a hedgehog or a fox. An eye over it turns from
    white to red when you move while it looks. Near one you sneak: hold to walk, let go to stand still. Gifts: a clover,
    feathers, an antler, quills, or an amber from the fox. The gifts can be sold.
  - The golden deer first comes after 5 hours, then every 30 to 60, also counting the time you are away. Its chest has its
    own reel, and stays until you open it. Always in it: 500 gold, a goldleaf and a moonflower.
  - Three ruins, one in each clearing, full again after 20 minutes. The first time there is always a note.
  - One shrine, in the second clearing: 40 oak planks and 30 stone. Blessings until the next morning: chop 25% harder, 20%
    more ore, twice the animals and rare plants, or Workers 15% faster. They only help while you play.
  - Two new sets in the book, hidden until the first find: six Forest friends (50% more rare plants) and six Old notes that
    tell a story (chop 10% harder).
- **Part 3, built (0.3.14-alpha): the travelling merchant.** He comes to your camp with his cart every morning of the game, a bell rings, and he
  leaves when it gets dark. Three swaps, such as 40 oak logs for 3 amber, and one special thing for gold, such as a find you
  miss. Others each visit.
  - How it became: his cart rolls out of the wood to the left of the campfire, and the bell rings, softly when you are
    somewhere else. A game day has 13 minutes of light, so that is how long he stays. Each swap can be done three times a
    day, and at least one is something you have. There are 16 swaps; one of them needs Woodcutting 7.
  - Special: a find for your book (3000 gold, most often), a Worker ticket (6000), 15 dynamite or 5 goldleaves (1000).

**The Willow marsh** (step 7, Dennis' answers of 31 December 2026). It comes in three parts.

- **The way there:** a broken bridge over a stream, near the deep clearing. You bring planks and beams once and see it being
  built. It needs Woodcutting 10, the same as the gate at 250 m.
- **Three clearings:** a sunny meadow, a lake with islands, and a darker, misty end.
- **Water:** you wade slowly through shallow water, with splashes, and walk around deep water.
- **Willows bend:** the trunk swings back and forth after a hit. The flash comes faster and then slower, so you follow the
  rhythm of the tree.
- **The silver willow:** a second, tougher tree in the misty end. It is pale, shines a little at night and gives better wood.
- **Workers** can chop there the same way as in the Greenwood, also while you are away.
- **Willow wood is for** bendy things (baskets, so you pick more plants, and rope for later buildings), fishing rods (kept
  for the Fishing area), better handles (pickaxe and axe swing faster), and the next levels of the Storehouse and Barracks.
- **Plants and meals:** reed at the water, needed with willow for baskets and rope; the water lily, rare by day, for a strong
  meal; mint and cress, common, for two new meals such as one that makes you walk faster; the night bloom, rare at night,
  which shines blue over the water.
- **Animals:** a frog that hops from lily pad to lily pad when it is scared; a heron that stands still in the water and looks
  up often, the hardest one; an otter, only at night, that brings something shiny from the water.
- **Lights at night:** small floating lights in the dark. Follow the right one to a sunken treasure; the wrong one leads you
  in a circle.
- **Drawings:** Claude makes a placeholder willow with hanging branches first. Dennis can draw over it later.
- **Part 1, built (0.3.15-alpha): the place.** The bridge (40 oak planks and 8 oak beams, 8 seconds of building), the three
  clearings, wading, both willows with their rhythm, Workers there, and willow planks from the Sawmill (Crafting 6 and 9).
- **Part 2: willow things.** Baskets, rope, handles, plants, meals and the next building levels.
- **Part 3: life.** The frog, the heron, the otter and the lights at night.

### Fishing

The Workers’ boats are the point of this area, and your own fishing decides what they are allowed to catch.

1. You catch a new kind of fish yourself. It goes in your fishing log.
2. From then on, Workers can bring that kind home.
3. You catch the boss fish of a water. Workers can now fish there, and the next water opens for you. The lake is the exception: Workers fish there from the start.
4. A full page in the log gives a lasting bonus. Some fish unlock recipes and gear, and one opens a mine gate.

Walking, rowing, casting and the line tension fight return. Code from Knoflook Pond can be copied where it fits, which should save work on water, walking and casting.

### Workshop and Base

Stations arrive with the area that needs them, already with the fixes from the Workshop plan: repeats that wait, one way to start, and have/need numbers.

| Opens with | Station or building |
| --- | --- |
| Workers and Workshop | Furnace, Anvil |
| Forest | Sawmill, Crafting, the Base with Storehouse and Barracks |
| Fishing | Cooking, Aquarium |
| Farm | Herbalist, Canteen |
| Dungeon | Training hall |
| Raid | Stone keep |

**The Furnace and Anvil**, step 4 in Milestone 2, with Dennis' answers of 25 December 2026:

- **Opens:** from 45 m on, a side cave has an old forge. Take its anvil home, and the Workshop tab appears. When you skip
  the cave, another one comes in a later room.
- **The room:** a cave with the Furnace and the Anvil. You stand there yourself and hammer, while your digging goes on.
- **Furnace:** put in ore for up to 20 bars of one kind, and it burns by itself, also while you are away. You pay the ore
  at once, and can take out what is left.
- **Anvil:** one thing at a time. It takes 1.5 minutes for copper and 10 to 15 for bronze, and then lies there until you
  take it.
- **Never sold by accident:** bars are locked in your bag. You can unlock them and sell them for more than their ore.

| Bar | From | Time |
| --- | --- | --- |
| Copper | 2 copper ore, 1 coal | 20 seconds |
| Bronze | 2 copper ore, 1 tin ore, 2 coal | 40 seconds |

Tin ore lies deeper than 100 m. Each metal of your pickaxe has a highest sharpness, and the next metal lets you go on:

| Pickaxe | Made from | Damage | Sharpen up to |
| --- | --- | --- | --- |
| Your first one | | 1 time | 5 times |
| Copper | 8 copper bars | 1.5 times | 9 times |
| Bronze | 12 bronze bars, after copper | 2.25 times | 13 times |

The bronze gear, from 15 bronze and 10 copper bars, is for the gate at 250 m.

What you forge, with Dennis' answers of the same day. The Anvil has a tab for each kind (You, Workers, Mine, Gate), and
shows only the next metal of each piece. Upgrades are only a new metal: copper, bronze and iron. All numbers are
in `game/areas/workshop/content.json`.

| Thing | Copper | Bronze |
| --- | --- | --- |
| Your helmet | Stops the first hit in every boss fight | The first two hits |
| Your chestplate | 1 extra heart | 2 extra hearts |
| Pickaxe for one Worker | Hits 25% harder | 60% harder |
| Helmet for one Worker | 25% faster while you are away | 50% faster |

- **Worn:** you see the armour on yourself and on your Workers everywhere.
- **Giving:** on the page of a Worker. Moving a piece to somebody else is free.
- **Dynamite:** breaks the whole room at once, and you get all the ore. Costs a lot, and is used up.
- **Ore magnet:** for one room, every ore gives twice as much, and is used up. Late in a room it waits for the next one.
- **Bright lantern:** yours for good. Your light reaches further, and hidden ore near you glints.
- **Buttons:** dynamite and magnets each have a small button over the bag in the mine, once you have one.

### When an area is finished

An area is only done when every line is true. This list is what stops half-finished areas from coming back.

- [ ] A new player understands it without being told anything
- [ ] Workers have a job there, and time away counts
- [ ] You have something fun to do there yourself
- [ ] It gives something the mine needs
- [ ] It has its sounds, animations and a boss
- [ ] Its art is yours, or a placeholder you approved
- [ ] 60 fps on your phone, and its tests pass

## Look and screens

It should look like Knoflook Idle at first sight, only calmer. The rules are the ones you already set for the other games.

- **One pixel size:** large pixels, flat colours, outlines of exactly one pixel, no smoothing.
- **Depth and light:** the old drawings, with light on dug edges, flat shadows, and a light and a dark side on trees. The mine is dark, with rings of warm light around the Workers that flicker like a calm flame. Chosen on 23 December 2026 from five examples.
- **The mine is flat 2D.** The forest, lake, Farm and Dungeon are small 3D worlds with flat sprites in them.
- **Workers keep their pixel size** in 3D views, whatever the distance.
- **Your sprites first:** they are copied from the current game. Anything missing gets a placeholder.

The screen is upright and works with one thumb:

| Part of the screen | What is there |
| --- | --- |
| Top | Gold, depth, and a small icon for the next gate |
| Middle | The mine or the area you are in, as large as possible |
| Bottom | Five tabs at most: Mine, Workers, Workshop, Surface, More |

Chosen on 23 December 2026: tabs are a picture with a word, areas are cards in a list on the Surface, and something new gets one red dot and a short note at the top.

Four rules against clutter:

1. A tab, button or number stays hidden until you can use it. A new game starts with only the mine.
2. One window at a time, never a window on a window.
3. At most one red dot per tab, and only when there is something to do.
4. Every window answers one question. If it needs two, it becomes two windows or loses one.

## How it is built

You guessed the old code is messy because of how it grew. This time the foundation comes first, and every area is a separate block on top of it.

- **Screens** (top): tabs, windows, buttons and lists, made once and used by every area.
- **Areas** (middle): Mine, Forest, Fishing, Farm, Dungeon, Raid, and any next idea.
- **Core** (below): items and gold, skills, Workers and crews, gates and unlocks, one clock for playing and time away, one save file.
- **Content files** (bottom): ores, recipes, fish, crops, bosses, gates and all numbers.

Areas never talk to each other, only to the core. So a bug in the Farm can’t break the Dungeon, and an area can be added or taken out whole.

### The rules that keep it clean

| Rule | Why |
| --- | --- |
| Every area has the same five parts: content, rules, view, window, tests | You always know where something is, and so does Claude |
| Rules run without a screen | The same code plays live, catches up time away and runs the tests |
| Time away is replayed in time order for all areas together | Planks sawn in hour one can become swords in hour two |
| All numbers live in content files | Balance changes need no code |
| Areas are listed in one place | Adding one is a new folder plus one line |
| Saves have a version number, a backup and a part per area | Updates keep progress, and an unknown part is kept, not deleted |
| A file over 400 lines gets split | The old Forest had about 1,800 lines in two files |
| New idea halfway? It goes to Later ideas | The current milestone gets finished |

### How the core works for the player

Chosen on 23 December 2026. The numbers are in `game/content/`.

- **Time away** counts for 8 hours at most, which can grow later, and Workers work at half speed.
- **Coming back** shows one window: how long you were away, and what came in for each area.
- **Items and gold** have no limit.
- **Large numbers** are short: 12.3K, 4.56M. They are always rounded down.
- **Skills** go up to level 99. The first levels take a minute or so, level 30 a few days, and 99 months.

### Adding something later

This is the test of the foundation, and it is tried in Milestone 0 with a fake area.

1. Copy the empty example area and give it a name.
2. Fill in its content: what it makes, what unlocks it.
3. Write its rules and its view.
4. Add its line to the list. The tab, Workers, saving and time away then work by themselves.

### Targets on your phone

These are goals to measure, not results.

| What | Target |
| --- | --- |
| Frame rate | 60 fps in the mine and in every 3D area |
| Starting the game | Under 5 seconds to digging |
| Catching up 8 hours away | Under 2 seconds |
| Battery | No heat after 20 minutes in the mine; the game draws less when nothing moves |

## Testing on the go

This works the same as in the Knoflook Nights plan, so your PC can stay off. You ask for a change from your phone, Claude pushes it to GitHub, GitHub builds it, and you open the new version.

|  | Test link | Test app |
| --- | --- | --- |
| What it is | A web page with the newest version | An Android app (APK) from the same build |
| Good for | Quick checks of every change | Speed, heat, sound, saves and time away |
| Watch out | Slower than the app, so never judge speed here | Your phone asks once to allow the install |

The finished game is the app; the web page is only a testing tool.

- **Test menu:** jump to a depth, give items, level a Worker, start a boss, or skip 8 hours to test time away.
- **Report button:** copies the version, your progress and the fps. Paste it in the chat and Claude can load the same situation.
- **Robot player:** plays the rules for weeks of game time without pictures. It finds dead ends and boring stretches before you do.
- **Own repository:** the new game gets its own, so the old one keeps working.

Versions follow the milestones: 0.4.2-alpha is the second fix in Milestone 4. The test link, test app and automatic tests already work in Knoflook Nights, so they are copied from there.

## Milestones

Ten parts, each ending in a game you can play. From Milestone 2 on, each one adds an area or system and opens the next layer of the mine. The next part starts only when the gate is met. No dates are set; the pace is yours.

| Milestone | What it delivers | Mine opens to | Gate |
| --- | --- | --- | --- |
| 0. Foundation and look | The core, saving, the pixel screen, testing on the go, a fake area | A test wall | The fake area is added without changing another file, at 60 fps on your phone |
| 1. The mine | Digging, ores, tool builds, discoveries, the first boss, the first idle digging | 100 m | You play 15 minutes with only the mine and want to go on |
| 2. Workers and Workshop | Workers with their own levels, time away, Furnace, Anvil, the first Drill and its upgrades | The Caverns, 250 m | After a night away you understand at once what happened |
| 3. Forest | 2 regions, Sawmill, Crafting, the Base | Crystal Caves, 450 m | The Forest passes the finished list |
| 4. Fishing | 3 waters, walking and rowing, the log, boats, Cooking, Aquarium | The Deep Dark, 700 m | You choose to fish yourself while Workers already do |
| 5. Farm and pens | 3 fields, 2 animals, Herbalist, Canteen, plus one new water and region | Magma Depths, 1,000 m | The Farm passes the finished list |
| 6. Dungeon | 3 floor themes, party, loadouts, Training hall, plus one new water and region | The Abyss, 1,400 m | From opening the game to fighting in 2 taps |
| 7. Raid | 2 raid bosses, Stone keep, plus the last region and 2 waters | The Core | All five areas matter in one raid |
| 8. The long game | Ascension with perks, collection book, orders, Worker bonds, the remaining content | Deeper after each restart | A second run plays differently from the first |
| 9. Online and alpha for others | Google sign-in, online saves, leaderboards, friends, dig race, the thank-you code |  | A friend plays for a week without help from you |

Each area milestone goes through the same four stages:

1. **Questions.** Claude asks you what the area must feel like, and the step list is written from your answers.
2. **Rough version.** Playable with placeholders, so you can judge the fun early.
3. **Your verdict.** Keep, change or drop, before any polish is made.
4. **Finish.** Art, sound, balance and tests, until the finished list is complete.

## Milestones 0 and 1 in steps

Later milestones get their own step list when they start, from your answers at that moment.

### Milestone 0: foundation and look

| Step | What it delivers | How we test it |
| --- | --- | --- |
| 1. Project | Godot project, folders, GitHub repository, version 0.0.1-alpha | It opens and runs |
| 2. Testing on the go | The test link and test app, copied from Knoflook Nights and built by GitHub at every change | With your PC off, a colour change reaches your phone in both |
| 3. Your sprites | Everything you drew, copied from the current game into sorted sheets, with a list of what is missing | You recognise all your art in one overview |
| 4. Pixel screen | Upright screen, one pixel size, a wall of dirt and a small 3D test scene | Side by side, it is still Knoflook Idle, with the new depth and light |
| 5. Core | Items, gold, skills, unlocks, the clock and saving | Close the app halfway, and everything is still there |
| 6. Fake area | A test area where a counter goes up, also while you are away | Added with one folder and one line |

### Milestone 1: the mine

| Step | What it delivers | How we test it |
| --- | --- | --- |
| 1. Digging | Tap or hold, blocks crack and burst, the view follows you down | Digging feels good with only dirt |
| 2. Ores and gold | Copper, coal, stone and the first gems; selling | A new player knows what to do without text |
| 3. Tool builds | The pickaxe with three parts, 2 heads, 2 handles and 2 gems | Two builds make you dig differently |
| 4. Discoveries | Side caves, one mystery door, four events, the first secrets | Something unexpected about every 2 minutes |
| 5. First boss | Attacks with warnings, block and parry, two phases | You lose once, know why, and win later |
| 6. First idle digging | The Steady arm, and events that wait for you | You put the phone down for a minute, and are glad when you look again |
| 7. First gate | The gate icon, its requirements and the opening show | You always know what to do next |

The first gate only asks for the handle and Mining 10. Dennis chose on 25 December 2026 to leave it like that; from the second gate on, each one needs a part you forge.

### Milestone 2: Workers and Workshop

| Step | What it delivers | How we test it |
| --- | --- | --- |
| 1. First Worker | Three trapped Workers, you choose one, who digs beside you; the Workers tab | You like who you chose, and digging together feels better than alone |
| 2. Levels and talents | Workers get faster with their level; one of two talents at level 10, 20, 30 and 40 | You are proud of a Worker you raised |
| 3. Time away | The crew digs on while the game is closed; the screen when you come back | After a night away you understand at once what happened |
| 4. Furnace and Anvil | Part 1: the Workshop, copper and bronze bars, pickaxes of metal and the bronze gear. Part 2: armour for you, gear for Workers and things for the mine | You know why you want each ore |
| 5. First Drill | A Drill with a rider, its coal and its upgrades | A Drill feels like a machine, not like a second Worker |
| 6. The Caverns | Its own ores and looks, down to 250 m | You want to see what is deeper |
| 7. Its gate and boss | The second gate, with what it needs | You always know what to do next |

All seven steps are built. Dennis said on 27 December 2026 that the gate is met.

### Milestone 3: the Forest

Dennis' answers of 27 December 2026 are under The areas, Forest. Each step starts with its own questions.

| Step | What it delivers | How we test it |
| --- | --- | --- |
| 1. The look | Three looks for a clearing, with his trees and grass, and the one he chooses in the game | It looks like Knoflook Idle at first sight |
| 2. Walk and chop | One clearing: tap where to go, swing on the beat, logs, Woodcutting, the Surface tab after the Golem. Then paths, three clearings and the blue oak | Chopping feels good without any reward; 60 fps on his phone |
| 3. Workers in the Forest | The job Forest, which trees and how many logs, time away | After a night away the logs are there |
| 4. Sawmill and Crafting | Planks and beams by itself, axes, and what wood is for | You know why you want each kind of wood |
| 5. The Base | The first clearing as your own place, with the Storehouse and Barracks; Worker tickets and the reel for tickets and big chests | You are proud of your clearing, and opening a ticket or a chest is exciting |
| 6. More to find | In three parts: day and night with plants and a campfire; animals, ruins and shrines; the merchant | You find something every few minutes |
| 7. Willow marsh | The second region, with its own trees, in three parts: the place; willow things; life | It feels like another place |
| 8. The old tree | The boss of the Forest | You lose once, know why, and win later |
| 9. The gate opens (until then it says that the way down is not ready, 0.3.7) | The beams and Woodcutting 10 open the gate at 250 m, and the Crystal Caves start | You always know what to do next |

The rail line, a second Drill and Follow me in the mine also belong to this milestone; they come after step 9.

## Risks

| Risk | What goes wrong | What we do |
| --- | --- | --- |
| It is a very big game | The rebuild takes so long that it never feels finished | Every milestone is a complete small game; you can stop after any of them |
| Three games at once | Nights, Pond and Idle slow each other down | This rebuild goes first; Nights pauses at a finished step, in Milestone 1 |
| The mine becomes too idle | You only watch, and your pickaxe no longer matters | New layers set the crew back, discoveries wait for you, and the robot players measure it |
| Locked gates feel like a wall | Players stop at a requirement | Always show progress and the way there; the robot player measures the waiting time |
| Full fishing is almost a game of its own | Milestone 4 grows and grows | Three waters first; copy from Knoflook Pond where it fits |
| The old game feels richer for a long time | You miss things and add them too early | The old game stays online; missed things go to Later ideas |
| Levels per Worker get complicated | You spend your time managing instead of playing | One level per Worker, one tab, and a button that picks the best one |
| 3D areas are slow on a phone | Stutter in the forest or on the lake | Measure in the app from the rough version on, not at the end |

## Your choices

Decided on 23 December 2026: this rebuild goes before Knoflook Nights and is built in Claude Code, Workers have one level each, every gate has one big boss, and Drills return with more upgrades. Nothing below blocks Milestone 0; the plan assumes the first answer to each.

- [ ] Money: only gold, or keep fish tickets for the fishing shop?
- [ ] Name: keep Knoflook Idle, or give the new game its own name?
- [ ] Which missing sprites do you want to draw first? The list comes out of Milestone 0, step 3.

## Later ideas

A parking spot. Nothing here is in a milestone, so add freely.

- **Levels button** (0.3.8, Dennis, 30 December 2026): a small star at the top left, on every screen. Its window shows your
  Mining, Woodcutting and Crafting with a bar and what the next level opens, and below them each Worker with their level.
  A skill you can't do yet is dark, "???", with a hint. What a level opens comes from the areas (`level_goals`).
- Hunting or the Quarry back as a new area
- Seasonal events across all areas, such as a harvest festival
- A museum where visitors pay to see your fossils and trophies
- Characters from Knoflook Nights and Knoflook Pond as rare Workers
- Forest jobs per season: maple syrup, beehives, log sleds
- A setting to turn the flicker of the lanterns off, once there is a settings window
- An eighth layer below The Core
