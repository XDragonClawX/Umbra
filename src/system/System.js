import * as T from 'three'
import {bodies,planets,place,plane,lamp,sunRadius} from './bodies.js'
import {systemCamera,enlarge,galaxySpot,spread} from './camera.js'
import {rocks,boulders} from './rocks.js'
import blur from './blur.glsl'
import source from './system.glsl'
import light from '../shaders/light.glsl'
import spaceTools from '../shaders/space.glsl'

export function createSystem(gl,U,mat,draw){
 const camera=new T.PerspectiveCamera(),scene=new T.Scene(),point=new T.Vector3(),side=new T.Vector3(),ground=new T.Color()
 Object.assign(U,{sysEye:{value:camera.position},sysView:{value:new T.Matrix3()},sysLens:{value:new T.Vector2()},
  sysTime:{value:0},sysBand:{value:new T.Vector2()},
  sysBodies:{value:planets.map(()=>new T.Vector4())}})
 const packed=gl.extensions.has('EXT_color_buffer_float')?'':'#define COARSE\n'
 const number=v=>v.toFixed(4),places=`const vec3 LAMP=vec3(${lamp.map(number)});const float SUN=${number(sunRadius)},PLANE=${number(plane)},SPREAD=${number(spread)};`
 const space=mat(packed+source.replace('//PLACES',places).replace('//SPACE',spaceTools).replace('//LIGHT',light))
 // The closest rocks lie out of focus: drawn small on their own and laid over the picture.
 const soft=new T.WebGLRenderTarget(1,1,{type:gl.extensions.has('EXT_color_buffer_float')?T.HalfFloatType:T.UnsignedByteType})
 U.sysSoft={value:soft.texture};U.sysFade={value:1}
 const lay=Object.assign(mat(blur),{transparent:true,depthTest:false,depthWrite:false,blending:T.CustomBlending,blendSrc:T.OneFactor,blendDst:T.OneMinusSrcAlphaFactor})
 const {sharp,close}=boulders(U),front=new T.Scene();scene.add(sharp);front.add(close)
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
   U.sysTime.value=time;U.sysBand.value.set(...galaxySpot(aspect))
   U.sysView.value.setFromMatrix4(camera.matrixWorld)
   U.sysLens.value.set(aspect,1).multiplyScalar(2*Math.tan(camera.fov*Math.PI/360))
   planets.forEach((p,i)=>{place(p,time,point,big);U.sysBodies.value[i].set(point.x,point.y,point.z,p.radius*big)})
   side.setFromMatrixColumn(camera.matrixWorld,0)
   for(const spot of this.spots){
    const b=spot.body
    if(b.key==='galaxy'){
     const [x,y]=galaxySpot(aspect),k=amount&&focus===b?1-amount:1
     spot.x=.5+.5*x*k;spot.y=.5-.5*y*aspect*k;spot.radius=.05;spot.seen=true;continue
    }
    place(b,time,point,big);const r=b.radius*(b.distance?big:1)
    const edge=point.clone().addScaledVector(side,r).project(camera);point.project(camera)
    spot.x=.5+.5*point.x;spot.y=.5-.5*point.y;spot.radius=.5*Math.abs(edge.x-point.x);spot.seen=point.z<1
   }
   for(const m of [...sharp.children,...close.children])m.rotation.y=m.userData.from+m.userData.turn*time
   draw(space,target)
   gl.autoClear=false
   try{gl.render(scene,camera)}finally{gl.autoClear=true}
   U.sysFade.value=1-Math.min(1,Math.max(0,amount*2.2-.1))
   if(U.sysFade.value>0){
    const w=target.width>>1,h=target.height>>1,alpha=gl.getClearAlpha();gl.getClearColor(ground)
    if(soft.width!==w||soft.height!==h)soft.setSize(w,h)
    gl.setRenderTarget(soft);gl.setClearColor(0,0);gl.render(front,camera);gl.setClearColor(ground,alpha)
    gl.autoClear=false;try{draw(lay,target)}finally{gl.autoClear=true}
   }
   return camera
  }
 }
}
