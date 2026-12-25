# Iron Vector

**A real-time strategy game inside Arma 2: Combined Operations 1.64. Command the army from above, then press `V` and take the gunner seat yourself.**

![Twelve units selected on Drydock Channel](docs/images/gameplay_drydock_command.png)

Iron Vector runs on the engine of a 2009 military simulator. You build, train and order around a company from an RTS camera. Every hull and rifleman is a simulated object in the engine. At any moment you can climb into one of your vehicles, drive it with WASD and fire its gun. Then you step out and the battle is still running.

It needs no third-party addons. The two Steam games and this folder are enough.

> **Release candidate.** This is version 14.2-G2. Eight of its ten recorded tests on the real engine passed, and nobody has played a full match of it yet. [Release status](#release-status) says exactly what was tested.

## Three ways to play

| Mode | What it is | Players |
|---|---|---|
| **Skirmish** | Eight maps against an enemy commander who builds, raids and uses his own powers | 1 |
| **Campaign: *Salt to Crown*** | Eight chapters with 16:9 cutscenes. Crews, ranks and unlocks carry over | 1 |
| **Hold the Basin** | A siege of ten fixed waves on three of the maps, with bronze, silver and gold medals | 1 or 2 |

## Features

- **Full RTS command.** Drag-select, double-click by type, control groups, columns, flank orders and a clickable minimap.
- **Direct control.** `V` swaps you with the gunner of the selected vehicle and back.
- **Three factions, 24 units, six doctrines.** Every faction has its own roster, paint and support powers.
- **Commander promotions.** Merit from the battle gives three ranks, and each rank unlocks a power that only your faction has. Nine powers in all.
- **Every strike can be answered.** Smoke and a siren come first. Drive out, block the line of sight, or shoot a guided round out of the sky.
- **Eight custom maps** on original terrain, each with crossings to breach or demolish. Pathfinding reroutes at once.
- **Officers who talk to you.** A radio box shows who speaks, with a portrait, a name and the words. Six characters on three sides warn you of waves, strikes and new ranks.
- **Scripted cutscenes in the engine.** The camera flies over the real map with your own hulls in the shot.
- **An enemy with a plan.** It builds, saves, raids and pulls units back to defend its base. Three personalities, three difficulty levels.
- **45 original sounds,** all synthesized for this project.

| New in this version: officers on the radio | New in this version: the setup screen |
|---|---|
| ![An officer warns of an artillery corridor over your hulls](docs/images/gameplay_officer_warning.png) | ![Setup screen with both commanders and the map](docs/images/menu_command_setup.png) |
| Major Molot of the enemy battery announces a corridor. You have five seconds to leave the red zone | Pick the map, both factions, the difficulty and the enemy's tactics |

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

The pictures are captures of scripted test runs, straight from Arma 2: Operation Arrowhead 1.64. The officer warning and the setup screen show this version, the others show earlier builds. Those two and the siege picture come from the siege test, which marks a corridor five seconds ahead. The game gives five to seven. The cutscenes are 16:9 and fill the screen.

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

Hold the Basin runs on Foundry Basin, Manifest Quay and Crown Basin.

| Relay Mesa | Crown Basin |
|---|---|
| ![Plan of Relay Mesa](docs/images/map07_relay_mesa.png) | ![Plan of Crown Basin](docs/images/map08_crown_basin.png) |

## Factions

| Faction | Style | Doctrines |
|---|---|---|
| **VNG**, Vanguard | Modern western armor and the strongest single hull | **Spearpoint**: your own gun reloads 15% faster, Close Lance strike. **Liftline**: reserve squads twice as often, Pallet Burst repairs and rearms |
| **SRF**, Salt Reef Front | Militia, gun trucks and older tanks at low prices | **Wildcatter**: extra income for every sector, Sandline smoke wall. **Roofline**: rocket teams in cover reload 20% faster, Ambush drops a team on your sector |
| **BST**, Bastion | Eastern armor, autocannons and siege guns | **Overvolt**: builds 25% faster, Hard Shell halves damage for 30 seconds. **Long Hammer**: twelve mortar rounds instead of eight, Rolling Barrage |

Each faction has eight units, from a rifle squad to a top-tier hull that needs a factory, a support yard and a doctrine. Prices, weapons and ammunition are in the [full roster](docs/ROSTER.md).

**How to win a skirmish:** both sides start with 500 victory points. Hold two of the three sectors and the enemy's points drain. Hold all three and they drain faster. Destroying the command post ends the match at once.

## Commander promotions

Kills, captured sectors, breached gates and destroyed buildings earn merit. Merit gives a rank at 100, 250 and 450 points. Each rank brings one point, and the point unlocks the power of that rank. Merit belongs to one battle and is never saved.

| Rank | Vanguard (VNG) | Bastion (BST) | Salt Reef Front (SRF) |
|---:|---|---|---|
| 1 | **Sabot Overdrive**, 60 RP. Armor within 60 m reloads faster and hits 25% harder for 18 seconds | **Repair Bay**, 80 RP. A truck mends and rearms hulls within 35 m for 45 seconds. It can be destroyed | **Radar Jammer**, 60 RP. For 22 seconds a strike inside the veil comes 2.5 seconds later and loses one guided round |
| 2 | **Rapid Airlift**, 240 RP. A veteran IFV and a scout on a safe dry lane. Against an enemy with guided strikes the IFV is an anti-air hull | **Smoke Breakthrough**, 120 RP. Four smoke screens lead the way. Hulls inside take 25% less from the front for 20 seconds | **Flank Ambush**, 220 RP. Two anti-tank teams on a dry flank road, out of sight of the enemy command post |
| 3 | **Precision Strike**, 260 RP. Three guided shells at hulls near the red smoke, about 4 seconds after it | **Grad Salvo**, 260 RP. Sixteen shells over an 80 m lane, almost 5 seconds after red smoke | **ATGM Pack**, 240 RP. Four missiles into a 70 m circle, 3.5 seconds after orange smoke |

`Shift` + `1`, `2` or `3` unlocks a power. `Shift` + `G`, `H` or `J` picks it up, then click the target.

Anti-air hulls within 180 m of the target shoot one guided round out of the sky, but one round always gets through. Smoke or a wall between you and the launcher breaks a missile lock. A Grad Salvo cannot be intercepted, so drive out of its lane.

Your own powers work in all three modes. The enemy commander earns, unlocks and pays for the same powers in a skirmish and in a full siege. **In the campaign he is switched off:** the chapters script his units, and he never uses a promotion power.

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

Ten waves of Bastion armor come for your command post. The enemy has no base and no income. Every wave is a fixed list of units, the same each time.

| Wave | What comes |
|---|---|
| 1-2 | Scouts and motor infantry |
| 3-4 | IFVs with a mortar strike first |
| 5, boss | Two heavy tanks, an IFV and breachers, with an artillery corridor |
| 6-7 | A pincer over the outer lanes with flak and breachers |
| 8-9 | Heavy armor, two and three corridors, raiders after your factory |
| 10, boss | Three heavy tanks, flak and two IFVs, with two corridors at once |

An **artillery corridor** is a lane of 80 x 18 m under red smoke, laid over your largest group of hulls. Sixteen shells follow 7, 6 or 5 seconds later, depending on the difficulty. Drive out sideways.

A wave is held when its vehicles are gone and at most two men are left, or after 170 seconds. That clock never ends a wave with a living boss, and never wave 10. **Medals** are kept for each map: bronze for wave 4, silver for wave 7 and gold for all ten. The exact waves are in the [roster](docs/ROSTER.md#hold-the-basin).

### Two commanders

A siege can have a second commander. Host it from **Multiplayer > New**, or put the mission on a dedicated server. Both share one army, one purse and one promotion ladder. The second commander can order units, build, train, unlock and use the promotion powers. Support strikes, doctrines, refunds, vehicle smoke and the gunner seat stay with the first commander. The [controls card](docs/CONTROLS.md#two-commanders) has the setup.

The server owns the battle. It checks every request of the second commander and refuses what is forged, old, out of bounds, too expensive or malformed.

> **Play co-op only with people you trust.** The engine does not tell the server which machine sent a request, and it does not stop a modified client from overwriting shared variables directly. The checks catch mistakes and simple forgeries. They are not cheat protection.

## Controls

| Select and order | |
|---|---|
| Left-drag | Select everything in the box, up to 8 vehicles and 8 squads |
| `Shift` + click or box | Add to the selection |
| Double-click | Select all units of that type on screen |
| `Ctrl` + `1`-`5` / `1`-`5` | Store a group / recall it. Press twice to center on it |
| Right-click | Move. Vehicles spread out and squads go beside them. Hulls that are rolling keep their momentum while the new route is planned |
| `Shift` + right-click | Send all armor in a column |
| `Ctrl` + right-click | Attack a gate or span |
| `A` (tap) | Next order goes round the flank |

| Fight | |
|---|---|
| `V` | Take the gunner seat, or go back to command |
| `WASD`, mouse, left button | Drive, aim and fire in the gunner seat |
| `C` | Switch between gunsight and outside view |
| `X` | Smoke, once per vehicle |
| `L` / `Shift` + `L` | Skirmish: blow the first or second crossing on Wash Road, Drydock Channel, Relay Mesa and Crown Basin. Campaign: the action in the objective line |
| `G` `H` `J` `K` | Smoke, mortar, reserve squad, doctrine power. Then click the target |
| `Shift` + `1` `2` `3` | Unlock the promotion power of rank 1, 2 or 3 |
| `Shift` + `G` `H` `J` | Aim the promotion power of rank 1, 2 or 3. Then click the target |

| Build | |
|---|---|
| `B` / `N` | Factory (350 RP) / support yard (300 RP) |
| `F1`-`F8` | Train a unit |
| `Y` / `U` | Choose one of two doctrines |
| `Backspace` | Cancel and refund |

Camera: `WASD` pans, `Q` and `E` turn, the wheel zooms, `Space` centers. `F10` opens the skirmish setup. The [full controls card](docs/CONTROLS.md) has the rest.

## Release status

Version 14.2-G2, release candidate 1.2 of this package. Every mission passes the offline checks. The live results below come from scripted runs in the stock Steam version of Arma 2: Operation Arrowhead, 1.64.144629. The recordings last 60 to 85 seconds, the network tests up to a minute.

**p5** is the frame rate that 95% of the samples reach or beat. **Lowest** is the single slowest sample: first in the fighting, then in the whole recording. A run is a **Pass** only when the self-test inside the game and a stricter checker that reads the log afterwards both accept it.

### This version

Every recording made with the exact scripts of this release, good and bad: eight of ten passed. The frame rates are the lowest of the runs that passed.

| Part | Live result | p5 | Lowest, fight / all | Objects found | What happened |
|---|---|---:|---:|---:|---|
| Skirmish on Crown Basin, enemy commander active | Pass, 2 of 2 | 59.70 | 55.75 / 38.19 | 329 of 329 | Vehicles crossed gates of the moat seven and eight times, squads three times in each run. Nobody stood in the water. In one of the runs the game had to put men back on dry ground nine times. No vehicle stuck |
| Hold the Basin, compressed | **Pass, 2 of 3** | 58.61 | 50.96 / 38.19 | 346 of 346 | Waves 1 and 5 on Foundry Basin: two bosses, one corridor of 16 shells. The test ordered all six hulls in it to drive out. In one of the passing runs all six were clear at the first shell. In the other, five were, and the sixth took two hits and survived. Bronze medal. **In the failed run the game froze twice, for 11.8 and 5.0 seconds**, and then went on to the same medal |
| Promotion powers, Salt Reef Front and Bastion | Pass, 1 of 1 | 59.48 | 58.18 / 53.16 | 514 of 514 | Radar Jammer, Flank Ambush, ATGM Pack (4 of 4 missiles hit) and Smoke Breakthrough, and an enemy Precision Strike that lost one round to the jammer |
| Chapter 6, Lockgate Squeeze | **Pass, 2 of 3** | 59.70 | 58.82 / 51.95 | 329 of 329 | The whole chapter, from the opening film to the victory. The failed run was won as well, but with one gun hit where the test wants two |
| Chapter 7, Signal Hold | Pass, 1 of 1 | 59.70 | 57.97 / 38.84 | 409 of 409 | The whole chapter, from the opening film to the victory |
| Co-op command gate | Pass | | | | Dedicated server and headless client, both on one PC. 5 valid requests accepted, 6 forged ones and 42 bad packets refused, no desync |
| Co-op siege, waves 4 and 10 | Pass | | | | The real siege scripts on the same server and client, in an empty desert instead of the shipped map. The second commander joined late, twice. Vehicles drove, and the one in a corridor left it. Nothing was paid twice, both sides agreed at the end, gold medal |

### Earlier versions

These parts were recorded on older builds. On this version they pass the offline checks.

| Part | Build | Live result | p5 / lowest |
|---|---|---|---:|
| Maps 1-6, chapters 1-4 and the skirmish | v1-v9 | Pass | 59.70 / 57.97-58.82 in the last three runs |
| Relay Mesa skirmish | v10 | Pass | 59.70 / 54.61 |
| Chapter 5, Switchyard Breach | v11 | Pass. A newer v11 build won in the game, but the log checker refused it: one gun kill instead of two | 59.70 / 57.14 |
| Chapter 8, Crown Finale | v11 | Pass, *Campaign Victory* | 59.70 / 56.34 |
| Repair Bay and Grad Salvo of Bastion, used by the enemy commander | v13 | Pass, with five times the merit | 56.54 / 43.96 |
| All three powers of Vanguard | v13 | Won in the game in 2 of 3 runs, but the log checker refused both: the game looked for radio voices that the Steam version does not have. They have been off since v14 | 59.70 / 57.97 and 59.48 / 56.14 |

What this does not prove:

- **No person has played a full match of this version yet.** All runs were scripted, on self-test copies of the missions, on one gaming PC.
- **A few runs are little.** They show that a part works, not how often. We do not know what froze the siege: the two repeats were smooth, and it happened in none of the other 141 recordings in which we measured the frame rate. If your game stops for seconds, please tell us what was going on. While this version was made, six recordings of earlier scripts failed as well: two on frame rate, one because no missile hit, one because too few squads crossed the moat, and two because a tank got stuck beside a Repair Bay. Each of them got a repair before the runs above. The stuck tank came and went before that too, so watch for it.
- **The recordings are staged.** The siege is two of ten waves with eight units at the start and eight times the merit. The powers test hands out all ranks at the start. Chapter 7 starts with 1,100 RP instead of 500.
- **Full sieges are tested offline only.** In that model, on normal difficulty and with a large head start, a simple defender held all ten waves in 13 of 16 runs on Foundry Basin, 4 of 4 on Manifest Quay and 3 of 4 on Crown Basin. Our own target for Crown Basin was 4 of 4. A separate test of 16 runs there, with earlier scripts of this version, held only 8, so **its last wave is probably still too hard**. **With the start a player really gets, that defender never held all ten waves** in 24 runs: its best was wave 9 on Foundry Basin and wave 8 on the other two. A person may do better, but nobody has tried.
- **Two people have not played it together yet.** The network tests ran a real dedicated server and one scripted client on a single PC, so without the delay and loss of a real network. The siege test also had help: short breaks, and enemies that fall on command.
- **Known flaws:** in the tightest gaps between parked vehicles a tank can shuffle for up to a quarter of a minute before it is out. When two columns want the same causeway, those who wait can stand in the way of those who come off, and one backs out. In the offline model that happened 6 times in 240 crossings, and 16 times in 1,200 in a larger test, and nobody got stuck. Your own tanks can hit each other: in two recordings one destroyed a friendly vehicle with a single shot from behind.

### New since 1.1

- Officers on the radio, with portraits, and new menus.
- Squads cross every bridge of Crown Basin. On four of the ten they used to stop or walk all the way round. All ten are tested offline, three of them in the recordings.
- A fallen gate no longer stops the frame, and vehicles on one-lane causeways give way to each other.
- The missiles of the ATGM Pack hit their targets.
- The enemy commander goes on buying after he loses a factory or a yard, and defends them.
- Alt-Tab lets go of the camera keys.

Reports from real matches are welcome, above all for the sieges and co-op.

## Build and verify from source

You need Python 3.11 or newer. Run everything from the root of the repository.

```text
python -B scripts/verify_release.py
```

This checks every hash in [the manifest](release/MOD_MANIFEST.json), rebuilds all nineteen missions from `src/sqf` in memory and compares them byte for byte with the release. It also checks sounds, pictures, launcher, links and file hygiene. With `pip install -r requirements.txt` it decodes every sound as well.

To change the game, edit the scripts in `src/sqf` and build a playable copy:

```text
python -B scripts/build_missions.py
build\IronVector.cmd
```

The map addons, sounds and textures come ready-made in `release`. The tools that generated them are not part of this repository. [Architecture](docs/ARCHITECTURE.md) explains how the parts fit together, and [Contributing](CONTRIBUTING.md) covers new units, maps, chapters and waves.

| Folder | Contents |
|---|---|
| `src/sqf` | The game: 30 SQF scripts |
| `src/audio_m11`, `src/audio_m13`, `src/audio_m14` | The cutscene, promotion and siege sounds with their ledgers |
| `src/portraits` | The ledger of portraits, emblems and menu pictures, with the origin of each |
| `src/launcher` | The Windows launcher |
| `scripts` | Build and verification tools |
| `docs` | [Roster](docs/ROSTER.md), [controls](docs/CONTROLS.md), [architecture](docs/ARCHITECTURE.md) |
| `release` | The playable game: 14 addons, 19 missions, launcher and manifest |

## Clean-room and Bohemia Interactive notice

Everything in this repository was made for Iron Vector: scripts, terrains, textures, sounds and story. It contains no names, voices, art or code from other strategy games. The six officer portraits are AI-generated images. Everything else in the pictures of the game is drawn by script. Details are in the [credits](CREDITS.md).

Iron Vector is an unofficial fan project. It is not affiliated with or endorsed by Bohemia Interactive. Arma is a registered trademark of Bohemia Interactive a.s. You need your own licensed copies of Arma 2 and Arma 2: Operation Arrowhead. Vehicles, soldiers, weapons, buildings and effects of those games are used by class name or file path from your installation. No Bohemia Interactive file is included here. Your use of the games and their content stays under the Bohemia Interactive end user licence.

## License

[MIT](LICENSE). The license covers the files in this repository, not the Arma games.
