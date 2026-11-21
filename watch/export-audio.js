const rate=16000;
const tau=2*Math.PI;
const beat=.40;
const tune=[62,69,72,74,76,74,72,69,64,69,71,72,74,72,69,67,62,65,69,72,71,69,65,64,62,69,72,74,72,69,65,64];
const chords=[[50,57,62],[48,55,64],[46,53,62],[48,55,60]];
const oscillator=(note,t)=>Math.sin(tau*440*2**((note-69)/12)*t);
function pluck(note,t) {
  if(t<0 || t>1.5)return 0;
  return Math.min(1,t/.012)*Math.exp(-3.8*t)*
    (.68*oscillator(note,t)+.19*oscillator(note+12,t)+.13*oscillator(note+19,t));
}
async function wav(name,seconds,signal){
  const count=Math.round(seconds*rate),b=Buffer.alloc(44+count*2);
  b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);
  b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);
  b.write('data',36);b.writeUInt32LE(count*2,40);
  for(let i=0;i<count;i++)b.writeInt16LE(Math.round(signal(i/rate)*32767),44+i*2);
  await Bun.write(new URL('resources/audio/'+name+'.wav',import.meta.url),b);
}
await wav('scheria',beat*tune.length,t=>{
  const step=Math.floor(t/beat);
  let sound=0;
  for(let j=step-3;j<=step;j++){
    const phase=(j+tune.length)%tune.length, dt=t-j*beat;
    const chord=chords[Math.floor(phase/8)];
    sound+=pluck(tune[phase],dt)*.33;
    if(phase%2===0)sound+=pluck(chord[(phase%8)/2%3],dt)*.17;
    if(phase%4===0)sound+=pluck(chord[0]-12,dt)*.11;
  }
  return sound;
});
await wav('arrival',.36,t=>.34*pluck(76,t)+.20*pluck(81,t-.075));
