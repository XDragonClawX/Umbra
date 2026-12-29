import {debris,silverCamera} from './silver.js'
import silverSource from './silver.glsl'
import * as T from 'three'
import {worlds,cameraAt} from './track.js'
import {populate,ringPlanes} from './geometry.js'
import fragment from './space.glsl'

export function createFlight(gl,U,mat,draw){
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(),planes=ringPlanes()
 const bodies=worlds.map(w=>new T.Vector4(...w.center.toArray(),w.r))
 const orientation=new T.Matrix3(),lens=new T.Vector2()
 Object.assign(U,{eye:{value:camera.position},orientation:{value:orientation},lens:{value:lens},
  bodies:{value:bodies},lights:{value:worlds.map(w=>w.sun)},planes:{value:planes},seconds:{value:0}})
 U.discNormal={value:worlds[0].forward}
 const fragments=new T.Group()
 scene.add(fragments)
 const animate=debris(fragments)
 U.silverEnabled={value:false}
 U.silverPhase={value:0}
 const space=mat(fragment.replace('//SILVER',silverSource))
 populate(scene,U.turbulence.value,planes)
 return (t,look,target,short=false,useSilver=false)=>{
  const aspect=target.width/target.height
  if(short)silverCamera(t,aspect,look,camera)
  else cameraAt(t,aspect,look,camera)
  fragments.visible=U.silverEnabled.value=short||useSilver
  if(fragments.visible)animate(t,short)
  U.silverPhase.value=short?2.5*Math.sin(t*Math.PI/4):5*Math.sin(t*Math.PI/15)
  orientation.setFromMatrix4(camera.matrixWorld)
  lens.set(aspect,1).multiplyScalar(2*Math.tan(camera.fov*Math.PI/360))
  U.seconds.value=short?790+Math.sin(t*Math.PI/4):t
  draw(space,target)
  gl.autoClear=false
  try{gl.render(scene,camera)}finally{gl.autoClear=true}
 }
}
