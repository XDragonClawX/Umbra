import {worldNames} from '../worlds/catalog.js'
import {phenomenonNames} from '../phenomena/catalog.js'

// The solar system of the main menu. The sun rests at the origin, the planets stand in a
// loose row on the disc of dust. Places and sizes are chosen for the picture, not to scale.
const at=(key,name,distance,angle,radius,goal,world,sky='Original',age=0)=>{
 const w=worldNames.indexOf(world),f=phenomenonNames.indexOf(sky)
 if(w<0||f<0)throw Error(world+' / '+sky)
 // goal is the name shown under the label, age the moment at which an event is joined.
 return {key,name,distance,angle,radius,goal,world:w,sky:f,age}
}
export const sunRadius=9.3
export const bodies=[
 at('sun','Sonne',0,0,sunRadius,'Schwarzes Loch','Deep Space'),
 at('mercury','Merkur',17.4,.404,.50,'Solar Prominence','Deep Space','Solar Prominence',12),
 at('venus','Venus',19.6,.311,.74,'Total Eclipse','Deep Space','Total Eclipse',26),
 at('earth','Erde',22,.210,.84,'Last Horizon','Last Horizon','Aurora Veil',12),
 at('mars','Mars',24.4,.127,.62,'Comet','Deep Space','Comet',6),
 at('jupiter','Jupiter',33.5,.246,2.55,'Planetary Collision','Deep Space','Planetary Collision',14),
 at('saturn','Saturn',41.2,.040,1.86,'Rings of Eternity','Rings of Eternity'),
 at('uranus','Uranus',49.7,-.092,1.26,'Rings of Uranus','Rings of Uranus'),
 at('neptune','Neptun',54.9,-.118,1.11,'The Void','The Void'),
 at('galaxy','Milchstraße',Infinity,0,0,'Stellar Nursery','Stellar Nursery','Cosmic Web',20)
]
export const planets=bodies.slice(1,9)
// The disc of dust lies below the planets and catches their shadows.
export const plane=-1.1
export const belt=[27.2,30.2]
// Where the light that casts the shadows seems to come from: the upper far side of the sun.
export const lamp=[2,9.5,-12]
// The planets sway around their place in the row instead of leaving it. Enlarged ones rest
// higher, so that none sinks into the dust.
export function place(body,t,out,size=1){
 if(!body.distance)return out.set(0,0,0)
 const k=body.distance,a=body.angle+.018*Math.sin(t*2.1/k+k*1.7)
 return out.set(k*Math.cos(a),plane+1.05*body.radius*size,k*Math.sin(a))
}
