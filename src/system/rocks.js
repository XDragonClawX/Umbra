import * as T from 'three'
import {belt,plane,lamp} from './bodies.js'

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
 vec3 v=position*(1.+.20*sin(dot(position,shape.zxy*5.+1.5)+9.*shape.x)+.13*sin(dot(position.yzx,shape.xyz*9.)+7.*shape.z));
 v*=vec3(1.,.62+.3*shape.y,.8);
 Q=v+shape.xyz*9.;N=turn*normalize(v);tint=shape.z;
 P=vec3(orbit.x*cos(a),orbit.z,orbit.x*sin(a))+turn*v*orbit.w;
 gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
}`
const fragment=`
const vec3 LAMP=vec3(${lamp.map(v=>v.toFixed(2))});
uniform highp sampler3D turbulence;
varying vec3 P,N,Q;varying float tint;
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
void main(){
 vec3 m=normalize(N),V=normalize(cameraPosition-P),L=normalize(normalize(LAMP-P)+.75*V+vec3(-.25,.45,0.));
 float far=length(P),grain=n(Q*6.)*.6+n(Q*17.)*.4;
 m=normalize(m+.7*(vec3(n(Q*7.),n(Q*7.+31.),n(Q*7.+67.))-.5));
 float day=max(0.,dot(m,L)),rim=pow(1.-max(0.,dot(m,V)),3.)*smoothstep(-.4,.5,dot(m,L));
 vec3 stone=mix(vec3(.15,.085,.045),vec3(.46,.30,.17),tint)*(.45+grain);
 vec3 sun=mix(vec3(1.,.62,.30),vec3(1.,.83,.66),smoothstep(12.,48.,far))*(.55+34./(far+6.));
 gl_FragColor=vec4(stone*(sun*(day+.30*rim)+vec3(.010,.008,.007)),1.);
}`
export function rocks(U,tier){
 let seed=4171
 const random=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296
 const near=260,count=[3200,6000,9000][tier]+near,orbit=new Float32Array(count*4),shape=new Float32Array(count*4)
 for(let i=0;i<count;i++){
  const big=i<near,spread=random()+random()+random()-1.5
  const r=big?37+28*random():(belt[0]+belt[1])/2+spread*(belt[1]-belt[0])*.62
  const size=big?.022+.15*random()**6:.018+.21*random()**8
  orbit.set([r,big?-.35+1.75*random():2*Math.PI*random(),plane+(big?.15+1.2*random():.05+.5*random()**2),size],i*4)
  shape.set([random(),random(),random(),big?.12:1],i*4)
 }
 const ball=new T.IcosahedronGeometry(1,tier?2:1),geometry=new T.InstancedBufferGeometry()
 geometry.setAttribute('position',ball.getAttribute('position'))
 geometry.setAttribute('orbit',new T.InstancedBufferAttribute(orbit,4))
 geometry.setAttribute('shape',new T.InstancedBufferAttribute(shape,4))
 const mesh=new T.Mesh(geometry,new T.ShaderMaterial({uniforms:{sysTime:U.sysTime,turbulence:U.turbulence},vertexShader:vertex,fragmentShader:fragment}))
 mesh.frustumCulled=false
 return mesh
}

// Boulders in the foreground, each with a place of its own: x, y, z, size and shape.
const lying=[[27.44,.75,39.32,1.6,1],[43.12,.4,24.29,1.02,2],[38.78,-.1,31.11,.52,3],[30.51,-.5,31.3,.44,4],[22.7,-.5,36.75,.38,5],[45.85,.1,24.87,.64,6],[23.12,-.7,17.11,.46,7],[35.66,-.6,30.66,.27,8],[41.95,-.5,26.12,.38,9],[16.77,-.5,36.79,.38,10],[24.16,-.5,36.02,.26,11]]
const looming=[[33.3,2.05,44.6,1.95,12],[37.55,4.3,48.1,2.45,15]]
const stoneVertex=`
varying vec3 P,N,Q;
void main(){Q=position;N=mat3(modelMatrix)*normal;vec4 w=modelMatrix*vec4(position,1.);P=w.xyz;gl_Position=projectionMatrix*viewMatrix*w;}`
const stoneFragment=`
const vec3 L=vec3(-.770,.630,-.100);
uniform highp sampler3D turbulence;
uniform float grit;
varying vec3 P,N,Q;
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
// Rough height: lumps, grit and pits.
float relief(vec3 q){float a=n(q*4.+grit),b=n(q*11.),c=n(q*27.);return .70*a+.26*b+.075*c;}
void main(){
 float e=.016,h=relief(Q);
 vec3 slope=(vec3(relief(Q+vec3(e,0.,0.)),relief(Q+vec3(0.,e,0.)),relief(Q+vec3(0.,0.,e)))-h)/e;
 vec3 m=normalize(N),V=normalize(cameraPosition-P);slope-=dot(slope,m)*m;m=normalize(m-.36*slope);
 float day=max(0.,dot(m,L)),hollow=smoothstep(.34,.66,h);
 vec3 stone=mix(vec3(.10,.062,.037),vec3(.27,.175,.105),smoothstep(.36,.68,h+.35*(n(Q*2.+7.)-.5)))*(.35+.65*hollow);
 float rim=pow(1.-max(0.,dot(m,V)),4.)*smoothstep(-.1,.7,dot(m,L));
 gl_FragColor=vec4(stone*(vec3(1.7,1.15,.72)*(day*day*1.3+.3*rim)+vec3(.020,.011,.007)*(1.+m.y)),1.);
}`
// A ball cut flat from many sides, like broken rock.
function broken(seed,detail){
 const random=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296
 for(let i=0;i<5;i++)random()
 const cuts=Array.from({length:17},()=>{const v=new T.Vector3(random()-.5,random()-.5,random()-.5).normalize();return [v,.52+.40*random()]})
 const g=new T.IcosahedronGeometry(1,detail),p=g.getAttribute('position'),normals=g.getAttribute('normal'),wide=.72+.3*random(),tall=.52+.16*random()
 const surface=(v,out)=>{
  let r=1
  for(const [to,far] of cuts){const c=v.dot(to);if(c>.05)r=Math.min(r,far/c)}
  r*=1+.045*Math.sin(v.x*7+seed%7)*Math.sin(v.y*8+1)+.03*Math.sin(v.z*15+v.x*9)
  return out.set(v.x*r*1.12,v.y*r*tall,v.z*r*wide)
 }
 // The normal follows from two neighbouring points, so edges come out slightly worn.
 const v=new T.Vector3(),a=new T.Vector3(),b=new T.Vector3(),w=new T.Vector3(),at=new T.Vector3(),pa=new T.Vector3(),pb=new T.Vector3(),step=.05
 for(let i=0;i<p.count;i++){
  v.fromBufferAttribute(p,i).normalize()
  a.set(Math.abs(v.y)<.9?0:1,Math.abs(v.y)<.9?1:0,0).cross(v).normalize();b.crossVectors(v,a)
  surface(v,at);surface(w.copy(v).addScaledVector(a,step).normalize(),pa).sub(at);surface(w.copy(v).addScaledVector(b,step).normalize(),pb).sub(at)
  pa.cross(pb).normalize();p.setXYZ(i,at.x,at.y,at.z);normals.setXYZ(i,pa.x,pa.y,pa.z)
 }
 return g
}
export function boulders(U){
 const make=(list,detail)=>{
  const group=new T.Group()
  for(const [x,y,z,size,seed] of list){
   const m=new T.Mesh(broken(seed*7919+13,size>.8?detail:8),new T.ShaderMaterial({uniforms:{turbulence:U.turbulence,grit:{value:seed*3.7}},vertexShader:stoneVertex,fragmentShader:stoneFragment}))
   m.position.set(x,y,z);m.scale.setScalar(size);m.rotation.set(.5*Math.sin(seed*1.3),seed*2.1,.5*Math.sin(seed*2.7),'ZXY')
   // They tumble very slowly.
   m.userData={turn:.006+.004*(seed%3),from:seed*2.1}
   group.add(m)
  }
  return group
 }
 return {sharp:make(lying,22),close:make(looming,26)}
}
