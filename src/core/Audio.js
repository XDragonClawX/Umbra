// Environment only. Music and ASMR remain separate HTML media tracks.
export function atmosphere(){
 let ctx,master,pan,wind,bass,ice,pulse
 function enable(){
  if(!window.AudioContext)return
  if(ctx){ctx.resume();return}
  ctx=new AudioContext()
  master=ctx.createGain();master.gain.value=0;master.connect(ctx.destination)
  pan=ctx.createStereoPanner();pan.connect(master)
  const buffer=ctx.createBuffer(1,ctx.sampleRate*4,ctx.sampleRate),data=buffer.getChannelData(0)
  for(let i=0;i<data.length;i++)data[i]=Math.random()*2-1
  const source=ctx.createBufferSource();source.buffer=buffer;source.loop=true;source.start()
  function layer(hz,q){
   const f=ctx.createBiquadFilter(),v=ctx.createGain()
   f.type='bandpass';f.frequency.value=hz;f.Q.value=q;v.gain.value=0
   source.connect(f).connect(v).connect(pan)
   return v.gain
  }
  wind=layer(490,.58);ice=layer(3320,47);bass=layer(55,2.1);pulse=layer(130,4)
 }
 function update(on,volume,w,fx,t,zoom,novaAge){
  if(!ctx)return
  const set=(p,v,tau=.28)=>p.setTargetAtTime(v,ctx.currentTime,tau)
  const hush=fx[6]>.5&&novaAge>9&&novaAge<12
  set(master.gain,on&&!hush?volume*.54:0,.085)
  set(pan.pan,.73*Math.sin(t*.15))
  set(wind,.22*(w[6]+w[11])+.106*(w[3]+w[12]+w[9]))
  set(bass,fx[0]*Math.min(1,zoom*.64)+.59*fx[12])
  set(ice,(w[4]+w[5]+w[8])*(.05+.28*Math.max(0,Math.sin(t*1.52))**12))
  set(pulse,(fx[8]+fx[13])*.9*Math.max(0,Math.cos(t*2.7))**8,.048)
 }
 function recordingBus(){
  enable()
  const dest=ctx.createMediaStreamDestination()
  master.connect(dest)
  return {ctx,dest}
 }
 return {enable,update,recordingBus,mute(){if(ctx)master.gain.setTargetAtTime(0,ctx.currentTime,.045)}}
}
