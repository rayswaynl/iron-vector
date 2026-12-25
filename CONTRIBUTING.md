# Contributing

Bug reports, balance notes, scripts, maps and chapters are all welcome.

## Report a problem

Open an issue with the mission name, what you did and what you saw. Add the lines of the game log that start with `IV_FC|`. The first one, `IV_FC|BOOT`, tells which build you ran. The log is `ArmA2OA.RPT` in the local application data of the game. Remove your user name from any path before you post it.

## Set up

You need Python 3.11 or newer. Working on the game itself also needs Arma 2: Combined Operations 1.64.

```text
pip install -r requirements.txt
python -B scripts/verify_release.py
python -B scripts/build_missions.py
build\IronVector.cmd
```

The packages are optional. They decode the sounds during verification.

## SQF for OA 1.64

Arma 2 OA is older than most SQF guides. Arma 3 commands fail here, sometimes without a message.

- Not available: `params`, `pushBack`, `append`, `apply`, `select {}`, `isEqualTo`, `remoteExec`, `parseSimpleArray`, `private _x = 1`.
- Declare locals with `private ["_a","_b"];`. Add to an array with `_list set [count _list,_x];`.
- `==` does not compare booleans or arrays. Write `_a && _b`, or compare the counts.
- `exitWith` leaves the current block only, not the whole function.
- Arrays are references. Copy with `+_list` before you store or change one.
- Wrap costly or unsafe conditions: `if (!isNull _v && {alive _v})`.
- Declare sound classes in `CfgSounds` without a `sounds[]` array.
- Long loops belong in the scheduled match loop or in the background, with short sleeps. The frame callback has to stay light.
- Global names start with `FC_`. Search first: a second definition of a name silently replaces the first.
- Only `init.sqf` loads scripts. Add a new script there.
- In a siege with two players only the server changes the battle. A new action of the second commander needs a command in `fc_mp_g2.sqf` with its own checks, never a public variable of its own.

## Change a unit

`src/sqf/fc_roster_g2.sqf` holds one row per unit: name, price, supply, tier, build time, classes, role, turret weapon, damage factor, paint slots and ammunition type. Use classes of Arma 2 or Operation Arrowhead only, so that nobody needs an extra addon. The number of paint slots must match `hiddenSelections` of the class. If it does not, the match stops with a message that names the class. Update [docs/ROSTER.md](docs/ROSTER.md) in the same change.

## Add a map

A map has two parts.

1. **The world**: an addon with an `8WVR` terrain, its textures and a `CfgWorlds` class based on `Desert_E`. Unpack one of the map addons as an example. [Architecture](docs/ARCHITECTURE.md#terrain) lists the sizes.
2. **The mission**: start from the closest existing one.

```text
python -B scripts/build_missions.py --unpack RelayMesa_Skirmish
python -B scripts/build_missions.py --pack build/missions/<folder>
```

Rename the folder after your world, change `addOns[]` in `mission.sqm` and replace the map table. The table holds the grid, routes, building pads, crossings and object checks. The terrain and table generators are not published, so plan to write your own. Then add the name to `FC_Theaters` in `fc_setup_g2.sqf`, to `FC_Scenarios` in every map table and to the selector in `description.ext`.

Every sector and both bases must stay reachable in all four states of the two crossings.

## Add a chapter

1. Unpack the chapter closest to your idea and add its cutscene rows to the map table: `FC_Film`, `FC_Radio`, `FC_Sparks` and `FC_Turns`.
2. Add the objectives to `FC_Tasks` in `fc_campaign_g2.sqf` and the events to the same script.
3. Add the title to `FC_Names`, raise `FC_LastChapter` and extend `FC_BlankBook` and `FC_UpgradeBook` in `fc_ledger_g2.sqf`. An old save must keep its crews.
4. Add the mission to the launcher.

Write your own story and names. Do not use names, voices, music or art from other games.

## Change a power or a wave

The nine powers are at the top of `src/sqf/fc_promo_g2.sqf`: names, prices, pauses and strike rows. Every strike has to show smoke and sound before it lands, and there has to be a way to answer it.

`FC_SiegeTable` in `src/sqf/fc_siege_g2.sqf` holds one row per wave: name, units, mortar strikes, artillery corridors, corridors at once and boss. A unit is its roster row, its lane and whether it goes round the flank. Keep it a fixed table, so that a medal means the same for everyone. Update [docs/ROSTER.md](docs/ROSTER.md) in the same change.

## Before you open a pull request

- [ ] The change is tested in the game, and the description says on which mission. For co-op, say how many machines were connected.
- [ ] After a script change: `python -B scripts/build_missions.py --release` has updated the missions and the manifest.
- [ ] `python -B scripts/verify_release.py` ends with `RESULT: PASS`.
- [ ] `gitleaks dir . --no-banner --redact` finds nothing.
- [ ] `osv-scanner scan source -r .` finds nothing, if you touched the Python packages.
- [ ] `lychee --offline --no-progress .` finds no broken links, if you touched the documents.
- [ ] New sounds, textures or models are your own work, and [CREDITS.md](CREDITS.md) says how you made them. Say so when a picture is AI-generated.
- [ ] No game files, no personal paths, no log files.

By opening a pull request you agree to publish your work under the [license](LICENSE) of this repository.
