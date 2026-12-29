import {debris,silverCamera} from './silver.js'
import silverSource from './silver.glsl'
import * as T from 'three'
import {worlds,cameraAt,duration} from './track.js'
import {populate,ringPlanes,sight} from './geometry.js'
import fragment from './space.glsl'
import light from '../shaders/light.glsl'
import terrain from './terrain.glsl'

const colors={2:0xb89c73,3:0x443c41,4:0xd9f4ff,5:0xbcd3ec,7:0x995222,8:0x3cdafa,9:0xe26232,10:0x63544a,12:0x174c60,14:0xffae81}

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
 // Without float targets the maps are packed into eight bits.
 const packed=gl.extensions.has('EXT_color_buffer_float')?'':'#define COARSE\n'
 const space=mat(packed+'#define LAP '+duration+'.\n'+fragment.replace('//SILVER',silverSource).replace('//LIGHT',light))
 const ground=packed+terrain.replace('//LIGHT',light)
 populate(scene,(w,instanced)=>new T.ShaderMaterial({vertexShader:'#define VERTEX\n'+ground,fragmentShader:ground,
  defines:{KIND:w.id,BASE:w.r,FAR:sight+'.',...instanced&&{INSTANCED:1}},
  uniforms:{reliefs:U.reliefs,turbulence:U.turbulence,res:U.res,tier:U.tier,sun:{value:w.sun},center:{value:w.center},
   side:{value:w.side},forward:{value:w.forward},tint:{value:new T.Color(colors[w.id])}}}),planes)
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
  for(const mesh of scene.children)if(mesh.userData.near)mesh.visible=mesh.position.distanceTo(camera.position)<mesh.userData.near
  gl.autoClear=false
  try{gl.render(scene,camera)}finally{gl.autoClear=true}
 }
}
