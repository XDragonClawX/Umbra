import * as T from 'three'
import {worlds} from './track.js'
export function ringPlanes(){
 return worlds.map(w=>new T.Vector3(0,1,0).addScaledVector(w.side,w.id===2?-.16:.055).addScaledVector(w.forward,w.id===5?-.09:.08).normalize())
}
export function randomSource(seed=104){
 return ()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
}
function hash(x,y){
 let h=Math.imul(x,374761393)+Math.imul(y,668265263)
 h=Math.imul(h^(h>>>13),1274126177)
 return ((h^(h>>>16))>>>0)/4294967296
}
function noise(x,z){
 const i=Math.floor(x),j=Math.floor(z),s=x-i,t=z-j
 const a=s*s*(3-2*s),b=t*t*(3-2*t)
 return (hash(i,j)*(1-a)+hash(i+1,j)*a)*(1-b)+(hash(i,j+1)*(1-a)+hash(i+1,j+1)*a)*b
}
const ramp=(a,b,x)=>T.MathUtils.smoothstep(x,a,b)
function relief(id,x,z){
 let h=0,amp=.55,k=.09
 for(let j=0;j<6;j++){
  const g=noise(x*k+id*17,z*k)
  h+=amp*(1-Math.abs(2*g-1));amp*=.52;k*=2.02
 }
 const ridge=ramp(7,28,Math.abs(x+2*Math.sin(z*.25)))
 const edge=1-ramp(56,76,Math.hypot(x,z))
 if(id===9)return edge*(.34+ridge*6)*(.58+.33*Math.sin(x*.31+Math.sin(z*.22)+h)+.28*h)
 if(id===4||id===8)return edge*(1.1*h+ridge*(id===4?29:13)*h*h)
 return edge*ridge*(id===7?8:18)*h*h
}
function terrain(w){
 const steps=192,geo=new T.BufferGeometry(),v=[],indices=[]
 for(let j=0;j<=steps;j++)for(let i=0;i<=steps;i++){
  const x=(i/steps-.5)*156,z=(j/steps-.5)*156
  const p=w.side.clone().multiplyScalar(x).addScaledVector(w.forward,z)
  p.y=Math.sqrt(Math.max(0,w.r*w.r-x*x-z*z))+relief(w.id,x,z)-.07
  v.push(...p.toArray())
  if(i<steps&&j<steps){
   const a=j*(steps+1)+i,b=a+steps+1
   indices.push(a,b,a+1,b,b+1,a+1)
  }
 }
 geo.setAttribute('position',new T.Float32BufferAttribute(v,3));geo.setIndex(indices);geo.computeVertexNormals()
 return geo
}
const vertexShader=`
varying vec3 point,face;
void main(){
 vec3 p=position,N=normal;
 #ifdef USE_INSTANCING
 p=(instanceMatrix*vec4(p,1.)).xyz;
 N=mat3(instanceMatrix)*(N/vec3(dot(instanceMatrix[0].xyz,instanceMatrix[0].xyz),dot(instanceMatrix[1].xyz,instanceMatrix[1].xyz),dot(instanceMatrix[2].xyz,instanceMatrix[2].xyz)));
 #endif
 point=(modelMatrix*vec4(p,1.)).xyz;
 face=normalize(mat3(modelMatrix)*N);
 gl_Position=projectionMatrix*viewMatrix*vec4(point,1.);
}`
const fragmentShader=`
varying vec3 point,face;
uniform vec3 tint,sun,center;
uniform highp sampler3D turbulence;
uniform int kind;
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
void main(){
 vec3 q=point-center,L=normalize(sun-point),V=normalize(cameraPosition-point);
 vec3 N=normalize(face);
 float grain=n(q*3.)*.55+n(q*12.)*.3+n(q*49.)*.15;
 float light=max(0.,dot(N,L));
 float rim=pow(1.-clamp(dot(N,V),0.,1.),4.);
 float altitude=dot(N,normalize(q));
 vec3 base=tint*(.48+grain);
 if(kind==4)base=mix(vec3(.077,.099,.14),base,smoothstep(.35,.76,altitude+.27*(grain-.5)));
 if(kind==9)base*=.84+.16*sin(q.y*13.+grain);
 vec3 col=base*(vec3(.165,.23,.33)+vec3(1.,.72,.47)*light*1.52);
 if(kind==8)col+=vec3(.094,.75,1.)*(.54*rim+.2*grain+.39*pow(abs(dot(L,V)),8.));
 if(kind==10)col+=vec3(1.2,.19,.015)*exp(-135.*abs(grain-.47));
 col+=vec3(.58,.8,1.)*pow(max(0.,dot(reflect(-L,N),V)),31.)*.4;
 float haze=1.-exp(-.009*distance(point,cameraPosition));
 if(kind==4||kind==9||kind==8)col+=haze*mix(vec3(.15,.23,.39),vec3(.55,.23,.13),light)*.57;
 gl_FragColor=vec4(col,1.);
}`
export function populate(scene,texture,planes){
 const rnd=randomSource()
 const colors={2:0xb89c73,3:0x443c41,4:0xd9f4ff,5:0xbcd3ec,7:0x995222,8:0x3cdafa,9:0xe26232,10:0x63544a,12:0x174c60,14:0xffae81}
 const mat=w=>new T.ShaderMaterial({vertexShader,fragmentShader,uniforms:{
  kind:{value:w.id},sun:{value:w.sun},center:{value:w.center},tint:{value:new T.Color(colors[w.id])},turbulence:{value:texture}
 }})
 for(const id of [3,4,7,8,9,12]){
  const w=worlds[id],mesh=new T.Mesh(terrain(w),mat(w))
  mesh.position.copy(w.center);scene.add(mesh)
 }
 for(const id of [2,5,8,10]){
  const w=worlds[id],count=id===8?750:1700
  const geometry=id===8?new T.CylinderGeometry(.08,1,1,5,1):new T.IcosahedronGeometry(1,0)
  const mesh=new T.InstancedMesh(geometry,mat(w),count)
  const p=new T.Object3D(),axis=planes[id],u=new T.Vector3().crossVectors(axis,w.forward).normalize(),v=new T.Vector3().crossVectors(axis,u)
  for(let i=0;i<count;i++){
   if(id===8){
    const x=(6+rnd()*40)*(rnd()>.5?1:-1),z=rnd()*110-55
    const h=(1+rnd()**3*16)*Math.min(1,Math.abs(x)/14)
    p.position.copy(w.side).multiplyScalar(x).addScaledVector(w.forward,z)
    p.position.y=Math.sqrt(w.r*w.r-x*x-z*z)+h*.38
    p.rotation.set((rnd()-.5)*.49,rnd()*6,(rnd()-.5)*.46)
    p.scale.set(.24+.14*h,h,.24+.14*h)
   }else{
    const a=rnd()*Math.PI*2,r=w.r*(1.21+.89*rnd())
    p.position.copy(u).multiplyScalar(r*Math.sin(a)).addScaledVector(v,r*Math.cos(a)).addScaledVector(axis,(rnd()-.5)*(id===10?43:6))
    const s=.09+rnd()**6*(id===10?4.7:1.55)
    p.scale.set(s,s*(.42+.59*rnd()),s*.86);p.rotation.set(rnd()*6,rnd()*6,rnd()*6)
   }
   p.updateMatrix();mesh.setMatrixAt(i,p.matrix)
  }
  mesh.position.copy(w.center);scene.add(mesh)
 }
 // Dust is a physical field in the nursery, with perspective and depth testing.
 const pos=[]
 for(let i=0;i<5800;i++){
  const p=new T.Vector3(rnd()-.5,rnd()-.5,rnd()-.5).multiplyScalar(335)
  if(p.length()<164)pos.push(...p.toArray())
 }
 const geo=new T.BufferGeometry()
 geo.setAttribute('position',new T.Float32BufferAttribute(pos,3))
 const stars=new T.Points(geo,new T.PointsMaterial({color:0xffddaa,size:.24,depthWrite:false,transparent:true,blending:T.AdditiveBlending}))
 stars.position.copy(worlds[14].center);scene.add(stars)
}
