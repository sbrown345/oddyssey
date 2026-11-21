import { cp, mkdir, mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const watch = import.meta.dir;
const monkeyjump = resolve(process.env.MONKEYJUMP_DIR ?? join(watch, '../../monkeyjump'));
const output = resolve(process.argv[2] ?? join(watch, 'out/scheria-flythrough.png'));
const fps = 12;

const route = [
  { at: 0, x: -16, z: 2, yaw: .08, lift: .5 },
  { at: 2, x: -14, z: 12, yaw: .12, lift: 1 },
  { at: 4, x: -13, z: 24, yaw: .21, lift: .55 },
  { at: 6, x: -10, z: 35, yaw: .33, lift: 1.25 },
  { at: 8, x: -3, z: 47, yaw: -.18, lift: 1.4 },
  { at: 10, x: 4, z: 58, yaw: -.8, lift: 1.65 },
  { at: 12, x: 12, z: 65, yaw: -1.25, lift: .85 },
  { at: 14, x: 19, z: 68, yaw: -.12, lift: .65 },
  { at: 16, x: 21, z: 78, yaw: .03, lift: .35 },
  { at: 18, x: 21, z: 89, yaw: .46, lift: .65 },
  { at: 20, x: 21, z: 99, yaw: .04, lift: .65 },
  { at: 22, x: 21, z: 108, yaw: 0, lift: .35 },
  { at: 24, x: 21, z: 112, yaw: 0, lift: .15 },
];

function poseAt(at) {
  const end = route.findIndex(key => key.at >= at && key.at > 0);
  const from = route[end - 1];
  const to = route[end];
  const before = route[Math.max(0, end - 2)];
  const after = route[Math.min(route.length - 1, end + 1)];
  const duration = to.at - from.at;
  const t = (at - from.at) / duration;
  const t2 = t * t;
  const t3 = t2 * t;

  return ['x', 'z', 'yaw', 'lift'].map(key => {
    const entry = end === 1 ? 0 : (to[key] - before[key]) / (to.at - before.at) * duration;
    const exit = end === route.length - 1 ? 0 : (after[key] - from[key]) / (after.at - from.at) * duration;
    return (2 * t3 - 3 * t2 + 1) * from[key] + (t3 - 2 * t2 + t) * entry +
      (-2 * t3 + 3 * t2) * to[key] + (t3 - t2) * exit;
  });
}

async function buildCaptureApp(dir) {
  for (const name of ['manifest.xml', 'monkey.jungle', 'resources', 'source']) {
    await cp(join(watch, name), join(dir, name), { recursive: true });
  }

  const viewFile = join(dir, 'source/Scheria.mc');
  const source = await Bun.file(viewFile).text();
  const anchor = '    function recenter() as Void {';
  const playerDraw = '        if (mPanSector<0) { drawPlayer(dc,w); }';
  const statusDraw = '        dc.drawText(w*.5f,h*.174f,Graphics.FONT_XTINY,status,Graphics.TEXT_JUSTIFY_CENTER);';
  for (const line of [anchor, playerDraw, statusDraw]) {
    if (source.split(line).length !== 2) throw new Error('Scheria capture hook needs updating near ' + line.trim());
  }
  const hook = `    function flightPose(x as Float,z as Float,yaw as Float,lift as Float) as Void {
        mPlayerX=x;
        mPlayerZ=z;
        mHeading=yaw;
        mReady=false;
        recenter();
        mCamY+=lift;
    }

`;
  await Bun.write(viewFile, source.replace(anchor, hook + anchor).replace(playerDraw, '')
    .replace(/^        var status=mPanSector[^\n]*\n/m, '').replace(statusDraw, ''));

  const build = Bun.spawn([process.execPath, join(monkeyjump, 'src/cli.ts'), 'build', dir, '--typecheck', '3', '--release'], {
    cwd: monkeyjump,
    stdout: 'inherit',
    stderr: 'inherit',
  });
  if (await build.exited !== 0) throw new Error('Scheria recording build failed');
  return join(dir, 'bin/Scheria.prg');
}

const scratch = await mkdtemp(join(tmpdir(), 'scheria-capture-'));
try {
  const [{ Session }, { encodeAPNG }] = await Promise.all([
    import(pathToFileURL(join(monkeyjump, 'src/session.ts')).href),
    import(pathToFileURL(join(monkeyjump, 'src/gfx/canvas.ts')).href),
  ]);
  const prg = await buildCaptureApp(scratch);
  const session = new Session(prg, { logFile: false }).start();
  session.run('wait 2200ms');

  const duration = route.at(-1).at;
  const frames = [];
  const steps = duration * fps;
  for (let index = 0; index <= steps; index++) {
    const before = Number(session.run('inspect view.mRebuilds')[0].output);
    const args = poseAt(index / fps).map(value => value.toFixed(5));
    const result = session.run('call view.flightPose ' + args.join(' ') + '; wait 1600ms; inspect view.mRebuilds');
    const state = session.status();
    if (state.crashed || state.exited || Number(result.at(-1).output) !== before + 1) {
      throw new Error('Camera rebuild failed at frame ' + index + ': ' + JSON.stringify(state));
    }
    const image = session.sim.screenshot();
    frames.push({ px: image.px.slice(), ms: index === steps ? 1250 : 1000 / fps });
  }
  const { width, height } = session.sim.profile;
  await mkdir(dirname(output), { recursive: true });
  await Bun.write(output, encodeAPNG(width, height, frames));
  console.log(`Wrote ${frames.length} frames to ${output}`);
} finally {
  await rm(scratch, { recursive: true, force: true });
}
