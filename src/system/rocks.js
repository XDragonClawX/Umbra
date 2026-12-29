import * as T from 'three'
import {belt,plane} from './bodies.js'

// Rocks of the belt and a few larger ones that drift through the foreground. Each one keeps
// its own orbit, the vertex shader moves it from the time alone.
const vertex=`
attribute vec4 orbit,shape;
uniform float sysTime;
varying vec3 P,N,Q;varying float tint;
mat3 spin(vec3 a,float w){
 a=normalize(a);float c=cos(w),s=sin(w);
 return mat3(c)+(1.-c)*outerProduct(a,a)+s*mat3(0.,a.z,-a.y,-a.z,0.,a.x,a.y,-a.x,0.);
}
void main(){
 float a=orbit.y+sysTime*1.1*pow(orbit.x,-1.5)*shape.w;
 mat3 turn=spin(shape.xyz-.5,sysTime*(.08+.3*shape.x)+20.*shape.y);
 // Uneven lumps: the corners of the ball are pushed in and out along slow waves.
 vec3 v=position*(1.+.30*sin(dot(position,shape.zxy*5.+1.5)+9.*shape.x)+.17*sin(dot(position.yzx,shape.xyz*9.)+7.*shape.z));
 v*=vec3(1.,.62+.3*shape.y,.8);
 Q=v+shape.xyz*9.;N=turn*normalize(v);tint=shape.z;
 P=vec3(orbit.x*cos(a),orbit.z,orbit.x*sin(a))+turn*v*orbit.w;
 gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
}`
const fragment=`
uniform highp sampler3D turbulence;
varying vec3 P,N,Q;varying float tint;
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
void main(){
 vec3 m=normalize(N),L=normalize(-P),V=normalize(cameraPosition-P);
 float far=length(P),grain=n(Q*6.)*.6+n(Q*17.)*.4;
 m=normalize(m+.9*(vec3(n(Q*7.),n(Q*7.+31.),n(Q*7.+67.))-.5));
 float day=max(0.,dot(m,L)),rim=pow(1.-max(0.,dot(m,V)),3.)*smoothstep(-.4,.5,dot(m,L));
 vec3 stone=mix(vec3(.34,.22,.14),vec3(.60,.46,.33),tint)*(.45+grain);
 vec3 sun=mix(vec3(1.,.62,.30),vec3(1.,.83,.66),smoothstep(12.,48.,far))*(.55+34./(far+6.));
 gl_FragColor=vec4(stone*(sun*(day+.45*rim+.16*max(0.,dot(m,V)))+vec3(.010,.013,.022)),1.);
}`
export function rocks(U,tier){
 let seed=4171
 const random=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296
 const near=64,count=[2600,5200,8200][tier]+near,orbit=new Float32Array(count*4),shape=new Float32Array(count*4)
 for(let i=0;i<count;i++){
  const big=i<near,spread=random()+random()+random()-1.5
  const r=big?31+44*random():(belt[0]+belt[1])/2+spread*(belt[1]-belt[0])*.74
  const size=big?.07+.34*random()**3:.030+.15*random()**7
  orbit.set([r,2*Math.PI*random(),plane+(big?-1.5+5*(random()-.5):(random()-.5)*.62),size],i*4)
  shape.set([random(),random(),random(),big?1.6+random():1],i*4)
 }
 const ball=new T.IcosahedronGeometry(1,1),geometry=new T.InstancedBufferGeometry()
 geometry.setAttribute('position',ball.getAttribute('position'))
 geometry.setAttribute('orbit',new T.InstancedBufferAttribute(orbit,4))
 geometry.setAttribute('shape',new T.InstancedBufferAttribute(shape,4))
 const mesh=new T.Mesh(geometry,new T.ShaderMaterial({uniforms:{sysTime:U.sysTime,turbulence:U.turbulence},vertexShader:vertex,fragmentShader:fragment}))
 mesh.frustumCulled=false
 return mesh
}
