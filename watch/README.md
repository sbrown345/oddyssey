# Explore Scheria exterior

Tap the ground to walk. Swipe left or right to turn, then press START or swipe up to recenter. Press UP or swipe down to build a panorama. Drag sideways to move the panorama, or use UP and DOWN. BACK closes the panorama or the map. The island has six places to find along the trail. When the nearest one isn't found yet, a gold marker points at the spot to walk to, or an arrow at the edge of the screen shows which way it is. Walk up to it and the watch buzzes, the count goes up, and you read its story. The island map shows found places as light dots and the rest as dark ones. The app remembers them, and starts a new search the next time you open it after finding all six.

The nearest place's name, whether it still has to be found, and the controls appear for a few seconds when you stop, turn or recenter. Tap the top of the walking view at any time for the menu, with Resume, Island map, Sound, and Quit Scheria. Tap Sound to cycle Music, Effects, and Off. Effects mode plays a short chime when a panorama is ready or you find a place.

The watch build uses a double-buffered scenery rebuild (adapted from [monkeyjump](https://github.com/sbrown345/monkeyjump)'s `demos/lantern-camera`). Terrain and landmarks draw into the back buffer in timer slices. The previous view stays visible until the completed buffer and its camera can be swapped together. In between, the view draws the held backdrop and projects the player over it.

From the Oddyssey directory, regenerate the terrain and build with [monkeyjump](https://github.com/sbrown345/monkeyjump) (set `MONKEYJUMP_DIR`, default `../monkeyjump`).

```sh
bun watch/export-island.js
bun watch/export-sprites.js
bun watch/export-audio.js
bun "${MONKEYJUMP_DIR:-../monkeyjump}/src/cli.ts" build watch --typecheck 3
bun "${MONKEYJUMP_DIR:-../monkeyjump}/src/cli.ts" build watch --typecheck 3 --release
bun "${MONKEYJUMP_DIR:-../monkeyjump}/src/cli.ts" run watch/bin/Scheria.prg 'wait 650ms; tap 253 285; wait 1300ms; swipe right; press enter; wait 650ms'
```

The exterior uses a packed height grid, a bounded window of terrain and reusable projection points. Terrain submission is bounded by the nearby tile window and split across timer calls. Whole tiles outside the viewing cone are rejected and faces crossing the near plane are clipped. There is no per-row polygon cutoff. The scenery buffer includes projected sun shadows. The player shadow is reprojected against the terrain on walking frames.
