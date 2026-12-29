import {worldNames} from '../worlds/catalog.js'
import {phenomenonNames} from '../phenomena/catalog.js'

// The solar system of the main menu. The sun rests at the origin, the planets stand in a row
// along x. Distances and sizes are chosen for the picture, not to scale.
const at=(key,name,distance,radius,goal,world,sky='Original',age=0)=>{
 const w=worldNames.indexOf(world),f=phenomenonNames.indexOf(sky)
 if(w<0||f<0)throw Error(world+' / '+sky)
 // goal is the name shown under the label, age the moment at which an event is joined.
 return {key,name,distance,radius,goal,world:w,sky:f,age}
}
export const sunRadius=8
export const bodies=[
 at('sun','Sonne',0,sunRadius,'Schwarzes Loch','Deep Space'),
 at('mercury','Merkur',11.6,.52,'Solar Prominence','Deep Space','Solar Prominence',12),
 at('venus','Venus',15.4,.86,'Total Eclipse','Deep Space','Total Eclipse',26),
 at('earth','Erde',19.9,.98,'Last Horizon','Last Horizon','Aurora Veil',12),
 at('mars','Mars',24.2,.72,'Comet','Deep Space','Comet',6),
 at('jupiter','Jupiter',34.4,2.25,'Planetary Collision','Deep Space','Planetary Collision',14),
 at('saturn','Saturn',40.6,1.55,'Rings of Eternity','Rings of Eternity'),
 at('uranus','Uranus',45.8,1.12,'Rings of Uranus','Rings of Uranus'),
 at('neptune','Neptun',49.9,1.02,'The Void','The Void'),
 at('galaxy','Milchstraße',Infinity,0,'Stellar Nursery','Stellar Nursery','Cosmic Web',20)
]
export const planets=bodies.slice(1,9)
// Dust, orbits and rocks lie slightly below the row, so no planet cuts through them.
export const plane=-.6
export const belt=[27,30.4]
// The planets sway around their place in the row instead of leaving it.
export function place(body,t,out){
 if(!body.distance)return out.set(0,0,0)
 const k=body.distance,a=.045*Math.sin(t*2.1/k+k*1.7)
 return out.set(k*Math.cos(a),0,k*Math.sin(a))
}
