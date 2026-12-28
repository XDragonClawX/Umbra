import {itinerary as classic} from './classic.js'
import {worldNames} from '../worlds/catalog.js'
import {phenomenonNames} from '../phenomena/catalog.js'
export const JOURNEY=7, ASCENSION=8, ABYSS=9, FREE=6
// [start in seconds, world, chapter title, sky, tilt, zoom, camera height]
const chapter=(start,world,title,sky='Original',tilt=.25,zoom=.85,height=.1)=>{
 const w=worldNames.indexOf(world),f=phenomenonNames.indexOf(sky)
 if(w<0||f<0)throw Error(world+' / '+sky)
 return [start,w,title,f,tilt,zoom,height]
}
const c=chapter
export const programs={
 beyond:{name:'Beyond Infinity',duration:1200,chapters:[
 c(0,'Silent Shore','Awakening','Solar Prominence',.17,.77,.1),
 c(120,'Sea of Clouds','Above the Clouds','Solar Prominence',.4,.95,.18),
 c(240,'Last Horizon','Leaving Home','Total Eclipse',.82,.74,.04),
 c(360,'Rings of Uranus','Frozen Giants','Original',.31,.8,.06),
 c(480,'Stellar Nursery','Birth of Stars','Cosmic Web',.54,1.05,0),
 c(600,'Silent Shore','The Last Light','Supernova'),
 c(720,'Deep Space','Beyond Space','Wormhole',.38,1.1,0),
 c(840,'Deep Space','The Abyss','Original',.24,.78,0),
 c(960,'Deep Space','Event Horizon','Original',.09,2.25,0),
 c(1080,'Stellar Nursery','Rebirth','Solar Prominence',.53,.81,.1),
 c(1170,'Silent Shore','Home','Solar Prominence',.17,.77,.1)]},
 calm:{name:'Celestial Dreams',duration:1800,chapters:[
 c(0,'Eventide','Leuchtende Küste','Aurora Veil'),c(300,'Crystal Abyss','Kristallgarten','Celestial Falls'),
 c(600,'Sea of Clouds','Über den Wolken','Total Eclipse'),c(900,"Titan's Silence",'Methanseen','Rogue Planet'),
 c(1200,'Stellar Nursery','Sternenstaub','Cosmic Web'),c(1500,'Eventide','Gezeiten','Aurora Veil')]},
 star:{name:'The Life of a Star',duration:600,chapters:[
 c(0,'Stellar Nursery','Molekülwolke','Cosmic Web'),c(120,'Deep Space','Zündung','Solar Prominence'),
 c(300,'The Red Expanse','Roter Riese','Solar Prominence',.15,1.72),c(480,'Silent Shore','Kollaps','Supernova'),
 c(550,'Deep Space','Neutronenstern','Pulsar')]},
 end:{name:'The End of Everything',duration:900,chapters:[
 c(0,'Broken Moon','Die Kollision','Planetary Collision'),c(180,"Neptune's Eye",'Sturmfront','Magnetar'),
 c(360,'Last Horizon','Letztes Licht','Gamma Ray Burst'),c(540,'Deep Space','Verschmelzung','Black Hole Merger'),
 c(720,'The Void','Dunkelheit','Rogue Planet')]},
 classic:{name:'Classic',duration:900,chapters:classic.map(row=>[...row,0])}
}
export function generate(seed){
 let x=seed>>>0
 const random=n=>Math.floor(((x=(Math.imul(x,1664525)+1013904223)>>>0)/4294967296)*n)
 const chapters=[],visible=phenomenonNames.map((_,i)=>i).filter(i=>![3,5].includes(i))
 let w=random(worldNames.length)
 for(let i=0;i<24;i++){
  w=(w+1+random(worldNames.length-1))%worldNames.length
  chapters.push([90*i,w,worldNames[w],visible[random(visible.length)],.15+random(60)/100,.7+random(50)/100,.09])
 }
 return {name:'Infinity · freie Folge',duration:2160,chapters}
}
export function pose(program,t,base){
 const rows=program.chapters,k=rows.findLastIndex(row=>row[0]<=t)
 const a=rows[k],b=rows[k+1]||[program.duration,...rows[0].slice(1)]
 const u=(t-a[0])/(b[0]-a[0]),s=u*u*(3-2*u),v=i=>a[i]+s*(b[i]-a[i])
 const r=2*Math.PI*t/program.duration
 return [v(4)+.022*Math.sin(9*r),v(5),.074*Math.sin(5*r),.045*Math.sin(4*r),v(6),base+2*r-.33*Math.sin(3*r)]
}
