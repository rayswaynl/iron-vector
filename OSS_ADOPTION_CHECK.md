# Open-source adoption check

What Iron Vector uses, under which license, and what it writes itself. This covers the whole project, including the internal tools that made the release files.

## Dependencies of this repository

| Component | Version | License | Used for | Shipped here |
|---|---|---|---|---|
| Python standard library | 3.11 or newer | PSF-2.0 | Building and verifying | No |
| NumPy | 2.4.2 | BSD-3-Clause (its wheels add parts under 0BSD, MIT, Zlib and CC0-1.0) | Optional: sound level check | No |
| SoundFile | 0.14.0 | BSD-3-Clause | Optional: sound decoding | No |
| libsndfile, inside the SoundFile wheel | as bundled | LGPL-2.1-or-later | Loaded by SoundFile as a separate library | No |
| cffi, pycparser, typing-extensions | set by SoundFile | MIT, BSD-3-Clause, PSF-2.0 | Needed by SoundFile | No |
| Arma 2 OA 1.64 with Arma 2 | 1.64 | Proprietary, own copy needed | Engine, SQF runtime, models and effects | No |

`requirements.txt` pins the tested versions. `pyproject.toml` gives the allowed range.

The game needs **no third-party client mods**. No library, font or game file is part of a release archive.

## Internal tools, not published

| Component | License | Used for |
|---|---|---|
| Shapely with GEOS | BSD-3-Clause, LGPL-2.1 | Offline geometry and route checks |
| greenlet | MIT and PSF-2.0 | Offline model of the SQF scheduler |
| NumPy, SoundFile | as above | Making terrains and sounds |
| Pillow | MIT-CMU (older versions list it as HPND) | Making textures and map pictures |
| Google image model | Online service under Google's terms, no code or weights used | Making the six portraits, see the [credits](CREDITS.md) |

No code of these ends up in the release files. The six portraits do.

## Build or adopt

| Part | Decision | Reason |
|---|---|---|
| `src/sqf` | Build on the native OA 1.64 commands | RTS control with a live gunner seat needs direct access to the engine. Community frameworks would become a required client mod. Co-op uses the engine's own public variables for the same reason |
| `src/audio_m11`, `src/audio_m13`, `src/audio_m14` | Build | Original cues avoid sample licenses. The OGG files come from SoundFile and libsndfile |
| `src/launcher` | Build | A plain batch file needs no runtime and can be read before it runs |
| `scripts` | Build on the standard library, with NumPy and SoundFile as optional extras | PBO files are simple when uncompressed. Archive tools for Arma would add a Windows-only dependency |
| `release` | Build | Output of this project |
| Secret, dependency and link scans | Adopt gitleaks (MIT), osv-scanner (Apache-2.0) and lychee (Apache-2.0 or MIT) | Run as separate programs, not included |

## License result

All Python dependencies are permissive, apart from libsndfile. Its LGPL terms matter only to someone who redistributes the SoundFile wheel, and this repository does not. Commercial use in the EU is not restricted by any dependency listed here.
