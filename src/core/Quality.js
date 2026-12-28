export function resolution(width,height,tier,dpr,scale){
 const d=Math.min([1,1.5,2.25][tier],dpr*[.78,1,1.36][tier],Math.sqrt([1150000,2450000,5900000][tier]/(width*height)))
 return [width,height].map(n=>Math.max(2,2*Math.round(n*d*scale/2)))
}
export function adapt(scale,fps){
 return Math.max(.55,Math.min(1,scale+(fps<24?-.10:fps>51?.05:0)))
}
