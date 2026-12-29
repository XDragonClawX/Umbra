import * as T from 'three'
import {bodies,planets,place} from './bodies.js'
import {systemCamera,enlarge,bandHeight,galaxySpot,spread} from './camera.js'
import {rocks} from './rocks.js'
import source from './system.glsl'
import light from '../shaders/light.glsl'

export function createSystem(gl,U,mat,draw){
 const camera=new T.PerspectiveCamera(),scene=new T.Scene(),point=new T.Vector3(),side=new T.Vector3()
 Object.assign(U,{sysEye:{value:camera.position},sysView:{value:new T.Matrix3()},sysLens:{value:new T.Vector2()},
  sysTime:{value:0},sysClear:{value:0},sysBand:{value:.4},
  sysBodies:{value:planets.map(()=>new T.Vector4())}})
 const packed=gl.extensions.has('EXT_color_buffer_float')?'':'#define COARSE\n'
 const space=mat(packed+source.replace('//LIGHT',light))
 let stones=null,made=-1
 return {
  material:space,
  // Positions on screen for the labels: x and y from 0 to 1, radius as a share of the width.
  spots:bodies.map(body=>({body,x:0,y:0,radius:0,seen:false})),
  render(target,{time,focus,amount,sway,tier}){
   const aspect=target.width/target.height,big=enlarge(aspect)
   if(made!==tier){
    if(stones){scene.remove(stones);stones.geometry.dispose();stones.material.dispose()}
    scene.add(stones=rocks(U,tier));made=tier
   }
   systemCamera(time,aspect,focus,amount,sway,camera)
   U.sysTime.value=time;U.sysClear.value=focus&&focus.distance?amount:0;U.sysBand.value=bandHeight(aspect)
   U.sysView.value.setFromMatrix4(camera.matrixWorld)
   U.sysLens.value.set(aspect,1).multiplyScalar(2*Math.tan(camera.fov*Math.PI/360))
   planets.forEach((p,i)=>{place(p,time,point);U.sysBodies.value[i].set(point.x,point.y,point.z,p.radius*big)})
   side.setFromMatrixColumn(camera.matrixWorld,0)
   for(const spot of this.spots){
    const b=spot.body
    if(b.key==='galaxy'){
     const [x,y]=galaxySpot(aspect),k=amount&&focus===b?1-amount:1
     spot.x=.5+.5*x*k;spot.y=.5-.5*y*aspect*k;spot.radius=.05;spot.seen=true;continue
    }
    place(b,time,point);const r=b.radius*(b.distance?big:1)
    const edge=point.clone().addScaledVector(side,r).project(camera);point.project(camera)
    spot.x=.5+.5*point.x;spot.y=.5-.5*point.y;spot.radius=.5*Math.abs(edge.x-point.x);spot.seen=point.z<1
   }
   draw(space,target)
   gl.autoClear=false
   try{gl.render(scene,camera)}finally{gl.autoClear=true}
   return camera
  }
 }
}
