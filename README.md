# Iron Vector

**An open-source real-time strategy framework for Arma 2: Operation Arrowhead. Command the army from above, press `V` to take the gunner seat yourself, then fork it and build your own RTS.**

![Twelve units selected on Drydock Channel](docs/images/gameplay_drydock_command.png)

Iron Vector started as an experiment: how much of a classic RTS can you build on the engine of a 2009 military simulator, in plain SQF? The answer is a playable game with base building, an economy, three factions, eight maps, a campaign and a wave siege. It is shared here so that you can play it, learn from it, extend it or turn it into something of your own.

- **RTS camera and direct control in one.** Every hull and rifleman is a simulated object in the engine. Climb into any of your vehicles, drive it with WASD, fire its gun and step out again while the battle goes on.
- **No third-party addons.** The two Steam games and this folder are enough.
- **Made to be forked.** 30 SQF scripts, data tables for units, powers and waves, and Python tools that rebuild and check the whole game. All of it is under the [MIT license](LICENSE).

**[Play it](#quickstart)** · **[Build your own RTS](#build-your-own-rts-on-this-framework)** · **[Architecture](docs/ARCHITECTURE.md)** · **[Controls](docs/CONTROLS.md)** · **[Roster](docs/ROSTER.md)** · **[Contributing](CONTRIBUTING.md)**

## Quickstart

1. Install **Arma 2** and **Arma 2: Operation Arrowhead** from Steam. Start each game once.
2. Download this repository and keep the `release` folder together.
3. Run `release/IronVector.cmd`.
4. In the game, choose **Single Player > Scenarios** and pick a mission that starts with *Iron Vector*.

The launcher finds your Steam folder in the registry, copies the nineteen missions to the `Missions` folder of the game and starts Operation Arrowhead with `@IronVector`. The three sieges also go to `MPMissions`. Older Iron Vector missions move to `Missions\_IronVector_Backup`. Nothing is deleted.

If your games are in another Steam library, set the two folders first and start the launcher from the same command prompt:

```bat
set "IV_A2=<library>\steamapps\common\Arma 2"
set "IV_OA=<library>\steamapps\common\Arma 2 Operation Arrowhead"
release\IronVector.cmd
```

## Build your own RTS on this framework

You need Python 3.11 or newer and the two games. From the root of your fork:

```text
python -B scripts/build_missions.py
build\IronVector.cmd
```

The first command puts `src/sqf` into all nineteen missions and writes a playable copy to `build`. The second one starts it. Edit a script, run both again and your change is in the game.

### What is where

| Folder | Contents |
|---|---|
| `src/sqf` | The game: `init.sqf` and 29 modules with one subject each |
| `src/audio_m11`, `src/audio_m13`, `src/audio_m14` | The cutscene, promotion and siege sounds with their ledgers |
| `src/portraits` | The ledger of portraits, emblems and menu pictures, with the origin of each |
| `src/launcher` | The Windows launcher |
| `scripts` | Build and verification tools |
| `docs` | [Architecture](docs/ARCHITECTURE.md), [controls](docs/CONTROLS.md), [roster](docs/ROSTER.md) |
| `release` | The playable game: 14 addons, 19 missions, launcher and [manifest](release/MOD_MANIFEST.json) |

### What to change

Most of the game design is in tables at the top of a script. You can reshape the game a long way before you touch any logic.

| You want | Edit | Look for |
|---|---|---|
| Other units, prices, weapons or armor | `fc_roster_g2.sqf` | `FC_Catalog`, one row per unit |
| Other factions | `fc_roster_g2.sqf`, `fc_setup_g2.sqf` | `FC_Tags`, `FC_BaseTypes`, `FC_Gunners`, `FC_Paints` and the names in `FC_SetupLabels` |
| Other support powers and doctrines | `fc_callin_g2.sqf` | `FC_SupportNames`, `FC_Prices`, `FC_Delays`, `FC_DocNames` |
| Other promotion powers | `fc_promo_g2.sqf` | `FC_RankAt`, `FC_PowerNames`, `FC_PowerCost`, `FC_PowerWait`, `FC_StrikeRows` |
| Other siege waves | `fc_siege_g2.sqf` | `FC_SiegeTable`, one row per wave |
| Another enemy commander | `fc_ai_g2.sqf` | `FC_Budgets`: squads, light vehicles, armor and construction for each personality |
| Another campaign | `fc_campaign_g2.sqf`, `fc_ledger_g2.sqf` | `FC_Tasks`, `FC_Names` |
| Another camera or look | `fc_world_g2.sqf`, `fc_input_g2.sqf` | `FC_OpenWorld`, `FC_Pan`, `FC_Wheel` |
| Other paint, icons or panels | An unpacked mission | The `.paa` pictures and `description.ext` |
| Another map | An unpacked mission and a map addon | The map table, such as `map07.sqf`, and the `8WVR` terrain |

To work on one mission, with its map table, dialogs and pictures:

```text
python -B scripts/build_missions.py --unpack RelayMesa_Skirmish
python -B scripts/build_missions.py --pack build/missions/<folder>
```

The map addons, sounds and textures come ready-made in `release`, and `scripts/pbo.py` opens every archive. The tools that generated them are not part of this repository. [Contributing](CONTRIBUTING.md) goes step by step through new units, maps, chapters, powers and waves, and lists the SQF traps of Operation Arrowhead 1.64.

### Check your work

```text
python -B scripts/verify_release.py
```

This checks every hash in the manifest, rebuilds all nineteen missions from `src/sqf` in memory and compares them byte for byte with `release`. It also checks sounds, pictures, launcher, links and file hygiene. With `pip install -r requirements.txt` it decodes every sound as well. After a script change, `build_missions.py --release` updates the missions and the manifest. The manifest holds the version and the hash of every file, and the game prints the hash of its own build to the log.

The license is MIT: use it, change it, rename it and publish it, also commercially. Keep the license text with your copy.

## What you get

| Mode | What it is | Players |
|---|---|---|
| **Skirmish** | Eight maps against an enemy commander who builds, raids and uses his own powers | 1 |
| **Campaign: *Salt to Crown*** | Eight chapters with 16:9 cutscenes. Crews, ranks and unlocks carry over | 1 |
| **Hold the Basin** | A siege of ten fixed waves on three of the maps, with bronze, silver and gold medals | 1 or 2 |

- **Full RTS command.** Drag-select, double-click by type, control groups, columns, flank orders and a clickable minimap.
- **Direct control.** `V` swaps you with the gunner of the selected vehicle and back.
- **Three factions, 24 units, six doctrines.** Every faction has its own roster, paint and support powers.
- **Commander promotions.** Merit from the battle gives three ranks, and each rank unlocks a power that only your faction has. Nine powers in all.
- **Every strike can be answered.** Smoke and a siren come first. Drive out, block the line of sight, or shoot a guided round out of the sky.
- **Eight custom maps** on original terrain, each with crossings to breach or demolish. Pathfinding reroutes at once.
- **Officers who talk to you.** A radio box shows who speaks, with a portrait, a name and the words.
- **An enemy with a plan.** It builds, saves, raids and pulls units back to defend its base. Three personalities, three difficulty levels.
- **Scripted cutscenes in the engine.** The camera flies over the real map with your own hulls in the shot.
- **45 original sounds,** all synthesized for this project.

| Officers on the radio | The setup screen |
|---|---|
| ![Col. Vance calls Sabot Overdrive with the updated armor paint and hollow rings](docs/images/gameplay_officer_warning.png) | ![Setup screen with both commanders and the map](docs/images/menu_command_setup.png) |
| Col. Vance activates Sabot Overdrive — cobalt tactical paint, hollow reticle rings and cross-lit shadows keep every hull clear | Pick the map, both factions, the difficulty and the enemy's tactics |

| | |
|---|---|
| ![Fight over sector B on Foundry Basin](docs/images/gameplay_foundry_skirmish.png) | ![Assault on sector C at Manifest Quay](docs/images/gameplay_quay_assault.png) |
| Foundry Basin: a tank closes in on sector B next to the mill | Manifest Quay: Salt Reef armor pushes along the water |
| ![Two shells of a Precision Strike land between Bastion hulls](docs/images/gameplay_precision_strike.png) | ![Sixteen shells fall in a line behind the Vanguard hulls](docs/images/gameplay_siege_corridor.png) |
| Precision Strike: two shells land, the Flak Track shot down the third | Hold the Basin: the artillery corridor of wave 5, with the hulls that left in time |

![The south span on Relay Mesa goes down](docs/images/gameplay_mesa_bridge_cut.png)

*Relay Mesa: `L` drops the south span and the way from B to C more than doubles.*

### Cutscenes, live in the engine

| Chapter 5: Switchyard Breach | Chapter 8: Crown Finale |
|---|---|
| ![Opening shot over the chained switchgate on Rail Yard](docs/images/ch05_cutscene_open.png) | ![Opening shot over the moat, the gate and the citadel on Crown Basin](docs/images/ch08_crown_open.png) |
| The opening flies over the chained north switchgate | The opening shows the moat, the gate and the citadel |
| ![Smoke over the switchgate after the breach](docs/images/ch05_cutscene_breach.png) | ![Smoke over the enemy base after the command post falls](docs/images/ch08_crown_finale.png) |
| The gate is open and the smoke still hangs over it | The enemy command post is down |

The game pictures were captured in Arma 2: Operation Arrowhead 1.64 during development.

## Top-down visibility and performance

Arma 2 was built for a soldier's eyes at 1.7 m. An RTS needs small vehicles to read clearly from above, and it needs frame time left over for the battle. The framework handles both in a few places that you can tune.

**Readability**

| Technique | What it does | Where |
|---|---|---|
| Angled telephoto camera | Opens 96 m above the ground, zooms from 45 to 260 m and looks down at 50 to 57 degrees. It gets steeper as you zoom out. A tight field of view of 0.68 brings turrets and hull sides closer | `FC_Pan`, `FC_Wheel` |
| Low cross light | The sun stands at ten to five on a clear June afternoon, so every hull and wall throws a shadow to the side. A light color correction lifts the contrast | `FC_OpenWorld` |
| Faction paint and rings | Each faction has its own tactical paint. Rings on the ground tell your vehicles, the enemy's and your selection apart, with a health bar below | `FC_Paints`, `FC_HudUnits`, `FC_HudFrame` |

**Frame time**

| Technique | What it does | Where |
|---|---|---|
| `setTerrainGrid 12.5` | Draws a coarser ground mesh, with fewer triangles | `FC_OpenWorld` |
| `setViewDistance 750` | About the diagonal of the battlefield. Nothing is drawn for a horizon that the command camera never shows | `FC_OpenWorld` |
| `enableEnvironment false` | Switches off the ambient life of the engine | `FC_OpenWorld` |
| Cached interface commits | A control is committed only when it has moved, and marker colors and textures are set only when they change. The panel refreshes five times a second, spread over four frames, and takes turns with the marks in the field | `FC_Place`, `FC_HudStep` |
| Bounded particles | At most 36 drops in each 0.45 seconds for muzzles, impacts and smoke together. The last ten are kept for your own gun while you sit in the gunner seat | `FC_Puff`, `FC_FeelTick` |
| Background pathfinding | Common goals read a route tree that was computed in advance. Other goals queue for an A* search, one search per frame at most | `FC_FindPath`, `FC_PlanTick` |

The game writes its path search times to the log every 30 seconds, on the lines that start with `IV_FC|PATH`. [Architecture](docs/ARCHITECTURE.md#rendering-and-frame-budget) explains the frame in detail.

**Measured on a mid-range desktop (Ryzen 5 5600X, RX 6600 XT, 1920x1080, stock Operation Arrowhead 1.64, 60 FPS cap):**

| Scenario | Build | p5 FPS | Combat p5 FPS | Combat min FPS | Overall min FPS | Path p95 (ms) |
|---|---|---:|---:|---:|---:|---:|
| Hold the Basin, Foundry Basin (wave 5 corridor) | Before | 58.61 | 56.94 | 50.96 | 38.19 | 2.00 |
| Hold the Basin, Foundry Basin (wave 5 corridor) | After | 59.26 | 59.26 | 47.06 | 38.37 | 3.00 |
| Hold the Basin, Foundry Basin (repeat, brief spike) | After | 46.11 | 56.94 | 45.45 | 10.34 | 3.00 |
| Crown Basin skirmish (moat, bridges, active AI) | Before | 59.70 | 59.70 | 58.39 | 38.19 | 3.00 |
| Crown Basin skirmish (moat, bridges, active AI) | After | 59.70 | 59.70 | 56.14 | 38.65 | 2.01 |

The first Hold the Basin run improved combat p5 from `56.94` to `59.26` FPS; the repeat stayed at `56.94` in combat with a single transient frame spike outside combat. Crown Basin stayed locked at `59.70` FPS with `terrainGrid 12.5` keeping the moat walls and bridges intact (`0` wet vehicles, `0` stalls) while cutting p95 path latency from `3.00` to `2.01` ms.

## Maps

Every map is a 1024 x 1024 m world with a 640 x 400 m battlefield, two bases and three sectors.

| # | Map | Objects | Height in play | What makes it different |
|---|---|---:|---|---|
| 1 | **Foundry Basin** | 346 | 5 to 26 m | Two blast-gate barricades. Breach one and the way from B to a terrace drops from about 310-330 m to 150 m |
| 2 | **Twin Wells** | 237 | 4 to 18 m | Pumps at A and C pay double, B drains double victory points. Two pipeline barriers |
| 3 | **Manifest Quay** | 514 | -2.5 to 15 m | Freight stacks on a harbour. Two plugs close the short ways north and south |
| 4 | **Wash Road** | 286 | -3 to 18 m | Three causeways over a river bed. Two of them can be blown up |
| 5 | **Rail Yard** | 445 | 3 to 19 m | Two chained switchgates between the freight lines |
| 6 | **Drydock Channel** | 329 | -3 to 17 m | A canal with three lockgates. Cutting the center one sends traffic round by the sides |
| 7 | **Relay Mesa** | 409 | 6 to 19 m | B stands on a plateau 12 m above the outer lanes. Six causeways lead down |
| 8 | **Crown Basin** | 329 | -3 to 17 m | A walled citadel on an island. Ten causeways cross the moat |

| Relay Mesa | Crown Basin |
|---|---|
| ![Plan of Relay Mesa](docs/images/map07_relay_mesa.png) | ![Plan of Crown Basin](docs/images/map08_crown_basin.png) |

## Factions and powers

| Faction | Style | Doctrines | Promotion powers, rank 1 to 3 |
|---|---|---|---|
| **VNG**, Vanguard | Modern western armor and the strongest single hull | **Spearpoint**: your own gun reloads 15% faster. **Liftline**: reserve squads twice as often | Sabot Overdrive, Rapid Airlift, Precision Strike |
| **SRF**, Salt Reef Front | Militia, gun trucks and older tanks at low prices | **Wildcatter**: extra income for every sector. **Roofline**: rocket teams in cover reload 20% faster | Radar Jammer, Flank Ambush, ATGM Pack |
| **BST**, Bastion | Eastern armor, autocannons and siege guns | **Overvolt**: builds 25% faster. **Long Hammer**: twelve mortar rounds instead of eight | Repair Bay, Smoke Breakthrough, Grad Salvo |

Each faction has eight units, from a rifle squad to a top-tier hull that needs a factory, a support yard and a doctrine. Prices, weapons, ammunition and the effect of every power are in the [full roster](docs/ROSTER.md).

**How to win a skirmish:** both sides start with 500 victory points. Hold two of the three sectors and the enemy's points drain. Hold all three and they drain faster. Destroying the command post ends the match at once.

**How to earn powers:** kills, captured sectors, breached gates and destroyed buildings give merit. Merit gives a rank at 100, 250 and 450 points, and each rank unlocks one power. The enemy commander earns and pays for the same powers in a skirmish and in a siege. In the campaign the chapters script his units, and he uses none.

**How to answer them:** anti-air hulls within 180 m of the target shoot one guided round out of the sky, but one round always gets through. Smoke or a wall between you and the launcher breaks a missile lock. A Grad Salvo cannot be intercepted, so drive out of its lane.

## Campaign: Salt to Crown

One company, eight chapters, one map each. Crews that survive keep their name, rank and kills. Two won chapters unlock the top tier.

| # | Chapter | Map | The job |
|---|---|---|---|
| 1 | **Salt Line Break** | Foundry Basin | Clear the west road, raise a factory and take the relay |
| 2 | **Derrick Holdout** | Twin Wells | Hold both pumps against a flank attack, then push through the canyon |
| 3 | **Quay Pincer** | Manifest Quay | Mortar the harbour plug and split the column behind it |
| 4 | **Iron Spearhead** | Wash Road | Reroute under fire, bring up the Apex Heavy and sit out a barrage |
| 5 | **Switchyard Breach** | Rail Yard | Crack the switchgate and beat the rail armor behind it |
| 6 | **Lockgate Squeeze** | Drydock Channel | Drop the center lock and cross in the west |
| 7 | **Signal Hold** | Relay Mesa | Hold the plateau against two raids, then cut the span |
| 8 | **Crown Finale** | Crown Basin | Breach the bastion gate and bring down the Grand Citadel |

Every chapter opens with three camera shots on the real map. Chapters five to eight also cut away at the big turns, while the battle goes on. `Space` or `Escape` skips any cutscene.

## Hold the Basin

Ten waves of Bastion armor come for your command post on Foundry Basin, Manifest Quay or Crown Basin. The enemy has no base and no income. Every wave is a fixed list of units, the same each time, with bosses in waves 5 and 10.

An **artillery corridor** is a lane of 80 x 18 m under red smoke, laid over your largest group of hulls. Sixteen shells follow 7, 6 or 5 seconds later, depending on the difficulty. Drive out sideways.

A wave is held when its vehicles are gone and at most two men are left, or after 170 seconds. That clock never ends a wave with a living boss, and never wave 10. **Medals** are kept for each map: bronze for wave 4, silver for wave 7 and gold for all ten. The exact waves are in the [roster](docs/ROSTER.md#hold-the-basin).

### Two commanders

A siege can have a second commander. Host it from **Multiplayer > New**, or put the mission on a dedicated server. Both share one army, one purse and one promotion ladder. The second commander can order units, build, train, unlock and use the promotion powers. Support strikes, doctrines, refunds, vehicle smoke and the gunner seat stay with the first commander. The [controls card](docs/CONTROLS.md#two-commanders) has the setup.

The server owns the battle. It checks every request of the second commander and refuses what is forged, old, out of bounds, too expensive or malformed.

> **Play co-op with people you trust.** The engine does not tell the server which machine sent a request, and it does not stop a modified client from overwriting shared variables directly. The checks catch mistakes and simple forgeries. They are not cheat protection. The [security policy](SECURITY.md#known-limit-of-co-op) has the details.

## Controls

| Input | Result |
|---|---|
| Left-drag, `Shift` + click, double-click | Select a box, add to the selection, select all of that type on screen |
| `Ctrl` + `1`-`5` / `1`-`5` | Store a group / recall it |
| Right-click / `Shift` + right-click | Move / move in a column |
| `Ctrl` + right-click | Attack a gate or span |
| `V` | Take the gunner seat, or go back to command |
| `B` / `N` / `F1`-`F8` | Factory / support yard / train a unit |
| `Y` / `U` | Choose one of two doctrines |
| `G` `H` `J` `K`, then click | Smoke, mortar, reserve squad, doctrine power |
| `Shift` + `1` `2` `3` | Unlock a promotion power |
| `Shift` + `G` `H` `J`, then click | Use a promotion power |
| `W` `A` `S` `D`, `Q` / `E`, wheel, `Space` | Pan, turn, zoom, center |

The [full controls card](docs/CONTROLS.md) has the rest.

## Join in

Forks, maps, factions, chapters, balance notes and bug reports are all welcome. [Contributing](CONTRIBUTING.md) shows how to start, and an issue with a link to your own RTS is just as good.

## Clean-room and Bohemia Interactive notice

Everything in this repository was made for Iron Vector: scripts, terrains, textures, sounds and story. It contains no names, voices, art or code from other strategy games. The six officer portraits are AI-generated images. Everything else in the pictures of the game is drawn by script. Details are in the [credits](CREDITS.md).

Iron Vector is an unofficial fan project. It is not affiliated with or endorsed by Bohemia Interactive. Arma is a registered trademark of Bohemia Interactive a.s. You need your own licensed copies of Arma 2 and Arma 2: Operation Arrowhead. Vehicles, soldiers, weapons, buildings and effects of those games are used by class name or file path from your installation. No Bohemia Interactive file is included here. Your use of the games and their content stays under the Bohemia Interactive end user licence.

## License

[MIT](LICENSE). The license covers the files in this repository, not the Arma games.
