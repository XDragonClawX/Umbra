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
 const space=mat(fragment)
 populate(scene,U.turbulence.value,planes)
 return (t,look,target)=>{
  const aspect=target.width/target.height
  cameraAt(t,aspect,look,camera)
  orientation.setFromMatrix4(camera.matrixWorld)
  lens.set(aspect,1).multiplyScalar(2*Math.tan(camera.fov*Math.PI/360))
  U.seconds.value=t
  draw(space,target)
  gl.autoClear=false
  try{gl.render(scene,camera)}finally{gl.autoClear=true}
 }
}
