import {bodies} from './bodies.js'

// The solar system as a small row in every scene, to fly on without the way back to the menu.
export function createStrip(visit){
 const row=document.querySelector('#orbit')
 const buttons=bodies.map((body,i)=>{
  const b=document.createElement('button'),globe=document.createElement('i'),name=document.createElement('span')
  b.dataset.orbit=body.key;b.title=body.name+' · '+body.goal;b.tabIndex=i?-1:0
  b.setAttribute('aria-label',body.name+', '+body.goal)
  name.textContent=body.name;b.append(globe,name)
  b.onclick=()=>visit(body);b.onfocus=()=>buttons.forEach(o=>o.tabIndex=o===b?0:-1)
  row.append(b);return b
 })
 // One stop for the tab key, the arrows walk along the row.
 row.onkeydown=e=>{
  const step={ArrowRight:1,ArrowLeft:-1}[e.key]
  if(!step)return
  e.preventDefault();e.stopPropagation()
  buttons[(buttons.indexOf(document.activeElement)+step+buttons.length)%buttons.length].focus()
 }
 let shown=null
 // Marks the body whose scene is on screen, or none during a journey.
 return {mark(world,sky){
  const now=bodies.find(b=>b.world===world&&b.sky===sky)||null
  if(now===shown)return
  shown=now;buttons.forEach((b,i)=>bodies[i]===now?b.setAttribute('aria-current','true'):b.removeAttribute('aria-current'))
 }}
}
