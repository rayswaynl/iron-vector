# Contributing

Iron Vector is an open-source RTS framework for Arma 2: Operation Arrowhead. Bug reports, balance notes, scripts, maps, factions and chapters are all welcome. So are forks: take it, rename it and build your own RTS on it.

## Good places to start

- **Units and balance.** Prices, armor and waves are tables. The last waves of Crown Basin and the enemy budgets reward careful tuning.
- **Traffic.** Two columns that want the same causeway, and tanks in tight gaps between parked vehicles, are the hardest cases for `fc_drive_g2.sqf`.
- **Co-op.** Support strikes, doctrines and refunds belong to the first commander. Each one can become a checked command for the second.
- **Content.** A new faction, a new map or a new campaign shows best what the framework can do.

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

## The loop

1. Edit a script in `src/sqf`.
2. Run `python -B scripts/build_missions.py`. It writes a playable copy to `build` and leaves `release` alone.
3. Run `build\IronVector.cmd` and play your change.
4. When it is right, run `python -B scripts/build_missions.py --release` to update the missions and the manifest.

Pictures, dialogs and map tables live inside each mission. Unpack one mission with `--unpack`, change the files and pack it again with `--pack`. Do that after step 2, because a full build writes all nineteen missions again. To keep such a change, copy the packed mission from `build/pbo` to `release/pbo` and run `--release`.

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

## Change a faction

A faction is one position in several tables, in the order VNG, SRF, BST. The quickest way to a new one is to replace one of the three.

| Table | Script | Contents |
|---|---|---|
| `FC_Catalog`, `FC_Extra` | `fc_roster_g2.sqf` | The eight units, and hulls that only a power brings |
| `FC_BaseTypes` | `fc_roster_g2.sqf` | Command post, factory and support yard |
| `FC_Gunners`, `FC_Paints`, `FC_Tags` | `fc_roster_g2.sqf` | Crew class, paint texture and short name |
| `FC_SetupLabels`, `FC_Dossier` | `fc_setup_g2.sqf` | Names, portraits and texts on the setup screen |
| `FC_DocNames`, `FC_SupportNames` | `fc_callin_g2.sqf` | Two doctrines and their powers |
| `FC_PowerNames`, `FC_PowerCost`, `FC_PowerWait`, `FC_StrikeRows` | `fc_promo_g2.sqf` | Three promotion powers |

The paint is a `.paa` texture inside each mission. The siege always brings the third faction, and its waves name units by their row in `FC_Catalog`.

## Add a map

A map has two parts.

1. **The world**: an addon with an `8WVR` terrain, its textures and a `CfgWorlds` class based on `Desert_E`. Unpack one of the map addons as an example. [Architecture](docs/ARCHITECTURE.md#terrain) lists the sizes.
2. **The mission**: start from the closest existing one.

```text
python -B scripts/build_missions.py --unpack RelayMesa_Skirmish
python -B scripts/build_missions.py --pack build/missions/<folder>
```

Rename the folder after your world, change `addOns[]` in `mission.sqm` and replace the map table. The table holds the grid, routes, building pads, crossings and object checks. Write your own generator for the terrain and the table: the ones of this project are not part of the repository, but [`scripts/pbo.py`](scripts/pbo.py) opens the finished files as examples. Then add the name to `FC_Theaters` in `fc_setup_g2.sqf`, to `FC_Scenarios` in every map table and to the selector in `description.ext`.

Every sector and both bases must stay reachable in all four states of the two crossings.

The tools know the maps and files of this release. If you add some, extend the pattern `TABLE` in `scripts/build_missions.py` (map tables `map01.sqf` to `map08.sqf`), the counts `ADDON_COUNT` and `MISSION_COUNT` in `scripts/verify_release.py`, the file patterns in `src/launcher/IronVector.cmd` and the rows of `release/MOD_MANIFEST.json`.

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
