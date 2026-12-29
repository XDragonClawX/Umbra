import {Vector3,PerspectiveCamera} from 'three'
import {worldNames,hiddenWorlds} from '../worlds/catalog.js'

// The track and all celestial positions use the same inertial reference frame.
export const order=[3,6,1,5,7,9,10,4,8,2,11,14,13,0,12].filter(id=>!hiddenWorlds.includes(id))
export const period=60, duration=order.length*period
// Fewer stations lie on a smaller orbit, so the way from one to the next stays the same.
const scale=order.length/15
export const radius=2430*scale
const tau=2*Math.PI, step=tau/order.length
export const voyage={name:'Alle Welten · 3D',duration,spatial:true,
 chapters:order.map((id,k)=>[k*period,id,worldNames[id],0,.25,1,0])}
const radial=a=>new Vector3(Math.cos(a),0,Math.sin(a))
const tangent=a=>new Vector3(-Math.sin(a),0,Math.cos(a))
const elevation=a=>scale*(164*Math.sin(3*a)+81*Math.sin(5*a))
const origin=a=>radial(a).multiplyScalar(radius).setY(elevation(a))
// Radius, horizontal offset, vertical offset below the orbital path.
const layout=[
 [29,132,7],[156,0,190],[113,-160,61],[134,0,136.5],[113,0,117],
 [117,182,45],[166,0,171],[130,0,134],[105,0,109],[124,0,128],
 [63,-85,41],[160,0,188],[141,0,144],[41,-127,42],[0,0,0]
]
export const worlds=worldNames.map((name,id)=>{
 // A body without a station has no size and is skipped by the shader.
 const k=order.indexOf(id),a=step*Math.max(0,k),side=radial(a),forward=tangent(a),anchor=origin(a)
 const [size,x,y]=layout[id],r=k<0?0:size
 const center=anchor.clone().addScaledVector(side,x);center.y-=y
 const sun=anchor.clone().addScaledVector(forward,342).addScaledVector(side,id===9?-80:52)
 sun.y+=id===12?4:48
 return {name,id,r,anchor,side,forward,center,sun}
})
// Slowing at periapsis leaves extra viewing time, without stopping at a waypoint.
export const eccentricity=.86
const angleAt=phase=>(phase-eccentricity*Math.sin(tau*phase)/tau)*step
export function position(t){
 const phase=t/period-.18
 const a=angleAt(phase)
 const h=Math.sin(Math.PI*phase)
 const p=origin(a)
 // Follow a level tangent over the landing corridor. The derivative vanishes
 // at both ends of each rise, even when crossing from the last world to the first.
 const k=Math.round(phase),delta=a-k*step
 const slope=scale*(492*Math.cos(3*k*step)+405*Math.cos(5*k*step))
 p.y+=33*h**4-delta*slope*(1-h*h)**3
 return p.addScaledVector(radial(a),3.7*Math.sin(2*tau*phase))
}
export function cameraAt(t,aspect=16/9,look=[0,0,1],cam=new PerspectiveCamera()){
 const phase=t/period-.18,a=angleAt(phase)
 const pos=position(t),fwd=tangent(a),right=radial(a)
 let yaw=-.13,pitch=-.12,bank=.047*Math.sin(tau*phase)
 for(let k=0;k<order.length;k++){
  const w=worlds[order[k]],v=w.center.clone().sub(pos)
  const d=phase-k-order.length*Math.round((phase-k)/order.length)
  const near=Math.exp(-((d/.265)**4))
  const approach=Math.exp(-(((d+.34)/.16)**4))
  const side=[0,2,5,10,13].includes(w.id)
  if(side){
   const angle=Math.sign(w.center.dot(w.side)-radius)*Math.atan2(Math.abs(v.dot(right)),v.dot(fwd))
   yaw+=near*(angle+.13)*.89
   pitch+=near*(Math.atan2(v.y,Math.hypot(v.x,v.z))+.12)*.85
   bank+=near*.14*Math.sign(angle)
  }else if(w.id!==14){
   // Track a point on the visible limb rather than aiming at the planet's core.
   const horizon=Math.atan2(v.y,Math.hypot(v.x,v.z))+Math.asin(Math.min(1,w.r/v.length()))
   pitch+=near*(horizon+.035)*.72
   pitch+=approach*(Math.max(-.55,horizon)+.04)*.55
  }
  if(w.id===0){
   bank+=near*(-.46-.9*(.5+.5*Math.sin(d*8.)));
   yaw+=near*(Math.atan2(Math.abs(v.dot(right)),v.dot(fwd))+.13)*.11
  }
  if(w.id===11)pitch-=1.05*near
  if(w.id===14)pitch+=.17*near
 }
 cam.position.copy(pos);cam.near=.48;cam.far=6400;cam.aspect=aspect
 cam.fov=(aspect<1?79:64)/look[2];cam.updateProjectionMatrix()
 // A single orientation is evaluated from absolute time, including on seeks.
 const direction=fwd.multiplyScalar(Math.cos(yaw)).addScaledVector(right,Math.sin(yaw))
 direction.y=Math.tan(Math.max(-1.32,Math.min(1.32,pitch)))
 cam.lookAt(pos.clone().add(direction));cam.rotateZ(bank);cam.rotateY(look[0]);cam.rotateX(look[1])
 cam.updateMatrixWorld()
 return cam
}
