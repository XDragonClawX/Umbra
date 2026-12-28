import * as T from "three"
export function tex(data,w,h,format,type,repeat=false){
 let t=new T.DataTexture(data,w,h,format,type);
 t.magFilter=t.minFilter=T.LinearFilter;
 if(repeat){t.wrapS=t.wrapT=T.RepeatWrapping;t.generateMipmaps=true;t.minFilter=T.LinearMipmapLinearFilter}
 t.needsUpdate=true;return t
}