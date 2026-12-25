# Architecture

[Back to the overview](../README.md)

Iron Vector is a set of missions plus a small addon. Three of the missions also run with two players. The addon holds what the engine must load at start: terrain, sound and pictures. Everything else, from the camera to the enemy, is SQF inside the mission.

```mermaid
flowchart TB
  L[IronVector.cmd] -->|copies| P[19 mission archives]
  L -->|loads| A["@IronVector: 8 map addons, 5 sound addons, 1 picture addon"]
  subgraph Mission
    I[init.sqf] --> T[map table: grid, routes, pads, cutscene rows]
    I --> M[29 script modules]
    M --> D[description.ext: panels and dialogs]
  end
  P --> Mission
  A --> G[Arma 2 OA 1.64 engine]
  Mission --> G
  G --> S[Models, sounds and effects of the installed games]
```

## Layers

| Layer | Contents | May use |
|---|---|---|
| Bootstrap | `init.sqf`: loads the table and the modules, owns the frame callback and the match loop | Everything below |
| Modules | `fc_*_g2.sqf`: one subject each | Each other's `FC_` functions at run time |
| Data | Map table, roster, dialogs | Nothing |

Only `init.sqf` loads files. A module never loads another one, so the load order is in one place and there are no upward or circular loads.

## Modules

| Script | Subject |
|---|---|
| `fc_world` | Map start, camera, object check, clocks after a pause, error screen |
| `fc_drive` | Grid, pathfinding, steering and hull separation |
| `fc_orders` | Destinations, columns, footprints and the order ring |
| `fc_select` | Click, box, type and group selection |
| `fc_input` | Keyboard and camera movement |
| `fc_core` | Unit slots, spawning and match reset |
| `fc_roster` | Factions, units, structures and prices |
| `fc_econ` | Income, training queues and supply |
| `fc_build` | Construction and building damage |
| `fc_combat` | Target choice, damage by facing, sectors and victory points |
| `fc_callin` | Support powers and doctrines |
| `fc_promo` | Merit, ranks, the nine promotion powers and how the enemy uses and dodges them |
| `fc_gates` | Barriers, crossings and the route change they cause |
| `fc_ai` | Enemy budget, attacks, raids and base defence |
| `fc_direct` | Gunner seat, driving and firing by hand |
| `fc_hud` | Every on-screen panel and marker |
| `fc_feel` | Muzzle, impact and dust effects within one budget |
| `fc_sfx` | Sound priorities and music |
| `fc_setup` | Skirmish setup and chapter brief |
| `fc_campaign` | Chapter objectives and events |
| `fc_siege` | Hold the Basin: waves, artillery corridors and medals |
| `fc_mp` | Request gate and shared state for two commanders |
| `fc_wing` | Co-op battle: the server's picture and the second commander's screen |
| `fc_ledger` | Crews, ranks, unlocks, the saved company and the saved medals |
| `fc_cinema` | Cutscene camera, film lines and effects |
| `fc_comms` | The radio box: who speaks, with which portrait, name and words |
| `fc_match` | The match loop and the frame callback |
| `fc_endgame` | Result screen, rematch and clean-up |
| `fc_proof` | Scripted self-test runs. Inactive in the nineteen missions |

## One frame

1. `onEachFrame` moves the camera and the hulls, applies finished routes and draws the panel.
2. A scheduled loop runs five times per second for economy, sectors, construction, squads and the enemy.
3. Path searches run in the background and hand over their result. The frame callback publishes it.

Damage handlers only record what happened. The next tick acts on it. That keeps two events in the same frame from changing the map graph twice.

## Who plays the enemy

| Mode | Units | Promotion powers |
|---|---|---|
| Skirmish | The enemy commander builds, trains and raids | Yes, from the same merit and prices as yours |
| Hold the Basin | A fixed table of ten waves | Yes. The waves bring him RP |
| Campaign | The script of the chapter | No. `FC_LiveAI` is off |

## Two commanders

The server owns every unit, point and clock. The second commander runs a thin client: it draws what the server publishes and sends requests.

```mermaid
sequenceDiagram
  participant W as Second commander
  participant S as Server
  W->>S: IV_MP_Req [number, sender, command, payload]
  S->>S: gate: shape, sender, side, number, bounds, ownership, cooldown, price
  S-->>W: IV_MP_Snap [revision, wave, points, RP, rank, orders, medals, hash]
  S-->>W: IV_MP_View, the picture of the field, twice per second
```

- Six commands exist: `order`, `build`, `train`, `promo_unlock`, `promo_cast` and `jip_sync`. The last one asks for the current state after a late join.
- Request numbers only go up, so a repeated packet is refused. They may skip at most 256, so one forged number cannot lock a player out.
- `fc_mp` knows nothing of the battle. The mission fills in six small functions, such as price, ownership and run. Untouched, the gate refuses everything.
- The hash covers the seven numbers of the snapshot, not the whole battlefield.

**Limits.** Arma 2 OA does not tell a server which machine sent a variable, and it lets any client publish any global variable. The gate is therefore an honest referee, not cheat protection. The gate passed on a real dedicated server with a headless client on the same PC, and so did a short siege of two waves with a late join. A siege with two people has not been played yet.

## Pathfinding

The battlefield is a grid of 64 x 40 cells of 10 m. Each map table stores the open edges of that grid for all four states of its two crossings, plus route trees to the sectors. When a gate falls, the game switches to the graph of the new state and replans the units that were heading that way. Most orders read a stored tree. Free targets use an A* search.

## Terrain

Each map addon contains one world in the editable `8WVR` format:

- 256 x 256 heights at 4 m, which gives a world of 1024 x 1024 m
- 64 x 64 material cells of 16 m
- object placements: a matrix, an ID and the path of a model in the installed games
- one satellite texture, one mask and one detail texture in `.paa` format, with their `.rvmat` materials

The models themselves are not in the addon. When a map starts, `fc_world` looks up every placement and stops with a message if one is missing.

## Archives

A mission or addon is a plain PBO: a header with the prefix, a file table, the uncompressed files in name order and a SHA-1 trailer. Time stamps are zero, so the same input gives the same bytes. [`scripts/pbo.py`](../scripts/pbo.py) reads and writes them.

[`scripts/build_missions.py`](../scripts/build_missions.py) puts `src/sqf` into the nineteen missions. It writes one thing itself: `FC_NavHash`, a hash of the mission payload that the game prints to its log at start. A log therefore shows which build made it.

## Sound

Five addons declare 45 cues in `CfgSounds` and `CfgMusic`. The configs only add classes. OA 1.64 silently loses a `sounds[]` array written next to the inherited one, so there is none. `fc_sfx` plays at most three effects per half second and picks the most important first.

## Saved data

The campaign keeps one company in the player's profile: crews, chapters won and unlocks. Each chapter works on a copy, and the result is saved once at the end. A retry starts from the same state.

Siege medals have an entry of their own, with the best medal and wave for each map. A siege never touches the company. Merit and promotion powers are never saved.
