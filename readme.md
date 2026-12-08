# ParkBench TD

A VR tower defense game played from a park bench. Built with Godot 4.x and OpenXR.

## Concept

You sit at a park bench with a tabletop battlefield in front of you. Reach over to the shop on the bench, grab towers, and place them to defend against waves of enemies marching across the map.

## Gameplay

- **Setting**: Seated at a park bench, looking down at a table with the TD map
- **Core loop**: Enemies spawn → place towers from shop → towers auto-attack → earn currency → buy more towers → survive all waves
- **Win condition**: Survive all enemy waves
- **Lose condition**: Enemies reach the end of the path too many times (lives depleted)

## Scope (v1)

- One map, one enemy path
- 2-3 tower types
- One enemy type (more if time allows)
- Single currency system
- Simple lives/health counter
- Basic win/lose states

## Tech Stack

- **Engine**: Godot 4.x
- **VR**: Godot XR Tools addon (OpenXR) for grabbing, placing, locomotion
- **Version Control**: Git
- **Assets**: [Kenney](https://kenney.nl) CC0 model packs (`assets/kenney/`) and game-icons.net icons; see [CREDITS.md](CREDITS.md)

## Requirements

- VR headset with OpenXR support
- Tracked controllers (for grabbing/placing towers)

## Project layout

- `gameplay/` – the park scene (startup scene): picnic table, board (`board.gd`), shop, towers, enemies, waves, cards and the vending machine
- `player/` – shared player rig: VR headset + hands, or a desktop camera when no headset is running
- `interactables/` – push button, pull lever, and the ray used to aim at them

In VR, press a button by poking it with your hand or by pointing the laser at it
and pulling the trigger.

The board builds its tiles (Kenney path pieces, turned to follow the path),
enemy path, spawn portal and castle from the values in
the inspector (grid size, tile size, path corners), and rebuilds live in the
editor. Each playthrough randomizes the board path (`randomize_path` on `Board`)
and starting time of day (`randomize_start_time` on `DayNightCycle`).

## How a game plays (current build)

- 20 scripted waves come down the path (the status sign shows each wave's
  name). Enemies also get 10% more health every wave (28% from wave 6).
  - **Orc**: the basic enemy.
  - **Zombie** (tank): slow, lots of HP, more gold.
  - **Ghost**: fast and fragile.
  - **Skeleton**: armoured, takes half damage from arrows.
  - **Vampire** (boss, waves 10 and 20): huge HP, heals over time, and costs
    3 lives if it reaches the castle. Boss waves come with a big escort and
    are the hardest wave so far.
- Waves are a table at the top of `gameplay/wave_spawner.gd`: each wave is a
  name and groups like `["ghost", 8, 0.5]` (8 ghosts, 0.5 s apart).
- Each enemy that reaches the castle costs a life. At 0 lives it's game over;
  clearing all 20 waves wins. Press the green START button on the table to
  begin waves, and use RESTART on the table to reset at any time.
- Killing enemies earns a little gold, but most of it comes from clearing a
  wave (40 + 8 per wave), so shopping happens between waves.
  Gold buys towers from the shop tray (hover one to see its stats):
  Archer (60, fast single shots), Cannon (100, slow splash), Mage (150, long
  range, 1.5x damage vs zombies and vampires) and Catapult (200, longest
  range, slow, boulders with the same splash as the cannon, 1.5x damage
  vs skeletons).
- Every tower of a kind you already have, and every upgrade level on one,
  makes the next one (or the next upgrade) of that kind cost 35% more (the
  price tag shows the current price), so mixing tower types is cheaper. Selling one with the hammer brings the price back down.
- Towers can be built on free grass tiles, or stacked on top of an existing tower of the same type to upgrade it (up to Level 3). Each upgrade increases damage (+75%), fire rate (+20%), and range (+15%), physically adds an extra floor/tier to the tower model, and raises its turret. When sold, the hammer refunds 70% of the total gold invested across all upgrades.
- Each shop tower has a price tag in front of it (red when you can't afford
  it). The board behind the tray shows the stats of the tower you're
  hovering: damage, attacks per second, range in tiles, and extras like
  splash, burn, slow or bonus damage against tanks. The bottom-right number
  is its damage per second against a single enemy.

**Selling towers (the hammer)**
- The hammer lies on the table between the board and the shop. Smash a tower
  with it to sell it for 70% of what you paid; it breaks apart and the gold
  pops out.
- **VR:** grab it, swing it down onto a tower. Let go and it goes back to
  its spot.
- **Desktop:** click it, then click a tower. Right click puts it back.

**Cards (upgrades)**
- The CARD-O-MATIC vending machine behind the bench opens at wave 2. Pull its
  lever (grab and pull down in VR, click on desktop) to buy a random card you
  don't own yet: 100 gold, +100 for each card after that.
- 26 cards: 9 common, 13 rare, 4 epic. Besides plain stat boosts, some
  change what a tower does: fire or frost shots, armour-piercing arrows,
  boulders that knock enemies back, Shatter (slowed enemies take +50%), and
  the epics Chain Lightning, Multishot, Cluster Bombs and Weakened Horde.
- Cards are common (cream frame), rare (silver-blue) or epic (gold, glows).
  The machine first rolls the rarity (common 6 : rare 3 : epic 1), then a
  card of that rarity. Every common in a row makes the next common less
  likely (5:3:1, 4:3:1, ... down to 1:3:1) until a rare or epic comes out.
- Bought cards pop out of the machine onto the ground. Pick them up and put
  them in one of the 3 gold slots on the card station (left of the table) to
  activate them, in its storage mat, or down anywhere (they're physical).
  - **VR:** squeeze the grip on a card (touch or laser), let go over a slot,
    the storage mat, or anywhere else to drop it.
  - **Desktop:** click a card to pick it up (shown bottom right), then click a
    slot, the storage mat, another card (swaps), or anywhere to drop it.
    Right click drops it in front of you.
- A card's front shows what it does as icons: who it affects (e.g. archer),
  the stat in a badge (e.g. fire), and the amount. The back has the full
  description; turn the card over in your hand to read it.
- To add a card, drop a new `.tres` (script `gameplay/cards/card.gd`) into
  `gameplay/cards/pool/`. Effects are stat keys like `mage.fire_rate` or
  `enemy.health`; `card.gd` lists them all. The front is drawn from those
  keys using the icons in `gameplay/icons/` (named after the targets and
  stats), so a new card only needs an icon if it uses a new target or stat.

**Scrapping cards (the Recycler)**
- Standing right next to the vending machine is the card Recycler. If you pull a card you don't need or want your money back to re-roll, feed it into the recycler to shred it and get your gold back.
- **Refund & Price Stepping:** Pays out 60% of the gold you spent on that card (so re-rolling isn't free), returns the card back into the vending machine's unowned card pool (updating its display), and steps the vending machine's price back down by 100 gold so your next pull doesn't suffer an inflation penalty.
- **Visuals:** The twin shredder drums accelerate from idle into high gear, chewing the card down into the chute with grinding sparks and paper scraps matching the card's color, finishing with a golden payout burst and a floating refund indicator (`+XXX GOLD`).
- **VR:** Grab any card and drop or toss it directly into the top hopper chute.
- **Desktop:** Click a card to pick it up, then click the Recycler machine to feed it in.

**Building a tower**
- **VR:** whatever the grip would grab lights up first (a shop tower lifts
  and gets a ring under it, a card glows). While your hand is touching
  something the laser switches off, so you can't grab something behind it
  by accident.
- **VR:** squeeze the grip on a shop tower (touch it, or point the laser at it),
  carry it over the board and let go. The tile under it lights up green (build new),
  gold (upgrade existing tower), or red (blocked/too expensive). Dropping a matching tower
  on top of an existing one stacks and upgrades it with a haptic pulse, golden burst, and level popup.
  Let go anywhere else to put it back. You can also point and pull the trigger, like on desktop.
- **Desktop:** click a shop tower, then click a tile (or an existing tower of the same kind to upgrade it).
  Right click (or clicking the same shop tower again) cancels.

Tower stats live on the tower scenes in `gameplay/towers/`, enemy stats on
`gameplay/enemies/blob.tscn` / `tank.tscn`, wave sizes and scaling in
`gameplay/wave_spawner.gd`, starting lives/gold on the `Game` node, and card
prices on the `VendingMachine` node.

## Desktop testing

Run the project without an initialized VR headset to use the desktop test camera.
To force desktop mode even with VR connected, add `--desktop` to Godot's
**Project > Project Settings > Editor > Run > Main Run Args** (enable Advanced
Settings if needed), or launch from the command line with
`godot --path . -- --desktop`.

- **WASD**: move horizontally
- **Q / E**: move down / up
- **Shift**: move faster
- **Mouse**: look around
- **Left click**: press the button / shop tower / tile under the crosshair
- **Right click**: cancel tower selection
- **F1**: show / hide the controls help
- **Escape**: release the cursor and pause movement
- **Left click**: capture the cursor again

This is a free-moving camera for development; it can pass through objects.

Icon credits are in [CREDITS.md](CREDITS.md).

## Further details

Found here: [idea.md](idea.md)
