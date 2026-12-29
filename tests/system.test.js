import test from 'node:test'
import assert from 'node:assert/strict'
import {Vector3} from 'three'
import {bodies,planets,belt,place} from '../src/system/bodies.js'
import {systemCamera,enlarge} from '../src/system/camera.js'
import {createZoom,nearest} from '../src/system/zoom.js'
import {hiddenWorlds,worldNames} from '../src/worlds/catalog.js'
import {hiddenFx,phenomenonNames} from '../src/phenomena/catalog.js'

const seen=(body,t,aspect,focus=null,amount=0)=>place(body,t,new Vector3()).project(systemCamera(t,aspect,focus,amount))
test('every body leads to a visible scene of its own',()=>{
 for(const b of bodies)assert.ok(!hiddenWorlds.includes(b.world)&&!hiddenFx.includes(b.sky),b.name)
 assert.equal(new Set(bodies.map(b=>b.world+'/'+b.sky)).size,bodies.length)
 assert.deepEqual([bodies[0].name,worldNames[bodies[0].world],bodies[0].sky],['Sonne','Deep Space',0])
 for(const b of bodies)assert.ok([worldNames[b.world],phenomenonNames[b.sky],'Schwarzes Loch'].includes(b.goal),b.goal)
})
test('the belt lies between Mars and Jupiter and no planets touch',()=>{
 const [mars,jupiter]=planets.slice(3,5),big=enlarge(.5)
 assert.ok(mars.distance+mars.radius*big<belt[0]&&jupiter.distance-jupiter.radius*big>belt[1])
 for(let i=1;i<planets.length;i++)assert.ok(planets[i].distance-planets[i-1].distance>(planets[i].radius+planets[i-1].radius)*big)
})
test('the row fits every screen, the sun is cut by the left edge',()=>{
 for(const aspect of [.46,.75,1.33,1.78,2.4])for(let t=0;t<900;t+=37){
  const sun=seen(bodies[0],t,aspect);assert.ok(sun.x>-1&&sun.x<-.7)
  let last=sun.x
  for(const p of planets){const v=seen(p,t,aspect);assert.ok(v.x>last&&v.x<.97&&Math.abs(v.y)<.5,p.name+' '+aspect);last=v.x}
 }
})
test('a flight ends with the body in the middle, large and without a jump',()=>{
 for(const aspect of [.5,1.78])for(const b of bodies.slice(0,9)){
  const end=seen(b,40,aspect,b,1);assert.ok(Math.abs(end.x)<.01&&Math.abs(end.y)<.01,b.name)
  let last=null
  for(let s=0;s<=1;s+=.01){
   const cam=systemCamera(40,aspect,b,s),gap=cam.position.distanceTo(place(b,40,new Vector3()))
   assert.ok(gap>b.radius*1.2,b.name);if(last)assert.ok(gap<last*1.001&&gap>last*.88,b.name+' '+s);last=gap
  }
 }
})
const run=(zoom,seconds)=>{for(let i=0;i<seconds*60;i++)zoom.update(1/60)}
test('click, wheel and return',()=>{
 const reached=[],zoom=createZoom(b=>reached.push(b.key)),[sun,,,earth]=bodies
 zoom.enter(earth);run(zoom,4);assert.deepEqual(reached,['earth'])
 zoom.leave(earth);assert.equal(zoom.amount,1);run(zoom,4);assert.equal(zoom.amount,0);assert.equal(zoom.focus,null)
 zoom.steer(sun,-.1);assert.equal(zoom.mode,'rest')
 zoom.steer(sun,.2);zoom.steer(earth,.1);run(zoom,3);assert.equal(zoom.focus,sun);assert.ok(zoom.amount>.25&&zoom.amount<.35)
 zoom.steer(sun,-1);run(zoom,3);assert.equal(zoom.mode,'rest')
 zoom.steer(sun,.6);run(zoom,5);assert.deepEqual(reached,['earth','sun'])
 zoom.enter(earth);run(zoom,1);zoom.back();run(zoom,4);assert.equal(zoom.amount,0);assert.equal(reached.length,2)
 zoom.enter(earth,true);zoom.update(0);assert.equal(reached.length,3)
})
test('the pointer finds the body under it, otherwise the nearest',()=>{
 const spots=[{body:'big',x:.2,y:.5,radius:.1,seen:true},{body:'small',x:.4,y:.5,radius:.01,seen:true},{body:'behind',x:.41,y:.5,radius:.01,seen:false}]
 assert.ok(nearest(spots,.28,.5,2).gap<0);assert.equal(nearest(spots,.28,.5,2).body,'big')
 assert.equal(nearest(spots,.41,.55,2).body,'small')
})
