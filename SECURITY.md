# Security policy

## Supported version

Only the newest release gets fixes.

## Report a vulnerability

Please report it in private. Open the **Security** tab of this repository and choose **Report a vulnerability**. Do not open a public issue for it.

Say which file is affected, how to reproduce it and what an attacker could do. You will get an answer in the same report, and credit in the release notes if you want it.

## What counts

- `IronVector.cmd` runs, overwrites or deletes something it should not.
- A mission or addon affects files outside the game, or the player's profile beyond the Iron Vector campaign save and siege medals.
- The server of a siege runs a request that its own checks should refuse, or text from a request runs as code.
- A script in `scripts` writes outside this repository or runs content from an archive.
- A release file does not match `release/MOD_MANIFEST.json`.

Problems in the Arma games belong to Bohemia Interactive. Ordinary bugs and balance problems are welcome as public issues.

## Known limit of co-op

Play Hold the Basin only with people you trust. Arma 2 OA does not tell a server which machine sent a request, and it does not stop a modified client from calling `publicVariable` on any global variable of the mission. Someone who does that can speak for the other commander or damage the battle. The addons are not signed either.

The server refuses malformed, forged, repeated, out-of-bounds and unaffordable requests. That catches mistakes and simple forgeries, not a determined cheater. A mission cannot close this gap in the engine, so it does not count as a vulnerability of Iron Vector.

## What the launcher does

It reads the Steam folder from the registry, copies the nineteen missions to the `Missions` folder of Operation Arrowhead and the three sieges to `MPMissions`, moves older Iron Vector missions to a backup folder and starts the game. It uses no network, needs no administrator rights and deletes nothing. It is a short text file, so read it before you run it.

## Check your download

```text
python -B scripts/verify_release.py
```

This compares every release file with its SHA-256 hash. It finds damaged or partly changed copies. Someone who replaces the whole repository can replace the hashes too, so download from the original page.
