# Oddyssey (Explore Scheria)

A 3D walking explorer of Scheria—the Phaeacian island from the *Odyssey*—built for the Garmin fēnix 9 Pro 51 mm alongside a browser explorer and ray-traced island renders.

![Twin harbours of Scheria](renders/twin-harbours.png)

## What's in this repository

- **`watch/`** — Connect IQ watch app ([watch/README.md](watch/README.md)): tap the ground to walk, swipe to turn, capture panoramas, and open the island map. Uses a packed height grid, frustum/near-plane clipping, projected sun shadows, and a double-buffered timer-sliced scenery rebuild.
- **`explore-scheria.html` / `scheria-geometry.js`** — Interactive browser explorer and shared procedural island geometry.
- **`renders/`** — Desktop ray-traced renders of the same island geometry (`twin-harbours.png`, `athenas-grove.png`, `aretes-hearth.png`, `river-mouth.png`, `washing-pools.png`).

## Building the watch app

Requires Bun, the Connect IQ SDK (`fenix9pro51mm`), and [monkeyjump](https://github.com/sbrown345/monkeyjump) (set `MONKEYJUMP_DIR`, default `../monkeyjump`):

```sh
bun watch/export-island.js
bun watch/export-sprites.js
bun watch/export-audio.js
bun "${MONKEYJUMP_DIR:-../monkeyjump}/src/cli.ts" build watch --typecheck 3 --release
bun watch/flythrough.js out/scheria-flythrough.png
```

See [watch/README.md](watch/README.md) for watch controls and renderer notes.
