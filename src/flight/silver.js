import * as T from 'three'
import {worlds,duration} from './track.js'
import {randomSource} from './geometry.js'

export const silver={name:'Silver Horizon',duration:8,spatial:true,chapters:[[0,0,'Silver Horizon',0]]}
const hole=worlds[0]
export function silverCamera(t,aspect,look,camera){
 const phase=t*Math.PI/4,u=.5-.5*Math.cos(phase)
 const angle=.024+.46*u
 const distance=(aspect<1?206:169)*(1-.31*u)
 camera.position.copy(hole.center)
  .addScaledVector(hole.side,-distance*Math.cos(angle))
  .addScaledVector(hole.forward,-distance*Math.sin(angle))
 camera.near=.48;camera.far=6400;camera.aspect=aspect
 camera.fov=(aspect<1?86:64)/look[2];camera.updateProjectionMatrix()
 camera.lookAt(hole.center)
 camera.rotateZ(-.45-1.18*u+.15*Math.sin(phase))
 camera.rotateY(look[0]);camera.rotateX(look[1])
 camera.updateMatrixWorld()
}

// Multiple annuli carry their own angular velocity and repeat after a complete orbit.
export function debris(scene){
 const random=randomSource(1661),bands=[]
 const normal=hole.forward,up=new T.Vector3(0,1,0)
 const geo=new T.IcosahedronGeometry(1,0)
 const material=new T.ShaderMaterial({
  uniforms:{core:{value:hole.center}},
  vertexShader:`
  varying vec3 N,P;
  void main(){
   vec4 p=modelMatrix*instanceMatrix*vec4(position,1.);
   P=p.xyz;N=normalize(mat3(modelMatrix*instanceMatrix)*normal);
   gl_Position=projectionMatrix*viewMatrix*p;
  }`,
  fragmentShader:`
  varying vec3 N,P;
  uniform vec3 core;
  void main(){
   vec3 L=normalize(core-P),V=normalize(cameraPosition-P);
   float rim=pow(1.-clamp(dot(N,V),0.,1.),3.);
   float lit=max(dot(N,L),0.);
   gl_FragColor=vec4(vec3(.002,.0024,.003)+vec3(1.,.51,.19)*lit*(.18+rim*2.35),1.);
  }`
 })
 for(let j=0;j<3;j++){
  const mesh=new T.InstancedMesh(geo,material,540)
  mesh.position.copy(hole.center)
  const p=new T.Object3D()
  for(let i=0;i<mesh.count;i++){
   const a=random()*2*Math.PI,r=46+16*(j+random())
   const s=.03+1.48*random()**8
   p.position.copy(hole.side).multiplyScalar(Math.cos(a)*r)
    .addScaledVector(up,Math.sin(a)*r).addScaledVector(normal,(random()-.5)*(3+random()**4*13))
   p.rotation.set(5*random(),6*random(),4*random())
   p.scale.set(s,s*(.42+.5*random()),s*.72);p.updateMatrix()
   mesh.setMatrixAt(i,p.matrix)
  }
  scene.add(mesh);bands.push(mesh)
 }
 return (t,short)=>bands.forEach((m,j)=>{
  // Slow libration on the short shot keeps the seam invisible.
  const a=short?.16*Math.sin(t*Math.PI/4-j*.26):2*Math.PI*(5-j)*t/duration
  m.quaternion.setFromAxisAngle(normal,a)
 })
}
