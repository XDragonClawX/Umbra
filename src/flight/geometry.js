import * as T from 'three'
import {mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js'
import {worlds,order} from './track.js'
export function ringPlanes(){
 return worlds.map(w=>new T.Vector3(0,1,0).addScaledVector(w.side,w.id===2?-.16:.055).addScaledVector(w.forward,w.id===5?-.09:.08).normalize())
}
export function randomSource(seed=104){
 return ()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
}
function hash(x,y){
 let h=Math.imul(x,374761393)+Math.imul(y,668265263)
 h=Math.imul(h^(h>>>13),1274126177)
 return ((h^(h>>>16))>>>0)/4294967296
}
function noise(x,z){
 const i=Math.floor(x),j=Math.floor(z),s=x-i,t=z-j
 const a=s*s*(3-2*s),b=t*t*(3-2*t)
 return (hash(i,j)*(1-a)+hash(i+1,j)*a)*(1-b)+(hash(i,j+1)*(1-a)+hash(i+1,j+1)*a)*b
}
const ramp=(a,b,x)=>T.MathUtils.smoothstep(x,a,b)
function relief(id,x,z){
 let h=0,amp=.55,k=.09
 for(let j=0;j<6;j++){
  const g=noise(x*k+id*17,z*k)
  h+=amp*(1-Math.abs(2*g-1));amp*=.52;k*=2.02
 }
 const ridge=ramp(7,28,Math.abs(x+2*Math.sin(z*.25)))
 const edge=1-ramp(56,76,Math.hypot(x,z))
 if(id===9)return edge*(.34+ridge*6)*(.58+.33*Math.sin(x*.31+Math.sin(z*.22)+h)+.28*h)
 if(id===4||id===8)return edge*(1.1*h+ridge*(id===4?29:13)*h*h)
 return edge*ridge*(id===7?8:18)*h*h
}
function terrain(w){
 const steps=192,geo=new T.BufferGeometry(),v=[],indices=[]
 for(let j=0;j<=steps;j++)for(let i=0;i<=steps;i++){
  const x=(i/steps-.5)*156,z=(j/steps-.5)*156
  const p=w.side.clone().multiplyScalar(x).addScaledVector(w.forward,z)
  p.y=Math.sqrt(Math.max(0,w.r*w.r-x*x-z*z))+relief(w.id,x,z)-.07
  v.push(...p.toArray())
  if(i<steps&&j<steps){
   const a=j*(steps+1)+i,b=a+steps+1
   indices.push(a,b,a+1,b,b+1,a+1)
  }
 }
 geo.setAttribute('position',new T.Float32BufferAttribute(v,3));geo.setIndex(indices);geo.computeVertexNormals()
 return geo
}
// A six-sided crystal with a pointed end, one unit high.
function crystal(){
 const v=[],ring=(y,r)=>Array.from({length:6},(_,i)=>new T.Vector3(r*Math.cos(i*Math.PI/3),y,r*Math.sin(i*Math.PI/3)))
 const low=ring(-.5,.92),high=ring(.24,1),tip=new T.Vector3(.12,.5,-.08)
 for(let i=0;i<6;i++){
  const j=(i+1)%6
  for(const p of [low[i],high[i],low[j],low[j],high[i],high[j],high[i],tip,high[j]])v.push(...p.toArray())
 }
 const geo=new T.BufferGeometry()
 geo.setAttribute('position',new T.Float32BufferAttribute(v,3));geo.computeVertexNormals()
 return geo
}
// Shared corners, as the shader breaks every stone out of this ball anew.
function ball(){
 const geo=new T.IcosahedronGeometry(1,2)
 geo.deleteAttribute('uv');geo.deleteAttribute('normal')
 const shared=mergeVertices(geo);shared.computeVertexNormals()
 return shared
}
// Terrain farther away than this is left to the globe underneath.
export const sight=440
// paint(world, instanced) returns the material of a mesh.
export function populate(scene,paint,planes){
 const rnd=randomSource()
 for(const id of [3,4,7,8,9,12].filter(id=>order.includes(id))){
  const w=worlds[id],mesh=new T.Mesh(terrain(w),paint?.(w))
  mesh.position.copy(w.center);mesh.userData={near:sight,world:id,rises:true};scene.add(mesh)
 }
 for(const id of [2,5,8,10].filter(id=>order.includes(id))){
  const w=worlds[id],count=id===8?750:1700
  const geometry=id===8?crystal():ball()
  const mesh=new T.InstancedMesh(geometry,paint?.(w,true),count)
  const p=new T.Object3D(),axis=planes[id],u=new T.Vector3().crossVectors(axis,w.forward).normalize(),v=new T.Vector3().crossVectors(axis,u)
  for(let i=0;i<count;i++){
   if(id===8){
    const x=(6+rnd()*40)*(rnd()>.5?1:-1),z=rnd()*110-55
    const h=(1+rnd()**3*16)*Math.min(1,Math.abs(x)/14)
    p.position.copy(w.side).multiplyScalar(x).addScaledVector(w.forward,z)
    p.position.y=Math.sqrt(w.r*w.r-x*x-z*z)+h*.38
    p.rotation.set((rnd()-.5)*.49,rnd()*6,(rnd()-.5)*.46)
    p.scale.set(.24+.14*h,h,.24+.14*h)
   }else{
    const a=rnd()*Math.PI*2,r=w.r*(1.21+.89*rnd())
    p.position.copy(u).multiplyScalar(r*Math.sin(a)).addScaledVector(v,r*Math.cos(a)).addScaledVector(axis,(rnd()-.5)*(id===10?43:6))
    const s=.09+rnd()**6*(id===10?4.7:1.55)
    p.scale.set(s,s*(.42+.59*rnd()),s*.86);p.rotation.set(rnd()*6,rnd()*6,rnd()*6)
   }
   p.updateMatrix();mesh.setMatrixAt(i,p.matrix)
  }
  mesh.position.copy(w.center);mesh.userData={near:id===8?sight:0,world:id};scene.add(mesh)
 }
 // Dust is a physical field in the nursery, with perspective and depth testing.
 const pos=[]
 for(let i=0;i<5800;i++){
  const p=new T.Vector3(rnd()-.5,rnd()-.5,rnd()-.5).multiplyScalar(335)
  if(p.length()<164)pos.push(...p.toArray())
 }
 const geo=new T.BufferGeometry()
 geo.setAttribute('position',new T.Float32BufferAttribute(pos,3))
 const stars=new T.Points(geo,new T.PointsMaterial({color:0xffddaa,size:.24,depthWrite:false,transparent:true,blending:T.AdditiveBlending}))
 stars.position.copy(worlds[14].center);scene.add(stars)
}
