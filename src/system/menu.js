import {bodies} from './bodies.js'
import {createZoom,nearest} from './zoom.js'

// Labels, pointer, wheel, touch and keyboard for the solar system on the start page.
export function createMenu({spots,visit}){
 const $=s=>document.querySelector(s),home=$('#home'),list=$('#bodies'),caption=$('#heading')
 const calm=()=>matchMedia('(prefers-reduced-motion:reduce)').matches
 const sway=[0,0],lean=[0,0],touches=new Map()
 let hovered=null,pinch=0,pressed=null
 const zoom=createZoom(body=>visit(body))
 const fly=body=>{point(body);zoom.enter(body,calm())}
 const buttons=bodies.map((body,i)=>{
  const b=document.createElement('button'),name=document.createElement('b'),goal=document.createElement('span')
  b.dataset.body=body.key;name.textContent=body.name;goal.textContent=body.goal
  b.append(name,goal);b.className=i%2?'above':'below'
  b.onclick=()=>fly(body);b.onfocus=()=>point(body);b.onblur=()=>point(null)
  list.append(b);return b
 })
 function point(body){
  if(hovered===body)return
  hovered=body;buttons.forEach((b,i)=>b.classList.toggle('hot',bodies[i]===body))
  home.style.cursor=body?'pointer':''
 }
 const own=e=>!e.target.closest('.hero,.launch,.utilities')
 const at=e=>{const r=$('canvas').getBoundingClientRect();return nearest(spots,(e.clientX-r.left)/r.width,(e.clientY-r.top)/r.height,r.width/r.height)}
 // Fingers need more room than a mouse.
 const reach=e=>(e.pointerType==='touch'?30:16)/innerWidth
 const spread=()=>{const [a,b]=[...touches.values()];return Math.hypot(a.x-b.x,a.y-b.y)}
 home.addEventListener('pointerdown',e=>{
  if(!own(e))return
  touches.set(e.pointerId,{x:e.clientX,y:e.clientY})
  pressed=touches.size===1?{x:e.clientX,y:e.clientY}:null
  if(touches.size===2)pinch=spread()
 })
 home.addEventListener('pointermove',e=>{
  lean[0]=e.clientX/innerWidth*2-1;lean[1]=e.clientY/innerHeight*2-1
  if(touches.has(e.pointerId))touches.set(e.pointerId,{x:e.clientX,y:e.clientY})
  if(touches.size===2){
   const now=spread(),[a,b]=[...touches.values()]
   const middle=at({clientX:(a.x+b.x)/2,clientY:(a.y+b.y)/2})
   if(middle&&pinch>0)zoom.steer(middle.body,.62*Math.log(now/pinch))
   pinch=now;return
  }
  if(zoom.mode!=='rest')return
  const near=own(e)&&at(e)
  point(near&&near.gap<reach(e)?near.body:null)
 })
 const release=e=>{
  const tap=pressed&&touches.has(e.pointerId)&&e.type==='pointerup'&&Math.hypot(e.clientX-pressed.x,e.clientY-pressed.y)<9
  touches.delete(e.pointerId);if(!touches.size)pressed=null
  if(!tap||e.button)return
  const near=at(e)
  if(near&&near.gap<reach(e)&&zoom.mode!=='enter')fly(near.body)
 }
 home.addEventListener('pointerup',release);home.addEventListener('pointercancel',release)
 home.addEventListener('wheel',e=>{
  if(!own(e))return
  e.preventDefault()
  const near=at(e),lines=e.deltaMode===1?33:1
  if(near){if(zoom.mode==='rest'&&e.deltaY<0)point(near.body);zoom.steer(near.body,Math.max(-.16,Math.min(.16,-e.deltaY*lines*.0011)))}
 },{passive:false})
 return {
  zoom,sway,
  get hovered(){return hovered},
  // Left and right walk along the row, from the sun outwards.
  key(e){
   const step={ArrowRight:1,ArrowDown:1,ArrowLeft:-1,ArrowUp:-1}[e.key]
   if(!step||e.target.closest('select'))return
   e.preventDefault()
   const now=buttons.indexOf(document.activeElement)
   buttons[now<0?step>0?0:buttons.length-1:(now+step+buttons.length)%buttons.length].focus()
  },
  update(dt,width,height){
   zoom.update(dt)
   for(const i of [0,1])sway[i]+=((calm()?0:lean[i])-sway[i])*(1-Math.exp(-2.2*dt))
   const far=zoom.mode==='leave'||!zoom.focus?1-Math.min(1,zoom.amount*4):Math.max(0,1-zoom.amount*7)
   home.style.setProperty('--near',far.toFixed(3))
   home.classList.toggle('flying',zoom.mode==='enter'||zoom.amount>.16)
   const text=zoom.focus&&zoom.mode!=='leave'?zoom.focus.name+' · '+zoom.focus.goal:''
   if(caption.textContent!==text)caption.textContent=text
   spots.forEach((s,i)=>{
    const b=buttons[i],r=s.radius*width
    b.style.transform=`translate(${(s.x*width).toFixed(1)}px,${(s.y*height).toFixed(1)}px)`
    // Names stay inside the picture where a body is cut by its edge.
    const edge=s.body.distance?30:54,x=s.x*width
    b.style.setProperty('--in',(Math.max(edge,Math.min(width-edge,x))-x).toFixed(1)+'px')
    b.style.setProperty('--low',Math.min(r,height-135-s.y*height).toFixed(1)+'px')
    b.style.setProperty('--r',Math.min(r,width).toFixed(1)+'px')
   })
  }
 }
}
