import * as T from 'three'
import source from '../worlds/relief.glsl'

// Displacement maps shared by the landscapes and the terrain of the flight.
// Red holds the height, green and blue the slope, alpha the openness to the sky.
export const reliefCount=8
export function createReliefs(gl,U,mat,draw){
 const float=gl.extensions.has('EXT_color_buffer_float'),coarse=float?'':'#define COARSE\n'
 const target=new T.WebGLArrayRenderTarget(1,1,reliefCount,{depthBuffer:false,type:float?T.HalfFloatType:T.UnsignedByteType,minFilter:T.LinearMipmapLinearFilter})
 const map=target.texture
 map.wrapS=map.wrapT=T.RepeatWrapping;map.magFilter=T.LinearFilter
 U.reliefs={value:map};U.heights={value:null}
 const slope=mat(coarse+source)
 const rise=Array.from({length:reliefCount},(_,i)=>mat('#define HEIGHT\n#define LAYER '+i+'\n'+coarse+source))
 let size=0
 return {
  materials:[slope,...rise],
  // Call before the first landscape. Repeats only when a higher quality needs finer maps.
  shape(tier){
   const wanted=tier?1024:512
   if(size>=wanted)return
   size=wanted
   const heights=new T.WebGLRenderTarget(size,size,{depthBuffer:false,type:float?T.FloatType:T.UnsignedByteType,format:float?T.RedFormat:T.RGBAFormat,minFilter:T.NearestFilter,magFilter:T.NearestFilter})
   target.setSize(size,size,reliefCount)
   U.heights.value=heights.texture
   rise.forEach((m,i)=>{
    // Mipmaps cover all layers, so they are built after the last one.
    map.generateMipmaps=i===reliefCount-1
    draw(m,heights);draw(slope,target,i)
   })
   U.heights.value=null;heights.dispose()
  }
 }
}
