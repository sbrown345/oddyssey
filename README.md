# Oddyssey (Explore Scheria)

> **Game / tech demo.** **Purpose:** Prove that a watch can draw a whole hilly 3D island, with sun shadows and landmarks, and still walk you across it smoothly. **Goal:** Give you a reason to cross the entire island, by finding six places from the *Odyssey* on the way from the beach to the palace.

A 3D walking explorer of Scheria—the Phaeacian island from the *Odyssey*—built for the Garmin fēnix 9 Pro 51 mm alongside a browser explorer and ray-traced island renders.

## Walk to Twin Harbours

<p align="center">
  <a href="media/oddyssey.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="media/walker.png">
    <img src="media/walk.png" width="32%" alt="Walking upstream to the washing pools and turning the camera.">
  </picture></a>
  <a href="media/oddyssey.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="media/ships.png">
    <img src="media/panorama.png" width="32%" alt="A full turn from the ships past the grove and back to the harbour.">
  </picture></a>
  <a href="media/oddyssey.mp4"><img src="media/map.png" width="32%" alt="The island map shows four of the six places found, with a ring round the player at Twin Harbours."></a>
</p>

**[Watch the full walk with music (MP4, 48 seconds)](media/oddyssey.mp4)** · Recorded in [monkeyjump](https://github.com/sbrown345/monkeyjump).

Tap the riverbank to walk to the washing pools. Swipe sideways to turn, then swipe up to bring the camera behind you. The path climbs past the well in Athena’s grove and drops down to the ships. Each place you reach tells its part of the story.

At 0:30 the watch app starts drawing four views. Drag sideways to look all the way around. At 0:44 the player opens **Menu → Island map**. The ring marks the end of the walk, and the two dark dots are the places still to find.

![All four panorama panels side by side, from the harbour walls and ships to the trees and well on the ridge.](media/horizon.png)

These are the four panels from the watch app laid out in one strip. Here’s the same harbour in the desktop ray tracer.

![Twin harbours of Scheria](renders/twin-harbours.png)

## What's in this repository

- **`watch/`** — Connect IQ watch app ([watch/README.md](watch/README.md)): tap the ground to walk, swipe to turn, find six places from the story, capture panoramas, and open the island map. Uses a packed height grid, frustum/near-plane clipping, projected sun shadows, and a double-buffered timer-sliced scenery rebuild.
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

To see how it works while you walk, run `mj web watch out/oddyssey.html --build --debug`, open the page and press **DevTools**. **Island** shows the whole island from above, with the six places, the camera and the ground it draws. **Picture** takes one view apart from the sky to the hero, and **Panorama** wraps the last panorama into a small planet.
