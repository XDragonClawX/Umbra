import test from 'node:test'
import assert from 'node:assert/strict'
import {worlds,order,duration,cameraAt,position,radius,eccentricity} from '../src/flight/track.js'
import {PerspectiveCamera,Quaternion,Vector3,Scene,Matrix4,Triangle} from 'three'
import {MathUtils} from 'three'
import fs from 'node:fs'
import {shownWorlds} from '../src/worlds/catalog.js'
import {populate,ringPlanes} from '../src/flight/geometry.js'
import {silverCamera,silver} from '../src/flight/silver.js'
test('Silver Horizon keeps the core centred and loops in both orientations',()=>{
 for(const aspect of [9/16,16/9]){
  const camera=new PerspectiveCamera()
  silverCamera(0,aspect,[0,0,1],camera)
  const start=camera.clone()
  for(let i=1;i<=192;i++){
   const previous=camera.quaternion.clone()
   silverCamera(silver.duration*i/192,aspect,[0,0,1],camera)
   assert.ok(previous.angleTo(camera.quaternion)<.04)
   assert.ok(camera.position.distanceTo(worlds[0].center)>100)
   const screen=worlds[0].center.clone().project(camera)
   assert.ok(Math.hypot(screen.x,screen.y)<1e-8)
  }
  assert.ok(start.position.distanceTo(camera.position)<1e-8)
  assert.ok(start.quaternion.angleTo(camera.quaternion)<1e-6)
 }
})
test('The flight visits every shown world once and closes in both position and orientation',()=>{
 assert.deepEqual(order.slice().sort((a,b)=>a-b),shownWorlds)
 for(const w of worlds)if(!shownWorlds.includes(w.id))assert.equal(w.r,0)
 assert.ok(position(0).distanceTo(position(duration))<1e-8)
 assert.ok(cameraAt(0).quaternion.angleTo(cameraAt(duration).quaternion)<1e-6)
})
test('No jumps at 60 Hz or collisions with solid planets',()=>{
 let acceleration=0,step=0,turn=0,at=0,gap=Infinity
 const velocity=new Vector3(),previous=new Vector3(),cam=new PerspectiveCamera(),q=new Quaternion(),p=new Vector3()
 for(let i=0;i<=60*duration;i++){
  cameraAt(i/60,1.77,undefined,cam)
  if(i){
   const angle=q.angleTo(cam.quaternion)
   if(angle>turn){turn=angle;at=i/60}
   velocity.subVectors(cam.position,p)
   if(i>1)acceleration=Math.max(acceleration,velocity.distanceTo(previous)*3600)
   previous.copy(velocity)
   step=Math.max(step,velocity.length())
  }
  q.copy(cam.quaternion);p.copy(cam.position)
  for(const w of worlds)if(w.r)gap=Math.min(gap,w.center.distanceTo(p)-w.r)
 }
 console.log({step,acceleration,turn,at,gap})
 const peakSpeed=2*Math.PI*radius/duration*(1+eccentricity)
 assert.ok(step*60<peakSpeed*1.1&&turn<.012&&gap>2&&acceleration<6)
})
// The strongest displacement any map can add to a vertex, as terrain.glsl spreads it.
const source=fs.readFileSync('src/flight/terrain.glsl','utf8')
const highest=Math.max(...[...source.slice(source.indexOf('vec4 massif'),source.indexOf('#ifdef VERTEX')).matchAll(/([\d.]+)\*w/g)].map(m=>+m[1]))
test('Camera clears terrain, crystals and debris along the low passes',()=>{
 assert.ok(highest>1)
 const scene=new Scene()
 populate(scene,null,ringPlanes())
 const transform=new Matrix4(),nearest=new Vector3()
 for(const mesh of scene.children){
  if(!mesh.isMesh)continue
  const id=mesh.userData.world,w=worlds[id]
  const pos=mesh.geometry.attributes.position,index=mesh.geometry.index
  const samples=[]
  const start=order.indexOf(id)*60
  for(let i=-100;i<500;i++)samples.push(position(start+i*.08).sub(mesh.position))
  const at=i=>{
   const p=new Vector3().fromBufferAttribute(pos,index?index.getX(i):i).applyMatrix4(transform)
   if(!mesh.userData.rises)return p
   const x=p.dot(w.side),away=Math.hypot(x,p.dot(w.forward)),s=MathUtils.smoothstep
   return p.setLength(p.length()+highest*s(Math.abs(x),9,26)*(1-s(away,54,74)))
  }
  let clearance=Infinity
  for(let j=0;j<(mesh.count||1);j++){
   if(mesh.isInstancedMesh)mesh.getMatrixAt(j,transform)
   for(let i=0;i<(index?.count??pos.count);i+=3){
    const tri=new Triangle(at(i),at(i+1),at(i+2))
    const r=tri.a.dot(w.side)+w.center.dot(w.side)-radius
    const extent=Math.max(tri.a.distanceTo(tri.b),tri.a.distanceTo(tri.c))
    if(Math.abs(r)>extent+32)continue
    for(const p of samples){
     if(p.distanceToSquared(tri.a)>(extent+4)**2)continue
     tri.closestPointToPoint(p,nearest)
     clearance=Math.min(clearance,p.distanceTo(nearest))
    }
   }
  }
  assert.ok(clearance>1.9,w.name+' clearance '+clearance)
 }
})
