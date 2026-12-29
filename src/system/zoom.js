// Movement of the menu camera between the whole system (amount 0) and a body (amount 1).
// Wheel and pinch steer it freely up to the point of no return, a click starts it at once.
export const commit=.5
const ease=t=>t*t*(3-2*t)
export function createZoom(arrive){
 let mode='rest',from=0,time=0,aim=0
 const zoom={
  focus:null,amount:0,
  get mode(){return mode},
  // Fly to a body. Calm skips the flight for people who prefer less motion.
  enter(body,calm=false){
   if(mode==='enter')return
   if(zoom.focus!==body){zoom.focus=body;zoom.amount=0}
   mode='enter';from=zoom.amount;time=calm?1:0
  },
  // Pull back from a body to the whole system.
  leave(body,amount=1,calm=false){
   zoom.focus=body;zoom.amount=calm||!body?0:amount;from=zoom.amount;time=0
   mode=zoom.amount?'leave':'rest';if(!zoom.amount)zoom.focus=null
  },
  steer(body,step){
   if(mode==='enter')return
   if(mode!=='steer'){if(step<=0)return;if(mode==='rest')zoom.focus=body;aim=zoom.amount;mode='steer'}
   aim=Math.max(0,Math.min(1,aim+step))
  },
  back(){if(mode==='enter'||mode==='steer')zoom.leave(zoom.focus,zoom.amount)},
  update(dt){
   if(mode==='enter'){
    time+=dt/2.6
    // The scene takes over while the camera is still moving.
    if(time>=.84){mode='rest';const body=zoom.focus;arrive(body);return}
    zoom.amount=from+(1-from)*ease(time)
   }else if(mode==='leave'){
    time+=dt/2.8
    if(time>=1){mode='rest';zoom.amount=0;zoom.focus=null}else zoom.amount=from*(1-ease(time))
   }else if(mode==='steer'){
    zoom.amount+=(aim-zoom.amount)*(1-Math.exp(-6*dt))
    if(aim>=commit&&zoom.amount>commit-.09)zoom.enter(zoom.focus)
    else if(!aim&&zoom.amount<.004){mode='rest';zoom.amount=0;zoom.focus=null}
   }
  }
 }
 return zoom
}
// The body under a point of the screen, otherwise the nearest one. Positions run from 0 to 1.
export function nearest(spots,x,y,aspect){
 let best=null,gap=Infinity
 for(const s of spots){
  if(!s.seen)continue
  const d=Math.hypot(s.x-x,(s.y-y)/aspect)-s.radius
  if(d<gap){gap=d;best=s}
 }
 return best&&{body:best.body,gap}
}
