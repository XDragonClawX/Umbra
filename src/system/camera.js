import {Vector3,PerspectiveCamera} from 'three'
import {place} from './bodies.js'

// The picture spans the same width of space in every format: from the sun, cut by the left
// edge, to Neptune.
export const width=57.5, distance=100, spread=width/2/distance
const center=new Vector3(23.6,0,0),up=new Vector3(0,1,0)
const direction=(azimuth,height,out)=>out.set(Math.sin(azimuth)*Math.cos(height),Math.sin(height),Math.cos(azimuth)*Math.cos(height))
const rest=[0,.31]
// Small planets would be lost on a phone held upright.
export const enlarge=aspect=>aspect<1?1.35:1
// Where the band of the Milky Way crosses the middle, in half widths above it.
export const bandHeight=aspect=>Math.min(1.12,.30+.62*Math.max(0,1/aspect-.5))
export const galaxySpot=aspect=>aspect<1?[.5,bandHeight(aspect)-.22]:[.17,bandHeight(aspect)-.03]

const body=new Vector3(),target=new Vector3(),way=new Vector3(),home=new Vector3(),right=new Vector3(),above=new Vector3()
// amount 0 shows the whole system, 1 stands before the focused body. Distance shrinks
// geometrically and the view turns so that the body moves evenly towards the middle.
export function systemCamera(t,aspect,focus,amount,sway=[0,0],cam=new PerspectiveCamera()){
 const s=Math.max(0,Math.min(1,amount)),turn=s*s*(3-2*s),free=1-turn
 const az=rest[0]+free*(.022*Math.sin(t*.11)+.05*sway[0]),el=rest[1]+free*(.010*Math.sin(t*.083+1)+.035*sway[1])
 const narrow=Math.min(spread,spread/aspect)
 let lens=spread,d=distance
 target.copy(center);target.y+=aspect<1?1.5:-.9
 direction(az,el,way)
 if(focus&&focus.key!=='galaxy'){
  place(focus,t,body)
  const r=focus.radius*(focus.distance?enlarge(aspect):1),fill=focus.distance?focus.key==='saturn'?.42:.66:1.5
  const near=r/(fill*narrow)
  d=distance**(1-s)*near**s
  target.lerp(body,(distance-d)/(distance-near))
  // Planets are seen from their sunlit side.
  if(focus.distance)direction(az-.27*turn,el+(focus.key==='saturn'?.02:-.17)*turn,way)
 }
 cam.position.copy(target).addScaledVector(way,d)
 if(focus?.key==='galaxy'){
  // The Milky Way is out of reach, so the lens grows longer instead.
  lens=spread*.30**s
  right.crossVectors(up,way).normalize();above.crossVectors(way,right)
  const [x,y]=galaxySpot(aspect),k=turn*spread
  home.copy(way).negate().addScaledVector(right,x*k).addScaledVector(above,y*k)
  target.copy(cam.position).addScaledVector(home,d)
 }
 cam.near=.2;cam.far=900;cam.aspect=aspect
 cam.fov=2*Math.atan(lens/aspect)*180/Math.PI
 cam.up.copy(up);cam.lookAt(target);cam.updateProjectionMatrix();cam.updateMatrixWorld()
 return cam
}
