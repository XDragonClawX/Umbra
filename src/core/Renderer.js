import {createSystem} from '../system/System.js';
import {createStrip} from '../system/strip.js'
import {createMenu} from '../system/menu.js';
import {bodies} from '../system/bodies.js';
import dissolveShader from '../system/dissolve.glsl';
import {silver} from '../flight/silver.js';
import {createFlight} from '../flight/Flight.js';
import {voyage} from '../flight/track.js';
import mirrorSkyShader from '../postprocessing/mirrorSky.glsl';
import finalShader from '../postprocessing/final.glsl';
import streakPassShader from '../postprocessing/streakPass.glsl';
import meterShader from '../postprocessing/meter.glsl';
import blurShader from '../postprocessing/blur.glsl';
import smoothingShader from '../postprocessing/smoothing.glsl';
import developShader from '../postprocessing/develop.glsl';
import skylineGlowShader from '../postprocessing/skylineGlow.glsl';
import highlightsShader from '../postprocessing/highlights.glsl';
import {keys,tourAt,abyssPose} from './Camera.js';
import {tex} from './Textures.js';
import {createReliefs} from './Reliefs.js';
import {transition,eventTime} from '../journeys/transition.js';
import {adapt,resolution} from './Quality.js';
import {navigation} from '../ui/navigation.js';
import {atmosphere} from './Audio.js';
const ambience=atmosphere();
import {programs,generate,pose,JOURNEY,ABYSS,FREE,ASCENSION} from '../journeys/programs.js';
import {phenomenonNames,homes,hiddenFx} from '../phenomena/catalog.js';
import frontiers from '../worlds/frontiers.glsl';
import cosmosSource from '../phenomena/cosmos.glsl';
import { journeyPose } from '../journeys/camera.js';
import { follow, crossing, chase } from '../phenomena/cometPath.js';

import { worldNames, worldLabels, hiddenWorlds, shownWorlds } from '../worlds/catalog.js';
import * as T from "three";
import lensSource from '../shaders/lens.glsl';
const $=s=>document.querySelector(s), canvas=$('canvas'),gl=new T.WebGLRenderer({canvas,antialias:false});
const quad=new T.Mesh(new T.PlaneGeometry(2,2)),cam=new T.OrthographicCamera(-1,1,1,-1,0,2);
quad.frustumCulled=false;

// Schwarzschild orbit equation, u = Rs/r. RK4 in polar angle, clustered around bcrit.
// Only the primary image is queried, so the final interpolation pair at π
// is the last required row. Keep the original angular sampling interval.
const W=4096, step=12/511, H=Math.floor(Math.PI/step)+2;
const bc=Math.sqrt(6.75),table=new Float32Array(W*H);
const acceleration=u=>1.5*u*u-u;
for(let x=0;x<W;x++){
 const q=x/(W-1)*2-1,b=bc+q*Math.abs(q)*(q<0?bc:48);
 let u=0,v=1/Math.max(.00001,b);
 for(let j=0;j<H;j++){
  table[x+W*j]=u;
  const k=acceleration(u),m=v+step*k/2,n=acceleration(u+step*v/2);
  const p=v+step*n/2,l=acceleration(u+step*m/2),r=v+step*l;
  const last=acceleration(u+step*p);
  u+=step*(v+2*m+2*p+r)/6;
  v+=step*(k+2*n+2*l+last)/6;
  if(u<0)break;
  if(u>1){
   for(let a=j+1;a<H;a++)table[x+W*a]=1;
   break;
  }
 }
}
let seed=713,rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
let noise=tex(Uint8Array.from({length:512**2},()=>rand()*256),512,512,T.RedFormat,T.UnsignedByteType,true);
let stars=new Uint8Array(4096*2048*4);
for(let i=0;i<2100000;i++){
 let x=rand()*4096|0,y=Math.acos(2*rand()-1)/Math.PI*2048|0,s=rand()**12,k=rand();
 for(let j=-1;j<=1;j++)for(let l=-1;l<=1;l++){
 let idx=((x+j+4096)%4096+(y+l)*4096)*4,g=(2+250*s)*Math.exp(-(j*j+l*l)/(0.21+.28*s));
 if(i>145000)g*=.022; if(g<stars[idx])continue;stars[idx]=g*(.55+.45*k);stars[idx+1]=g*.8;stars[idx+2]=g*(1-.5*k);
 }}
const sky=tex(stars,4096,2048,T.RGBAFormat,T.UnsignedByteType,true);
let volSeed=1173;
const plasmaTex=new T.Data3DTexture(Uint8Array.from({length:96**3},()=>{volSeed=(Math.imul(volSeed,1664525)+1013904223)>>>0;return volSeed>>>24}),96,96,96);
plasmaTex.format=T.RedFormat;plasmaTex.minFilter=plasmaTex.magFilter=T.LinearFilter;
plasmaTex.wrapS=plasmaTex.wrapT=plasmaTex.wrapR=T.RepeatWrapping;plasmaTex.needsUpdate=true;
let U={},uniforms={invDistance:0,immersion:0,turbulence:plasmaTex,disturbers:Array.from({length:5},()=>new T.Vector4()),tier:1,jets:0,focus:0,shutter:1,dt:0,previous:null,exposure:null,sky,noise,time:0,tilt:.16,yaw:0,zoom:1,bank:.128,pan:0,lift:0,res:new T.Vector2(),mode:0,src:null};
let levels=Array.from({length:7},(_,i)=>new T.WebGLRenderTarget(1,1,{depthBuffer:i===0,type:gl.extensions.has("EXT_color_buffer_float")?T.HalfFloatType:T.UnsignedByteType}));
levels.forEach((v,i)=>uniforms['b'+i]=v.texture);
for(let k in uniforms) U[k]={value:uniforms[k]};
function mat(fragmentShader){return new T.ShaderMaterial({uniforms:U,vertexShader:'varying vec2 st; void main(){st=uv;gl_Position=vec4(position.xy,0.,1.);}',fragmentShader})}
import artFrag from '../postprocessing/art.glsl';
const plate=new T.WebGLRenderTarget(1,1,{depthBuffer:false});
const weights=new Float32Array([1,0,0,0,0,0,0,0,0]);
Object.assign(U,{plate:{value:plate.texture},styles:{value:weights},amount:{value:1},colorMix:{value:0},lowTone:{value:new T.Vector3()},midTone:{value:new T.Vector3()},highTone:{value:new T.Vector3()}});
const artistic=mat(artFrag);
import orbitSource from '../shaders/orbit.glsl';
import eventSource from '../phenomena/events.glsl';
import quasarSource from '../phenomena/quasar.glsl';
import cometSource from '../phenomena/comet.glsl';
import starSource from '../phenomena/star.glsl';
import portalSource from '../phenomena/portal.glsl';
import worldSource from '../worlds/worlds.glsl';
import toneSource from '../postprocessing/tone.glsl';
import giantSource from '../worlds/giant.glsl';
import iceSource from '../worlds/ice.glsl';
import cloudSource from '../worlds/clouds.glsl';
const [,cloudBake,cloudShared,cloudMarch,cloudGather,cloudScene]=cloudSource.split(/\/\/(?:BAKE|SHARED|PASS|GATHER|SCENE)\r?\n/);
const frag=lensSource.replace('//CLOUDS',cloudShared).replace('//RESAMPLE',resampleSource);
import groundSource from '../worlds/ground.glsl';
import scapeSource from '../worlds/scape.glsl';
import lightSource from '../shaders/light.glsl';
import spaceSource from '../shaders/space.glsl';
import resampleSource from '../shaders/resample.glsl';
import dustSource from '../worlds/dust.glsl';
// All pixels of a column look over the same stretch of ground. Its profile is worked out once per
// column, as the steepest line of sight up to each depth, instead of marching every pixel.
const profiled=levels[0].texture.type===T.HalfFloatType;
const scene9=worldSource.replace("//FRONTIERS",frontiers).replace('//TONE',toneSource).replace('//GIANT',giantSource).replace('//LIGHT',lightSource).replace('//GROUND',groundSource).replace('//SCAPE',scapeSource).replace('//CLOUDS',cloudShared+cloudScene).replace('//DUST',dustSource).replace('//RESAMPLE',resampleSource);
const landscape=mat((profiled?'':'#define COARSE\n')+'#define SCAPE 0\n'+scene9),coarse=profiled?'#define SKYLINE\n':'#define COARSE\n';
// Worlds built from the displacement maps: those on a height field, and the storm on Neptune.
const grounds=[3,4,7,8,9,10,12],scapes={};
for(const id of [...grounds,11]){
 scapes[id]=mat('#define SCAPE '+id+'\n'+coarse+scene9);
 Object.assign(scapes[id],{transparent:true,blending:T.CustomBlending,blendSrc:T.OneFactor,blendDst:T.ZeroFactor,depthTest:false,depthWrite:false})
}
function drawWorlds(target,weight){
 const list=Object.keys(scapes).filter(id=>weight[id]>.0001);
 let first=true;
 if(!list.length||weight.some((w,id)=>w>.0001&&!scapes[id])){draw(landscape,target);first=false}
 gl.autoClear=false;
 for(const id of list){scapes[id].blendDst=first?T.ZeroFactor:T.OneFactor;draw(scapes[id],target);first=false}
 gl.autoClear=true
}
const profile=Array.from({length:4},()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,format:T.RedFormat,type:T.FloatType,minFilter:T.NearestFilter,magFilter:T.NearestFilter}));
Object.assign(U,{skyline:{value:null},skyline2:{value:null},traced:{value:new Int32Array([-1,-1])},ground:{value:null},reach:{value:1},
 lampDir:{value:new T.Vector3(.6,.45,.7).normalize()},lampColor:{value:new T.Vector3(1,1,1)}});
const sightLines=Object.fromEntries(grounds.map(id=>[id,mat(`#define SCAPE ${id}
#define soil SCAPE
uniform sampler2D noise;uniform vec2 res;uniform float time,tilt,yaw,pan,fx[12];uniform vec4 ascent;uniform int reach;varying vec2 st;
`+lightSource+groundSource+`void main(){
 float t=groundDepth(floor(gl_FragCoord.y),float(reach));
 vec3 ro=groundEye(soil),v=ro+t*groundRay(soil,groundView(soil,vec2((st.x-.5)*res.x/res.y,0.)));
 gl_FragColor=vec4((land(soil,v.xz,t*.0015).x+.003-ro.y)/t);
}`)])),steepest=mat(`uniform highp sampler2D ground;uniform int reach;
void main(){
 ivec2 at=ivec2(gl_FragCoord.xy);float v=texelFetch(ground,at,0).r;
 for(int i=1;i<4;i++)if(at.y>=i*reach)v=max(v,texelFetch(ground,at-ivec2(0,i*reach),0).r);
 gl_FragColor=vec4(v);
}`);
// During a transition two height fields can be in view.
function traceSkylines(ids){
 const steps=[200,320,448][tier];
 U.traced.value.fill(-1);
 ids.slice(0,2).forEach((id,slot)=>{
  const pair=profile.slice(slot*2,slot*2+2);let k=0;
  for(const t of pair)t.setSize(U.res.value.x,steps);
  // The first pass gets the number of rows. Neither texture exists yet after a change of size.
  U.reach.value=steps;draw(sightLines[id],pair[0]);
  for(let reach=1;reach<steps;reach*=4){U.reach.value=reach;U.ground.value=pair[k].texture;k=1-k;steepest.uniformsNeedUpdate=true;draw(steepest,pair[k])}
  U[slot?'skyline2':'skyline'].value=pair[k].texture;U.traced.value[slot]=id
 })
}
// The strongest light in the sky also lights the ground. It is placed higher than it appears,
// or every slope facing the camera would lie in shadow.
function placeLamp(){
 const glow=settings.glowPower*settings.groundLight,color=U.lampColor.value.set(.10,.12,.16);
 const dir=U.lampDir.value.set(0,0,0),add=(w,x,y,r,g,b)=>{
  if(w<.0001)return
  color.x+=w*r;color.y+=w*g;color.z+=w*b;dir.x+=w*(x*1.2+.62);dir.y+=w*(.52+.35*y);dir.z+=w*.80
 };
 const b=U.beacon.value,e=U.eventPos.value,external=U.cosmos.value.reduce((a,v)=>a+v,0);
 add((fx[0]+fx[2]+fx[7]*(1+U.tide.value.w))*glow,U.pan.value,U.lift.value,3.1,1.85,1.02);
 add((fx[1]+fx[5])*glow,b.x,b.y,2.2,1.35,.78);
 add((fx[3]+fx[4])*glow,b.x,b.y,.42,1.15,1.65);
 add((fx[6]+fx[8]+fx[10]+fx[11])*.35*glow,e.x,e.y,1.,1.,1.);
 add((fx[9]??0)*.5*glow,e.x,e.y,.8,1.,1.35);
 add(external*glow,0,.2,1.05,1.,1.05);
 if(dir.lengthSq()<1e-6)dir.set(.62,.52,.8);
 dir.normalize()
}
const skyFrame=new T.WebGLRenderTarget(1,1,{depthBuffer:false});
const worldWeights=new Float32Array(worldNames.length);worldWeights[1]=1;
U.universe={value:skyFrame.texture};
const nearWorlds=worldWeights.subarray(0,7),nearFrontier=worldWeights.subarray(7);
U.worlds={value:nearWorlds};U.frontier={value:nearFrontier};
U.quietMode={value:0};U.voyageHeight={value:0};
U.journeyLift={value:0};
// The landscape renders above display white. Its highlights bloom separately from the sky,
// which already carries its own bloom.
const post=new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type});
const gleam=[4,8,16,32,64].map(()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type}));
const spill=[8,16,32,64].map(()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type}));
gleam.forEach((v,i)=>U['g'+i]={value:v.texture});
spill.forEach((v,i)=>U['s'+i]={value:v.texture});
U.whole={value:0};
const toLinear='vec3 toLinear(vec3 c){return pow(max(c,vec3(0.)),vec3(1./.47));}\n';
const highlights=mat(toLinear+highlightsShader);
// Only sky that is actually visible may spill over the silhouettes in front of it.
const skylineGlow=mat(skylineGlowShader);
const develop=mat(toLinear+developShader);
// FXAA, limited to solid ground so stars, water and ring dust stay sharp.
const smoothing=mat(smoothingShader);
// The Wormhole shows a second landscape under a mirrored sky with red and blue exchanged.
// The same swap applied twice restores the sky, so flying through is seamless.
const farSky=new T.WebGLRenderTarget(1,1,{depthBuffer:false});
const farPost=new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type});
const joined=new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type});
const farWeights=new Float32Array(worldNames.length);
Object.assign(U,{farScene:{value:farPost.texture},portal:{value:new T.Vector4(0,0,1,1)},eventPos:{value:new T.Vector2(0,.2)},
 nova:{value:new T.Vector4(-12,.03,0,0)},novaLight:{value:new T.Vector3()},beam:{value:new T.Vector3(0,1,0)},quasar:{value:new T.Vector4()},cometHead:{value:new T.Vector3(0,0,1)},cometTail:{value:new T.Vector4(0,1,0,0)},cometSide:{value:new T.Vector4(1,0,0,1)},voyage:{value:new T.Vector4(1,0,0,0)},cometNear:{value:0},quasarView:{value:new T.Vector4(0,0,1,0)},eventSky:{value:0},mirrored:{value:0},
 eater:{value:new T.Vector4(0,13,0,0)},tide:{value:new T.Vector4(0,1,1,0)}});
const mirrorSky=mat(mirrorSkyShader);
const wormhole=mat(portalSource);
// The lights of the sky chain are free at this point and hold a soft copy of the sky.
U.softSky={value:null};
function soften(from){
 let source=from.texture;
 for(const t of [gleam[0],spill[0],spill[1]]){U.src.value=source;draw(blur,t);source=t.texture}
 U.softSky.value=source
}
function throughPortal(){
 const {x,y}=U.res.value,r=U.portal.value.x,k=r<.12?.4:r<.3?.6:1;
 joined.setSize(x,y);
 if(r>.0004){
 farSky.setSize(x,y);farPost.setSize(Math.max(1,Math.round(x*k)),Math.max(1,Math.round(y*k)));
 draw(mirrorSky,farSky);
 farWeights.fill(0);farWeights[nextWorld[activeWorld]]=1;
 // The ice giant has to fit into the throat. It reaches its full size as the view opens.
 if(farWeights[5]){const small=.40+.28*smooth(U.res.value.x/U.res.value.y,.6,1.7);placeGiant(small+(1-small)*smooth(r,.5,1.6))}
 U.frontier.value=farWeights.subarray(7);U.worlds.value=farWeights.subarray(0,7);U.universe.value=farSky.texture;soften(farSky);drawWorlds(farPost,farWeights);drawIce(farPost,farWeights[5]);
 U.frontier.value=nearFrontier;U.worlds.value=nearWorlds;U.universe.value=skyFrame.texture
 }
 U.src.value=post.texture;draw(wormhole,joined);
 return joined
}
// Rings of Uranus. The view is worked out here once per frame: planet, rings and sun for the
// landscape shader, and the pieces of ice and rock sorted from back to front.
Object.assign(U,{giant:{value:new T.Vector3(0,0,3)},ringUp:{value:new T.Vector3(0,1,0)},giantLight:{value:new T.Vector3(-.87,.40,-.29).normalize()},
 giantView:{value:new T.Vector4(1.2,.4,0,0)},giantFlow:{value:0}});
const iceMax=420,iceSeeds=[];
{let r=9241;const next=()=>(r=(Math.imul(r,1664525)+1013904223)>>>0)/4294967296;
 for(let i=0;i<iceMax;i++)iceSeeds.push({s:next(),f:next(),k:next()+next()-1,size:next(),seed:next(),rock:next()<.36?1:0,near:i%21===0,order:0});
 // Large pieces are spread evenly so they rarely overlap.
 iceSeeds.filter(p=>p.near).forEach((p,i,all)=>{p.s=(i*7%all.length+.6*p.s)/all.length;p.f=(i*3%all.length+.5)/all.length})}
function icePieces(dust){
 const geo=new T.InstancedBufferGeometry(),n=dust?22000:iceMax;
 geo.setAttribute('position',new T.Float32BufferAttribute([-1,-1,0,1,-1,0,1,1,0,-1,1,0],3));geo.setIndex([0,1,2,0,2,3]);
 if(dust){const v=new Float32Array(n*4);let r=5171;for(let i=0;i<v.length;i++){r=(Math.imul(r,1664525)+1013904223)>>>0;v[i]=r/4294967296}
  geo.setAttribute('seeds',new T.InstancedBufferAttribute(v,4))}
 else for(const key of ['spot','trait'])geo.setAttribute(key,new T.InstancedBufferAttribute(new Float32Array(n*4),4).setUsage(T.DynamicDrawUsage));
 const [vertexShader,fragmentShader]=iceSource.replace('//TONE',toneSource).replace('//TONE',toneSource).split('//FRAGMENT');
 const obj=new T.Mesh(geo,new T.ShaderMaterial({uniforms:U,vertexShader,fragmentShader,defines:dust?{DUST:1}:{},transparent:true,premultipliedAlpha:true,depthTest:false,depthWrite:false}));
 obj.frustumCulled=false;return obj
}
const icePlain=icePieces(false),iceDust=icePieces(true);
function placeGiant(fit=1){
 const {x,y}=U.res.value,wide=smooth(x/y,.6,1.7),time=U.time.value,focal=1.2;
 // Pull the planet and the ring plane toward the observer together.
 const journey=route===JOURNEY&&program===programs.beyond;
 const distant=journey?1-transition(clock-360,26)+transition(clock-470,30):0;
 const swing=.055*Math.sin(time*.05)+.06*Math.sin(U.yaw.value),size=(.345+.055*wide)*Math.min(1.04,U.zoom.value/.8)*fit*(1-.82*distant);
 const C=U.giant.value.set(.094+.17*wide+swing+distant*(.32+.31*wide),.062+.018*Math.sin(time*.037),focal).normalize().multiplyScalar(Math.sqrt(1+(focal/size)**2));
 const height=.31+.06*Math.sin(time*.043)+.20*smooth(U.tilt.value,.1,1.3),N=U.ringUp.value;
 const roll=.37-.10*wide+.04*Math.sin(time*.031);
 // Tip the plane until it passes below the camera at this height and through the planet.
 let nz=0;for(let i=0;i<4;i++){N.set(Math.sin(roll),Math.cos(roll),nz).normalize();nz-=(N.dot(C)+height)/C.z*Math.hypot(1,nz)}
 N.set(Math.sin(roll),Math.cos(roll),nz).normalize();
 U.giantView.value.set(focal,-N.dot(C),-.20-.36*wide+swing,.425-.03*wide);
 U.giantFlow.value=time*.045
}
function drawIce(target,weight){
 if(weight<.0001)return;
 const C=U.giant.value,N=U.ringUp.value,h=U.giantView.value.y,L=U.giantLight.value,flow=U.giantFlow.value;
 const F=C.clone().addScaledVector(N,h).normalize(),S=N.clone().cross(F),fit=.55+.45*smooth(U.res.value.x/U.res.value.y,.6,1.7),width=6.4*fit,X=new T.Vector3(),to=new T.Vector3();
 const count=[190,300,iceMax][tier],list=iceSeeds.slice(0,count),{spot,trait}=icePlain.geometry.attributes;
 for(const p of list){
  const u=((p.s+flow/(p.near?3.6*fit:width))%1+1)%1,f=p.near?.62+.75*p.f:.75+4*p.f,k=p.near?.05+.17*Math.abs(p.k):.11*p.k;
  X.set(0,0,0).addScaledVector(F,f).addScaledVector(S,(u-.5)*(p.near?3.6*fit:width)).addScaledVector(N,k-h);
  to.copy(C).sub(X);
  const far=X.length(),b=X.dot(C)/far,miss=Math.sqrt(Math.max(0,C.lengthSq()-b*b)),toward=to.dot(L);
  p.order=X.z;p.x=X.x;p.y=X.y;p.w=p.near?.030+.035*p.size:.006+.036*p.size**4;
  p.show=X.z<.2||to.length()<1.45||miss<1&&far>b?0:smooth(u,0,.05)*(1-smooth(u,.95,1))*(1-smooth(f,4.2,4.75));
  p.light=toward>0&&Math.sqrt(Math.max(0,to.lengthSq()-toward*toward))<1?.16:1
 }
 list.sort((a,b)=>b.order-a.order);
 list.forEach((p,i)=>{spot.setXYZW(i,p.x,p.y,p.order,p.w);trait.setXYZW(i,p.seed,p.rock,p.show,p.light)});
 spot.needsUpdate=trait.needsUpdate=true;
 icePlain.geometry.instanceCount=count;iceDust.geometry.instanceCount=[6000,14000,22000][tier];
 gl.autoClear=false;gl.setRenderTarget(target);gl.render(iceDust,cam);gl.render(icePlain,cam);gl.autoClear=true
}
// Sea of Clouds. The shapes are baked into a volume once, on the first visit. The clouds themselves are soft,
// so they are marched at half size and enlarged under the sharp edge of the planet.
const cloudShapes=new T.WebGL3DRenderTarget(128,128,128,{depthBuffer:false});
{const t=cloudShapes.texture;t.wrapS=t.wrapT=t.wrapR=T.RepeatWrapping;t.minFilter=t.magFilter=T.LinearFilter}
const [cloudFresh,...cloudPasts]=[0,1,2].map(()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type}));
Object.assign(U,{slice:{value:0},cloudShape:{value:cloudShapes.texture},cloudLayer:{value:null},cloudFresh:{value:cloudFresh.texture},cloudPast:{value:null},cloudJitter:{value:new T.Vector4()},cloudEyeWas:{value:new T.Vector3()},cloudViewWas:{value:new T.Vector4()},cloudEye:{value:new T.Vector3(0,2,0)},
 cloudView:{value:new T.Vector4(0,.13,0,.17)},cloudSun:{value:new T.Vector3(0,0,.2)},cloudLight:{value:new T.Vector3()},cloudGlow:{value:new T.Vector3()},cloudCover:{value:0}});
const cloudPass=mat(cloudShared+cloudMarch),cloudJoin=mat(cloudShared+cloudGather);let cloudsBaked=false,cloudFrame=0,cloudSeen=-9,finished=0;
// Camera, lamp and colours. Runs before the sky, which leaves out what the clouds are going to hide.
function placeClouds(){
 const near=worldWeights[6]>.0001,open=U.portal.value.x>.0004||U.portal.value.y>.0005;
 U.cloudCover.value=worldWeights[6]>.9999&&!open?1:0;
 if(!near&&!open)return;
 U.cloudEyeWas.value.copy(U.cloudEye.value);U.cloudViewWas.value.copy(U.cloudView.value);
 const time=U.time.value,glow=settings.glowPower,ground=settings.groundLight,hole=fx[0]+fx[2]+fx[7],galaxy=fx[1]+fx[3]+fx[4]+fx[5],event=U.eventSky.value;
 const pivot=[U.pan.value,U.lift.value],roll=U.bank.value;
 U.cloudEye.value.set(.9*U.yaw.value+.05*time*.3,1.86+(program===programs.beyond&&route===JOURNEY?1.2*smooth(clock,125,255):0)+.35*smooth(U.tilt.value,.1,1.3),.085*time);
 const rising=route===JOURNEY&&program===programs.beyond;
 const departure=rising?.18*transition(clock-192,65):0;
 U.cloudView.value.set(pivot[0],pivot[1],roll,.165*U.zoom.value/.8+U.voyageHeight.value*1.52+departure);
 // The lamp: black hole, galaxy or event, seen in the turned frame of the clouds.
 const e=U.eventPos.value,b=U.beacon.value,turned=(x,y)=>{x-=pivot[0];y-=pivot[1];return [Math.cos(roll)*x+Math.sin(roll)*y,Math.cos(roll)*y-Math.sin(roll)*x]};
 const external=U.cosmos.value.reduce((sum,w)=>sum+w,0),total=Math.max(1e-4,hole+galaxy+event+external),[ex,ey]=turned(e.x,e.y),[gx,gy]=turned(b.x,b.y);
 U.cloudSun.value.set((event*ex+galaxy*gx+external*.07*Math.sin(U.yaw.value))/total,(event*ey+galaxy*gy+external*.035)/total,.13);
 const n=U.novaLight.value,flare=1+fx[7]*U.tide.value.w,L=U.cloudLight.value;
 L.set(1.,.47,.15).multiplyScalar(1.7*Math.max(0,hole-worldWeights[5])*flare*glow*ground);
 L.x+=2.2*n.x+glow*ground*(.95*(fx[1]+fx[5])+.10*(fx[3]+fx[4]));L.y+=2.2*n.y+glow*ground*(.50*(fx[1]+fx[5])+.62*(fx[3]+fx[4]));L.z+=2.2*n.z+glow*ground*(.22*(fx[1]+fx[5])+.80*(fx[3]+fx[4]));
 const ring=.42*fx[9]*glow*ground;L.x+=.62*ring;L.y+=.78*ring;L.z+=ring;
 U.cloudGlow.value.set(.006+.012*L.x,.019+.024*L.y,.052+.060*L.z);
}
function drawClouds(){
 if(!cloudsBaked){
  const bake=mat(cloudBake);
  for(let i=0;i<128;i++){U.slice.value=(i+.5)/128;quad.material=bake;gl.setRenderTarget(cloudShapes,i);gl.render(quad,cam)}
  bake.dispose();cloudsBaked=true
 }
 const {x,y}=U.res.value,k=Math.min(.6,Math.sqrt([200000,640000,1500000][tier]/(x*y)));
 const w=Math.ceil(x*k),h=Math.ceil(y*k),fits=cloudFresh.width===w&&cloudFresh.height===h;
 for(const t of [cloudFresh,...cloudPasts])t.setSize(w,h);
 // After a cut there is nothing to build on, so the first frame gathers several samples at once.
 const cut=!fits||finished-cloudSeen>1||U.cloudEye.value.distanceTo(U.cloudEyeWas.value)>.5,rounds=cut?6:1;cloudSeen=finished;
 if(cut){U.cloudEyeWas.value.copy(U.cloudEye.value);U.cloudViewWas.value.copy(U.cloudView.value)}
 for(let i=0;i<rounds;i++){
  const n=++cloudFrame,part=(n,b)=>{let f=1,r=0;while(n){f/=b;r+=f*(n%b);n=Math.floor(n/b)}return r},j=n%16+1;
  U.cloudJitter.value.set((part(j,2)-.5)/w,(part(j,3)-.5)/h,n*.61803%1,cut?i/(i+1):.88);
  draw(cloudPass,cloudFresh);
  U.cloudPast.value=cloudPasts[n%2].texture;draw(cloudJoin,cloudPasts[1-n%2]);U.cloudLayer.value=cloudPasts[1-n%2].texture
 }
}
function finish(){
 finished++;
 const plain=U.contrast5.value===1&&U.sat5.value===1&&!U.colorMix.value&&(weights[0]===1||!U.amount.value);
 const open=U.portal.value.x>.0004||U.portal.value.y>.0005,scene=!solarOpen&&!spatial()&&(open||worldWeights[0]<.99999),whole=scene&&!plain&&$('#whole').checked;
 U.whole.value=whole?1:0;
 if(scene){const {x,y}=U.res.value;skyFrame.setSize(x,y);post.setSize(x,y);
  for(const [chain,shift] of [[gleam,2],[spill,3]])chain.forEach((t,i)=>t.setSize(Math.max(1,x>>i+shift),Math.max(1,y>>i+shift)))}
 const target=scene?skyFrame:null;
 if(plain||whole)draw(final,target);
 else {draw(final,plate);draw(artistic,target)}
 if(!scene)return;
 const standing=grounds.filter(id=>worldWeights[id]>.0001||open&&nextWorld[activeWorld]===id);
 if([1,2,5,11,...standing].some(id=>worldWeights[id]>.0001||open&&nextWorld[activeWorld]===id)){
  reliefs.shape(tier);placeLamp();
  if(profiled&&standing.length)traceSkylines(standing)
 }
 if(worldWeights[6]>.0001||open&&nextWorld[activeWorld]===6)drawClouds();
 soften(skyFrame);drawWorlds(post,worldWeights);passInFront(post);drawIce(post,worldWeights[5]);
 const view=open?throughPortal():post;
 U.src.value=view.texture;draw(highlights,gleam[0]);
 draw(skylineGlow,spill[0]);
 for(const chain of [gleam,spill])for(let i=1;i<chain.length;i++){U.src.value=chain[i-1].texture;draw(blur,chain[i])}
 // The sky is composited by now, so its buffer holds the developed image.
 U.src.value=view.texture;draw(develop,skyFrame);
 U.src.value=skyFrame.texture;draw(smoothing,whole?plate:null);
 if(whole){U.src.value=plate.texture;draw(blur,gleam[0]);draw(artistic,null)}
}
// Fog is soft and costs most of the lens, so it renders at half resolution where float targets
// exist. The disc, stars and photon rings stay sharp.
const layered=levels[0].texture.type===T.HalfFloatType;
const fogLayers=new T.WebGLRenderTarget(1,1,{count:4,depthBuffer:false,type:levels[0].texture.type});
fogLayers.textures.forEach((v,i)=>U['fog'+i]={value:v});
const fogPass=mat('#define FOG_ONLY\n'+frag);fogPass.glslVersion=T.GLSL3;
const lens=mat((layered?'#define FOG_LAYERS\n':'')+frag), blur=mat(blurShader);
const meters=[0,1].map(()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type}));
let meterIndex=0,resetExposure=true;
const meter=mat(meterShader);
levels[0].depthTexture=new T.DepthTexture(1,1);U.zTex={value:levels[0].depthTexture};
const glare=new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type});
U.stripe={value:glare.texture};
const streakPass=mat(streakPassShader);
const final=mat(finalShader);

const geology=`uniform highp sampler3D turbulence;
float ore(vec3 p){
 vec3 f=fract(p);
 return textureLod(turbulence,(floor(p)+f*f*(3.-2.*f)+.5)/96.,0.).r;
}

float microHeight(vec3 q){
 float fold=ore(q*5.4);
 float chips=ore(q*14.+fold*.45);
 float seam=abs(ore(q*3.2+vec3(fold*.57,ore(q*2.7)*.35,fold*.29))-.49);
 return .035*fold+.019*chips+.005*ore(q*51.)-.005*(1.-smoothstep(.0,.034,seam));
}
vec3 geology(vec3 p,vec3 surface,vec3 n,vec3 eyeDir,vec3 light,float seed,float heat,float closeUp,mat3 basis){
 vec3 q=p+vec3(seed*.71,seed*.27,seed*.14);
 float px=clamp(max(length(dFdx(p)),length(dFdy(p))),.0001,2.);
 float macro=ore(q*2.7),fold=ore(q*5.4);
 float chips=mix(.5,ore(q*14.+fold),1.-smoothstep(.032,.16,px));
 float grit=mix(.5,ore(q*51.),1.-smoothstep(.008,.04,px));
 float sand=mix(.5,ore(q*188.),1.-smoothstep(.002,.012,px));
 float bed=dot(p,normalize(vec3(.4*sin(seed),1.,.34)))+.127*macro+.049*fold+.012*chips;
 float fineLayer=(1.-smoothstep(.009,.058,px))*(.5+.5*sin(bed*67.+seed));
 float mineral=smoothstep(.57,.84,fold*.54+macro*.32+chips*.14);
 float seam=abs(ore(q*3.2+vec3(fold*.57,macro*.35,fold*.29))-.49);
 float fissure=(1.-smoothstep(.003,.026+px*.31,seam))*(1.-smoothstep(.024,.125,px));
 float rim=(1.-smoothstep(.0,.039,abs(seam-.052)))*(1.-smoothstep(.015,.055,px));
 float pit=0.,lip=0.;
 if(closeUp>.5){
   vec3 grid=q*6.8+vec3(fold*.16);
   vec3 cell=floor(grid);
   vec3 center=vec3(ore(cell),ore(cell+13.),ore(cell-16.))*.32+.34;
   float d=length(fract(grid)-center)/(.16+.174*ore(cell+30.));
   float mask=1.-smoothstep(.018,.056,px);
   pit=(1.-smoothstep(.39,1.,d))*mask;
   lip=(1.-smoothstep(.0,.26,abs(d-1.)))*mask;
 }
 float relief=.045*fold+.026*chips+.009*grit+.0038*sand+.0028*fineLayer-.013*fissure+.0032*rim-.014*pit+.006*lip;
 vec3 dx=dFdx(surface),dy=dFdy(surface);
 vec3 sx=cross(dy,n),sy=cross(n,dx);
 float det=dot(dx,sx);
 vec3 slope=(dFdx(relief)*sx+dFdy(relief)*sy)*sign(det)/max(1.e-9,abs(det));
 vec3 normal=normalize(n-slope/(1.+.67*length(slope)));
 float occlusion=clamp(.65+.41*chips+.16*grit-.71*fissure-.51*pit,.12,1.);
 vec3 stone=mix(vec3(.069,.076,.094),vec3(.245,.148,.092),smoothstep(.22,.77,macro));
 stone=mix(stone,vec3(.32,.33,.31),min(1.,.78*mineral+.22*rim+.27*lip));
 stone*=.38+.52*grit+.34*sand+.4*chips+.26*fineLayer;
 
 if(closeUp>.5){
   float d=clamp(px*.65,.0035,.025);
   vec3 u=vec3(d,0.,0.);
   vec3 g=vec3(microHeight(q+u)-microHeight(q-u),microHeight(q+u.yxz)-microHeight(q-u.yxz),microHeight(q+u.zyx)-microHeight(q-u.zyx))/(2.*d);
   g=basis*g;g-=dot(g,n)*n;
   normal=normalize(n-g/(1.+.8*length(g)));
 }
 float diffuse=max(0.,dot(normal,light));
 float edge=pow(1.-clamp(dot(n,eyeDir),0.,1.),2.7);
 vec3 halfDir=normalize(light+eyeDir);
 float rough=clamp(.8-.33*mineral+.16*(grit-.5)+.2*px,.38,.98);
 float spec=pow(max(0.,dot(normal,halfDir)),mix(74.,6.,rough))*(.12+.47*mineral);
 vec3 bounce=vec3(.115,.155,.235)*(.61+.39*max(0.,normal.y));
 vec3 c=stone*occlusion*(bounce+vec3(3.1,1.54,.79)*diffuse);
 c+=vec3(1.,.65,.32)*occlusion*(spec*diffuse+.64*edge*diffuse);
 c+=vec3(1.,.152,.019)*heat*pow(fissure,2.7)*.62*smoothstep(.24,.74,fold)*(.32+grit*.88);
 return c;
}
`;
lens.depthWrite=false;
const count=3800,capacity=count*8, rock=new T.IcosahedronGeometry(1,1);
const belt=new T.InstancedMesh(rock,new T.ShaderMaterial({
 uniforms:U,transparent:true,
 vertexShader:`
 uniform vec2 res; uniform float zoom,pan,lift,bank;
 varying vec3 local,lit,stonePos;varying float rockSeed,fade,ember;
 void main(){
  float seed=instanceColor.x;
  vec3 shape=position*(.86+.15*sin(dot(position,vec3(6.,4.,3.))+seed)+.12*cos(position.y*9.+seed*4.));
  vec3 pt=(instanceMatrix*vec4(shape,1.)).xyz;
  stonePos=shape;rockSeed=seed;local=mat3(instanceMatrix)*shape/max(.00001,length(instanceMatrix[0].xyz));
  lit=normalize(-instanceMatrix[3].xyz);
  fade=instanceColor.y;ember=instanceColor.z;
  vec2 p=pt.xy*zoom/12.8;
  p=mat2(cos(bank),sin(bank),-sin(bank),cos(bank))*p+vec2(pan,lift);
  gl_Position=vec4(2.*p*min(res.y,res.x*1.12)/res,-pt.z/24.,1.);
 }`,
 fragmentShader:geology+`varying vec3 local,lit,stonePos;varying float rockSeed,fade,ember;
 void main(){
  vec3 n=normalize(cross(dFdx(local),dFdy(local)));
  float diffuse=max(0.,dot(n,lit));
  float rim=pow(1.-abs(n.z),2.)*max(0.,dot(n.xy,lit.xy));
  vec3 c=geology(stonePos,local,n,vec3(0.,0.,1.),lit,rockSeed,ember,0.,mat3(1.))+vec3(.38,.17,.07)*rim;
  float heat=clamp(ember,0.,1.);
  float edge=pow(1.-abs(n.z),1.35);
  float incandescent=heat*heat*(.18+edge*2.+diffuse*.7)+pow(heat,5.)*3.;
  // Molten patches between cooler crust.
  float melt=.42*ore(stonePos*4.+rockSeed)+.36*ore(stonePos*11.+rockSeed)+.22*ore(stonePos*27.);
  incandescent*=.25+2.6*melt*melt;
  c+=mix(vec3(1.,.07,.006),vec3(1.,.55,.18),pow(heat*(.62+.7*melt),3.))*incandescent*1.95;
  gl_FragColor=vec4(c,fade);
 }`
}),capacity);
belt.frustumCulled=false;
const fragments=Array.from({length:count},(_,i)=>{
 const group=i%5, ridge=[5.7,7.85,8.3,10.6,12.3][group], a=rand()*6.283;
 return {r:ridge+(rand()+rand()-1)*(group===2?2.3:.56),a,
 tilt:[.12,-.09,.025,.085,-.055][group]+(rand()-.5)*.084,
 node:group*1.74,sz:.009+.016*rand()+.127*rand()**19,
 spin:rand()*1.6,seed:rand()*99,ember:rand()**16*2.4}
});
const piece=new T.Object3D(),color=new T.Color();
// Where each row of the ray table passes a value of 1/r. The search below starts between the
// answers of its two rows instead of scanning the whole width.
const goals=512,starts=new Uint16Array((goals+1)*H);
for(let j=0;j<H;j++)for(let k=goals,x=0;k>=0;k--){
 while(x<W-2&&table[x+1+W*j]>k/goals)x++;
 starts[k+(goals+1)*j]=x
}
// Invert the ray table for the primary image of each fragment.
function impact(r,phi){
 const row=phi*511/12,j=Math.floor(row),t=row-j,inv=1-t,offset=j*W,goal=1/r;
 let lo=0,hi=W-1;
 if(goal<1){
  const k=Math.floor(goal*goals)+(goals+1)*j,next=k+goals+1;
  lo=Math.min(starts[k+1],starts[next+1]);hi=Math.max(starts[k],starts[next])+1
 }
 while(hi-lo>1){
  const mid=(lo+hi)>>1,i=offset+mid;
  if(table[i]*inv+table[i+W]*t>goal)lo=mid;
  else hi=mid;
 }
 const i=offset+lo,left=table[i]*inv+table[i+W]*t;
 const right=table[i+1]*inv+table[i+1+W]*t;
 const q=(lo+(left-goal)/Math.max(1e-9,left-right))*2/(W-1)-1;
 return bc+q*Math.abs(q)*(q<0?bc:48)
}
// Integrate angular velocity along a slowly decaying orbit, independently of display rate.
const smooth=T.MathUtils.smoothstep;
function omegaAt(r){
 return 4.8*(1+.72*smooth(8-r,0,6.8))/r**1.5
}
// Apply the strain after tumbling so the material stays attached to the stone.
// The two transverse axes contract to preserve volume.
function stretchAlong(obj,dx,dy,factor){
 const m=obj.matrix.elements,thin=1/Math.sqrt(factor);
 const k=(factor-thin)/Math.max(1e-10,dx*dx+dy*dy);
 for(let i=0;i<12;i+=4){
  const axial=k*(dx*m[i]+dy*m[i+1]);
  m[i]=thin*m[i]+dx*axial;m[i+1]=thin*m[i+1]+dy*axial;m[i+2]*=thin;
 }
}
for(const f of fragments){
 f.life=30+f.r*3.2+rand()*12;f.start=rand();
 f.limit=f.sz>.076?3:f.sz>.036?2:f.sz>.021?1:0;
 f.breaks=[.69+rand()*.07,.81+rand()*.045,.90+rand()*.025];
 f.arc=new Float32Array(257);
 for(let i=1;i<=256;i++){
  const radius=f.r-(f.r-1)*((i-.5)/256)**3;
  f.arc[i]=f.arc[i-1]+f.life*omegaAt(radius)/256;
 }
}
const glowGeometry=new T.BufferGeometry(),sparks=new Float32Array(capacity*3),energies=new Float32Array(capacity*2);
glowGeometry.setAttribute('position',new T.BufferAttribute(sparks,3));
glowGeometry.setAttribute('energy',new T.BufferAttribute(energies,2));
const glow=new T.Points(glowGeometry,new T.ShaderMaterial({
 uniforms:U,transparent:true,depthWrite:false,depthTest:false,blending:T.AdditiveBlending,
 vertexShader:`
 uniform vec2 res; uniform float zoom,pan,lift,bank;
 attribute vec2 energy; varying float intensity;
 void main(){
  float scale=min(res.y,res.x*1.12);
  vec2 p=position.xy*zoom/12.8;
  p=mat2(cos(bank),sin(bank),-sin(bank),cos(bank))*p+vec2(pan,lift);
  gl_Position=vec4(2.*p*scale/res,0.,1.);
  float radius=energy.x*scale*zoom/12.8;
  gl_PointSize=clamp(10.*radius,5.,96.);
  intensity=energy.y*min(1.,radius*radius*2.);
 }`,
 fragmentShader:`varying float intensity;
 void main(){vec2 p=gl_PointCoord-.5;float q=dot(p,p);
 gl_FragColor=vec4(vec3(1.,.24,.028)*intensity*(.63*exp(-q*29.)+.6*exp(-q*150.)),1.);}`
}));
glow.frustumCulled=false;
const trailMax=80000;
function wakeLayer(smoke){
 const geo=new T.BufferGeometry(),xyz=new Float32Array(3*trailMax),data=new Float32Array(4*trailMax);
 geo.setAttribute('position',new T.BufferAttribute(xyz,3).setUsage(T.DynamicDrawUsage));
 geo.setAttribute('payload',new T.BufferAttribute(data,4).setUsage(T.DynamicDrawUsage));
 const obj=new T.Points(geo,new T.ShaderMaterial({
  uniforms:U,transparent:true,depthWrite:false,depthTest:false,
  blending:smoke?T.NormalBlending:T.AdditiveBlending,
  vertexShader:`
  uniform vec2 res; uniform float zoom,pan,lift,bank;
  attribute vec4 payload;varying vec3 info;
  void main(){
   float scale=min(res.y,res.x*1.12);
   vec2 p=position.xy*zoom/12.8;
   p=mat2(cos(bank),sin(bank),-sin(bank),cos(bank))*p+vec2(pan,lift);
   gl_Position=vec4(2.*p*scale/res,0.,1.);
   float pixels=payload.x*scale*zoom/12.8;
   gl_PointSize=clamp(pixels,2.4,118.);
   info=payload.yzw;info.x*=min(1.,pixels/2.4);
  }`,
  fragmentShader:smoke?`
  uniform sampler2D noise; uniform float time,bank;
  varying vec3 info;
  void main(){
   vec2 p=gl_PointCoord-.5;p.y=-p.y;
   float t=info.y;
   float a=bank+t*2.7;
   vec2 q=mat2(cos(a),-sin(a),sin(a),cos(a))*p*4.+vec2(info.z,t*2.);
   float w=texture2D(noise,q/512.).r;
   float n=.6*w+.27*texture2D(noise,(q*2.4+w)/512.).r+.13*texture2D(noise,q*6./512.).r;
   float v=exp(-dot(p,p)*17.)*smoothstep(.0,.32,n)*(.16+n*1.48);
   vec3 tint=mix(vec3(1.7,.32,.034),vec3(.23,.095,.052),smoothstep(.0,.69,t));
   gl_FragColor=vec4(tint*(.48+n),v*info.x);
  }`:`
  varying vec3 info;
  void main(){
   vec2 p=gl_PointCoord-.5;
   vec3 tint=mix(vec3(1.,.66,.19),vec3(1.,.078,.005),sqrt(info.y));
   gl_FragColor=vec4(tint*info.x*(exp(-dot(p,p)*26.)+.14*exp(-dot(p,p)*10.)),1.);
  }`
 }));
 obj.frustumCulled=false;
 let count=0;
 return {
  add(x,y,z,size,power,life,key){
   if(count>=trailMax||power<.0005)return;
   let i=count*3,j=count*4;xyz[i]=x;xyz[i+1]=y;xyz[i+2]=z;
   data[j]=size;data[j+1]=power;data[j+2]=life;data[j+3]=key;count++;
  },
  render(){
   geo.setDrawRange(0,count);
   for(const a of Object.values(geo.attributes)){
    a.clearUpdateRanges();a.addUpdateRange(0,count*a.itemSize);a.needsUpdate=true
   }
   if(count)gl.render(obj,cam);count=0
  }
 }
}
const fumes=wakeLayer(true),cinders=wakeLayer(false);
// Emit in the orbital frame. Over time, loosen the wake and entrain it in the rotating gas.
function length2(x,y){return Math.sqrt(x*x+y*y)}
// Some 27000 particles per frame go through here, so sine and falloff come from tables.
const waveSize=4096,waveScale=waveSize/(2*Math.PI),waveTable=Float32Array.from({length:waveSize+1},(_,i)=>Math.sin(i/waveScale));
const fallTable=Float32Array.from({length:1026},(_,i)=>Math.max(0,1-i/1024)**1.55);
function sine(x){x*=waveScale;const i=Math.floor(x),k=i&waveSize-1;return waveTable[k]+(waveTable[k+1]-waveTable[k])*(x-i)}
function wake(f,child,age,r,a,up,sz,heat,fade,time,ct,st){
 const strength=smooth(sz,.009,.038)*smooth(heat,.12,.76);
 if(strength<.004)return;
 const key=f.seed+child*13.7,omega=omegaAt(r),quarter=Math.PI/2;
 const inward=3*(f.r-1)*age*age/f.life;
 const n=tier===0?6:sz>.027?21:10;
 const travel=Math.min(3.45,2.1/omega),clock=time/(travel*.53)+key,twinkle=time*9;
 for(let i=0;i<n*2;i++){
  const smoke=i<n;
  const phase=smoke?(i+.35)/n:((i-n)/n+clock)%1;
  const fall=phase*1024,cell=fall|0;
  const power=strength*fade*(fallTable[cell]+(fallTable[cell+1]-fallTable[cell])*(fall-cell));
  // Match wakeLayer.add's minimum energy before projecting a particle.
  if(power*(smoke?.34:3.6)<.0005)continue;
  const lag=phase*travel*(smoke?1:.53);
  const scatter=smoke?key:Math.floor(clock+(i-n)/n)+i*4.73+key;
  const turbulence=sine(scatter*3.1+(time-lag)*2.1);
  const separation=lag*(smoke?.32:.5+.22*sine(scatter));
  const released=r+inward*lag;
  let rr=r+inward*separation+lag*.09*turbulence,aa=a-omega*separation*(1+.12*lag)+.032*turbulence*lag;
  const entrain=smoke?smooth(phase,.12,.92):0;
  if(entrain>0){
   const gasRadius=Math.max(1.35,Math.cbrt(Math.max(0,released*Math.sqrt(released)-1.55*lag)**2));
   rr+=(gasRadius-r-inward*separation)*entrain*.65;
   aa+=entrain*.24*(4.9*Math.log(released/gasRadius)-omega*lag)
  }
  if(rr<1.04)continue;
  const ang=aa-U.yaw.value;
  const height=rr*f.tilt*sine(aa+f.node)+up+lag*(.09*sine(scatter*7.+time-lag)+.035);
  const z=rr*sine(ang),x=rr*sine(ang+quarter),y=height*ct-z*st,d=z*ct+height*st;
  const len=length2(x,y);
  if(len<.01)continue;
  const k=impact(length2(rr,height),Math.atan2(len,d))/len;
  if(smoke)fumes.add(x*k,y*k,d,sz*4+.125+phase*.84,power*.34,phase,key);
  else cinders.add(x*k,y*k,d,.027+.026*(1+sine(scatter*34.)),power*3.6*(.76+.24*sine(twinkle+scatter+quarter)),phase,key);
 }
}


// Three.js otherwise uploads every reserved slot, including unused children.
function uploadActive(attr,count){
 attr.clearUpdateRanges();
 if(!count)return;
 attr.addUpdateRange(0,count*attr.itemSize);
 attr.needsUpdate=true;
}
function drawBelt(){
 let time=U.time.value,tilt=U.tilt.value,ct=Math.cos(tilt),st=Math.sin(tilt),num=0,hot=0;
 const limit=tier===0?2000:fragments.length;
 for(let index=0;index<limit;index++){
  const f=fragments[index];
  let cycle=f.start+time/f.life,age=cycle%1,idx=Math.floor(age*256);
  let angle=f.a+Math.floor(cycle)*2.39996+T.MathUtils.lerp(f.arc[idx],f.arc[idx+1],age*256-idx);
  let radius=f.r-(f.r-1)*age**3;
  let stage=0;
  while(stage<f.limit&&age>f.breaks[stage])stage++;
  const burn=smooth(age,f.breaks[0]-.10,.966);
  for(let child=0;child<(1<<stage);child++){
   let radiusOffset=0,drift=0,up=0,sz=f.sz,spin=0,seed=f.seed,flare=0;
   for(let j=0;j<stage;j++){
    const elapsed=(age-f.breaks[j])*f.life,sign=(child>>j)&1?1:-1;
    const spread=smooth(elapsed,0,1.15),kick=(.42+.2*Math.sin(seed))*sign;
    // Both halves start at the parent's position. The inner half gains orbital phase.
    let delta=sz*kick*spread;
    radiusOffset+=delta*(1+.07*elapsed);
    drift-=delta*(.86+.25*elapsed)*3.2/Math.pow(Math.max(2,radius),1.85);
    up+=delta*Math.sin(seed*5+j)*1.7;
    spin+=elapsed*kick*1.6;
    if(sign>0)seed+=spread*(j+1)*1.87;
    sz*=sign>0?.68*spread:1.-.24*spread;
    flare+=Math.sin(Math.PI*Math.min(1,elapsed/1.1));
   }
   let r=radius+radiusOffset,a=angle+drift,ang=a-U.yaw.value;
   if(r<1.035||sz<.001)continue;
   let height=r*f.tilt*Math.sin(a+f.node)+up,z=r*Math.sin(ang),x=r*Math.cos(ang),y=height*ct-z*st,depth=z*ct+height*st;
   let len=length2(x,y);
   let fade=(1-.93*U.immersion.value)*smooth(height,-.45,.38)*.96*smooth(age,0,.035)*smooth(r,1.055,1.87)*(1.-smooth(age,.975,1.));
   if(fade<.01||len<.001)continue;
   let b=impact(length2(r,height),Math.atan2(len,depth));
   sz*=1.-.72*smooth(age,.925,1.);
   piece.position.set(x*b/len,y*b/len,depth);
   piece.rotation.set(f.seed+time*f.spin+spin,a*2.+spin,time*.24+f.seed);
   piece.scale.set(sz,sz*(.54+.23*Math.sin(seed)),sz*.79);
   piece.updateMatrix();
   if(r<8){
    // Project a short step through the same lens, keeping camera motion out of the strain.
    const da=.004,rr=r-da*3*(f.r-1)*age*age/(f.life*omegaAt(r));
    const hh=rr*f.tilt*Math.sin(a+da+f.node)+up;
    const xx=rr*Math.cos(ang+da),zz=rr*Math.sin(ang+da),yy=hh*ct-zz*st;
    const ll=length2(xx,yy),dd=zz*ct+hh*st;
    if(ll>.001){
     const k=impact(length2(rr,hh),Math.atan2(ll,dd))/ll;
     const dx=xx*k-piece.position.x,dy=yy*k-piece.position.y;
     const strain=smooth(8-r,0,6.8);
     stretchAlong(piece,dx,dy,1+3.8*strain*strain*smooth(length2(dx,dy),0,.003));
    }
   }
   belt.setMatrixAt(num,piece.matrix);
   let heat=smooth(r,1.05,2.4)*burn*(.86+.12*Math.sin(seed+time*3.))+.16*flare;
   belt.setColorAt(num++,color.setRGB(seed,fade,heat));
   if(heat>.08){
    wake(f,child,age,r,a,up,sz,heat,fade,time,ct,st);
    piece.position.toArray(sparks,hot*3);
    energies[hot*2]=sz;energies[hot*2+1]=fade*heat*heat*1.19;hot++
   }
  }
 }
 belt.count=num;
 uploadActive(belt.instanceMatrix,num);
 uploadActive(belt.instanceColor,num);
 glowGeometry.setDrawRange(0,hot);
 uploadActive(glowGeometry.attributes.position,hot);
 uploadActive(glowGeometry.attributes.energy,hot);
 gl.autoClear=false;fumes.render();cinders.render();gl.render(belt,cam);gl.render(glow,cam);gl.autoClear=true;
}

const windowed=(t,a,b,c,d)=>smooth(t,a,b)*(1-smooth(t,c,d));
const HUniforms={...U,sectionTime:{value:0}};

// Local foreground arc. At the near side (+Z), increasing azimuth moves
// toward -X. Trace back from closest approach with a slowly increasing
// radius. Camera travel supplies the separate perspective depth.
const foregroundOrbit=`
 vec2 foreground(float x,float y,float dt,float rate,float tilt){
  float r=14.+dt*.055;
  float a=asin(x/14.)+rate*log(1.+.085*dt)/.085;
  return vec2(r*sin(a),y+(sqrt(196.-x*x)-r*cos(a))*sin(tilt));
 }
`;
// Integrate the shutter over projected velocities, with a circle of confusion based on depth.
const closeGeo=new T.InstancedBufferGeometry();
const plane=new T.PlaneGeometry(2,2);
closeGeo.setAttribute('position',plane.attributes.position);closeGeo.setIndex(plane.index);
closeGeo.setAttribute('orbit',new T.InstancedBufferAttribute(Float32Array.from({length:2300*4},()=>rand()),4));
const flyBy=new T.Mesh(closeGeo,new T.ShaderMaterial({uniforms:HUniforms,transparent:true,depthWrite:false,depthTest:false,
 vertexShader:`
 uniform vec2 res; uniform float sectionTime,shutter,bank,tilt;
 ${foregroundOrbit}
 attribute vec4 orbit; varying vec2 uvRock,velocity;
 varying float alpha,phase,defocus,rockID;
 void main(){
 float t=sectionTime;
 float depth=2.+orbit.z*22.-(t-14.)*1.27;
 float dur=clamp((t-13.)*.42,0.,1.)*clamp((32.-t)*.4,0.,1.);
 float x=16.*(orbit.x-.5),y=3.8*(orbit.y-.5)+.28*sin(orbit.w*47.);
 float dt=depth/1.27,rate=.021+.007*orbit.w;
 mat2 roll=mat2(cos(bank),sin(bank),-sin(bank),cos(bank));
 vec2 xy=roll*foreground(x,y,dt,rate,tilt);
 vec2 motion=roll*foreground(x,y,dt-.023,rate,tilt)-xy;
 float z=max(.25,depth);
 float radius=.011+.057*pow(orbit.w,6.);
 radius/=sqrt(1.+pow(radius/(.018*z),2.));
 vec2 p=xy/z;
 float stretch=1.+.42*(1.-smoothstep(.2,12.,dt));
 vec2 axis=normalize(motion);
 float thin=inversesqrt(stretch);
 mat2 strain=mat2(thin)+(stretch-thin)*outerProduct(axis,axis);
 velocity=inverse(strain)*(shutter*(motion+p*1.27*.023)/radius);
 defocus=.33*(1.-smoothstep(.15,2.,z));
 uvRock=position.xy*(1.55+abs(velocity)*.52+defocus);
 rockID=orbit.z*321.;phase=rockID+t*(orbit.x-.5);
 alpha=dur*smoothstep(.22,1.,depth)*(1.-smoothstep(11.,19.,depth));
 gl_Position=vec4((p+strain*uvRock*radius/z)*min(res.y,res.x*1.12)*2./res,0.,1.);
 if(alpha<=0.)gl_Position=vec4(3.,3.,1.,1.);
 }`,
 fragmentShader:geology+`
 varying vec2 uvRock,velocity;varying float alpha,phase,defocus,rockID;
 uniform int tier;
 void main(){
 vec3 total=vec3(0.);float coverage=0.;
 mat2 spin=mat2(cos(phase),sin(phase),-sin(phase),cos(phase));
 vec2 center=spin*uvRock;
 vec3 uvw=vec3(center,sqrt(max(.0,1.-dot(center,center))));
 vec3 viewN=normalize(vec3(uvRock,max(.025,uvw.z)));
 vec3 lit=normalize(vec3(.78,.45,-.12));
 vec3 shade=geology(uvw,vec3(uvRock,uvw.z),viewN,vec3(0.,0.,1.),lit,rockID,0.,0.,mat3(1.));shade=mix(shade,vec3(.023,.017,.016)+vec3(.28,.124,.063)*max(0.,dot(viewN,lit)),smoothstep(.03,.31,defocus));
 
 int steps=tier==0?3:(tier==1?6:10);
 for(int j=0;j<10;j++){
 if(j>=steps)break;
 float t=(float(j)+.5)/float(steps);
 vec2 p=uvRock+(t-.5)*velocity+vec2(cos(31.*t),sin(31.*t))*defocus;
 p=spin*p;p.y*=1.24;
 float h=ore(vec3(p*2.,rockID)),r=length(p)+.43*(h-.5)+.14*(ore(vec3(p*6.,rockID))-.5);
 float w=1.-smoothstep(.88,1.04,r);coverage+=w;
 total+=w*shade;
 }
 gl_FragColor=vec4(total/max(.01,coverage),alpha*coverage/float(steps));
 }`
}));
flyBy.frustumCulled=false;
function transit(t){
 if(t<=13||t>=32)return;
 HUniforms.sectionTime.value=t;
 closeGeo.instanceCount=[700,1450,2300][tier];
 gl.autoClear=false;gl.render(flyBy,cam);gl.autoClear=true
}


// Perspective particles near the observer. Each particle occupies a fixed point in
// the moving dust stream, independent of the lensed celestial sphere.
const dustField=new T.BufferGeometry();
const seeds=Float32Array.from({length:13500*3},()=>rand());
dustField.setAttribute('position',new T.BufferAttribute(seeds,3));
const motes=new T.Points(dustField,new T.ShaderMaterial({
 uniforms:HUniforms,depthWrite:false,depthTest:false,transparent:true,blending:T.AdditiveBlending,
 vertexShader:`
 uniform vec2 res; uniform float sectionTime,immersion,bank,tilt;
 ${foregroundOrbit}
 varying vec3 hue;
 void main(){
 float t=sectionTime;
 float v=fract(position.z-t*.072);
 float depth=.25+v*15.;
 vec2 xy=(position.xy-.5)*vec2(23.,9.);
 xy=foreground(xy.x,xy.y,depth/1.08,.026,tilt);
 xy.y+=.36*cos(t*.35+xy.x*.38+position.z*33.)-tilt*7.;
 vec2 p=mat2(cos(bank),sin(bank),-sin(bank),cos(bank))*xy/depth;
 float pixel=min(res.y,res.x*1.12);
 gl_Position=vec4(2.*p*pixel/res,0.,1.);
 float id=fract(position.z*793.);
 float strength=(.08+1.24*immersion)*smoothstep(9.,12.,t)*(1.-smoothstep(64.,68.,t))*(.09+pow(id,7.)*1.7)*smoothstep(.0,.1,v)*(1.-smoothstep(.52,1.,v));
 strength*=.6+.4*sin(2.6*t+position.y*613.);
 gl_PointSize=clamp(pixel*(.003+.012*id*id)/depth,1.3,14.);
 hue=mix(vec3(1.,.24,.058),vec3(1.,.81,.46),id)*strength;
 }`,
 fragmentShader:`varying vec3 hue;void main(){vec2 p=gl_PointCoord-.5;gl_FragColor=vec4(hue*exp(-dot(p,p)*14.),1.);}`
}));
motes.frustumCulled=false;
const probeScene=new T.Scene(),eye=new T.PerspectiveCamera(54,1,.05,120);
const probe=new T.Group();
const foil=new T.MeshStandardMaterial({color:0xb5853e,metalness:.43,roughness:.48}),
 white=new T.MeshStandardMaterial({color:0xc2c9ca,metalness:.18,roughness:.51}),
 frameMetal=new T.MeshStandardMaterial({color:0x555861,metalness:.47,roughness:.45}),
 solar=new T.MeshStandardMaterial({color:0x1f447c,emissive:0x061021,metalness:.23,roughness:.38});
function attach(geo,m,x,y,z){
 let o=new T.Mesh(geo,m);o.position.set(x,y,z);probe.add(o);return o
}
function part(x,y,z,w,h,d,m){return attach(new T.BoxGeometry(w,h,d),m,x,y,z)}
part(0,0,0,.49,.5,.5,foil);
part(0,-.275,0,.55,.055,.55,white);part(0,.271,0,.55,.05,.55,frameMetal);
for(let s of [-1,1]){
 part(.44*s,0,0,.48,.054,.055,white);
 for(let j=0;j<3;j++){
  const x=s*(.88+j*.57);
  part(x,0,0,.555,.79,.031,frameMetal);
  for(let k=0;k<4;k++)for(let l=0;l<2;l++)part(x+(l-.5)*.255,(k-1.5)*.185,.023,.24,.167,.017,solar);
 }
}
attach(new T.CylinderGeometry(.053,.081,.29,10),frameMetal,0,.409,0);
const dish=attach(new T.SphereGeometry(.53,36,16,0,Math.PI*2,2.1,Math.PI-2.1),white,0,1.04,0);
dish.material.side=T.DoubleSide;
attach(new T.CylinderGeometry(.012,.012,.39,8),white,0,.71,0);
attach(new T.CylinderGeometry(.042,.035,.065,8),foil,0,.91,0);
part(.19,-.66,0,.012,.84,.014,white);
const beacon=attach(new T.SphereGeometry(.035,10,6),new T.MeshBasicMaterial({color:0xff9f64}),.19,-1.09,0);
const amber=new T.DirectionalLight(0xffbd81,4);amber.position.set(-5,3,-2);
const skylight=new T.HemisphereLight(0xbcd9ff,0xd1936d,1.16);
probeScene.add(probe,amber,skylight);
function flyProbe(t){
 const offset=16.8-t;
 probe.visible=t>3&&offset>0;
 if(!probe.visible)return false;
 const k=smooth(t,3,7);
 probe.scale.setScalar(.145*k);
 probe.position.set(.84+.075*offset,-.16-.11*offset,-.71*offset);
 probe.rotation.set(.37,.45+offset*.075,-.48+.034*offset);
 beacon.material.color.setRGB(1.,.18,.03).multiplyScalar(.5+14*Math.pow(Math.max(0,Math.cos(4.4*t)),22));
 return true
}

function nearField(t){
 HUniforms.sectionTime.value=t;
 gl.autoClear=false;
 if(t>9&&t<68){
 dustField.setDrawRange(0,[3900,8700,13500][tier]);
 gl.render(motes,cam)
 }
 eye.aspect=U.res.value.x/U.res.value.y;eye.updateProjectionMatrix();eye.rotation.z=-U.bank.value;
 if(flyProbe(t)){gl.clearDepth();gl.render(probeScene,eye)}
 gl.autoClear=true;
}

const movingRocks=fragments.filter(f=>f.sz>.129).slice(0,5);
function stir(t){
 movingRocks.forEach((f,i)=>{
 const cyc=f.start+t/f.life,age=cyc%1,j=Math.floor(age*256);
 const a=f.a+Math.floor(cyc)*2.39996+T.MathUtils.lerp(f.arc[j],f.arc[j+1],age*256-j);
 const r=f.r-(f.r-1)*age**3;
 U.disturbers.value[i].set(r*Math.cos(a-U.yaw.value),r*f.tilt*Math.sin(a+f.node),r*Math.sin(a-U.yaw.value),windowed(age,0,.07,.8,.99));
 });
}
let recordingLock=false;let tier=1;
let pixelScale=1;function size(){
 const ratio=[innerWidth/innerHeight,16/9,21/9,9/16][+$('#aspect8').value];
 const width=Math.min(innerWidth,innerHeight*ratio),height=width/ratio;
 canvas.style.width=width+'px';canvas.style.height=height+'px';
 if(typeof recordingLock!=='undefined'&&recordingLock)return;
 resizeBuffers(...resolution(width,height,tier,devicePixelRatio,pixelScale))}
function resizeBuffers(w,h){
 gl.setSize(w,h,false);plate.setSize(w,h);glare.setSize(Math.max(1,w>>3),Math.max(1,h>>3));
 if(layered){const k=Math.min(.5,Math.sqrt(2100000/(w*h)));fogLayers.setSize(Math.ceil(w*k),Math.ceil(h*k))}
 U.res.value.set(w,h);levels.forEach((t,i)=>t.setSize(Math.max(1,w>>i),Math.max(1,h>>i)));dirty=true
}
function draw(m,t,layer=0){quad.material=m;gl.setRenderTarget(t,layer);gl.render(quad,cam)}
const reliefs=createReliefs(gl,U,mat,draw);
let dirty=true,playing=true,speed=1,e=.16,y=0,z=1,last=0,drag=null;
let flight=true,clock=0,entry=null,elapsed=0,base=0;
function manual(){
 if(dream)dreamOff();
 if(!flight)return;
 if(route>=JOURNEY){if(route===JOURNEY)selectedWorld=activeWorld;route=6;describe();pickWorld(selectedWorld,false)}
 e=U.tilt.value;y=U.yaw.value;z=U.zoom.value;flight=false;entry=null;dirty=true;
 $('#tour').classList.remove('active');$('#tour').setAttribute('aria-pressed','false');
}
function startTour(){
 select(-1);flight=true;$('#tour').classList.add('active');$('#tour').setAttribute('aria-pressed','true');dirty=true;
}
$('#tour').onclick=()=>{
 if(flight){manual();return}
 clock=elapsed=0;freeTime=0;base=U.yaw.value;entry=keys.map(k=>U[k].value);
 startTour();syncSound(true);if(!playing)$('#play').click();
};
let track=$('#asmr'),level=.62;const soundButton=$('#sound'),volume=$('#volume');
let audible=false;

function setGain(){
 track.volume=level*(track.id==='epic'?.42:1);
 track.preservesPitch=true;
}
setGain();
$('#mix').onchange=()=>{
 const pos=audible&&!track.paused?track.currentTime:(flight?clock%120:U.time.value%120);
 track.pause();track=$('#'+$('#mix').value);
 track.currentTime=pos;
 setGain();soundState();syncSound();
};
function soundState(){
 const listen=$('#listen');listen.querySelector('span').textContent=audible?'Ton an':'Ton aus';
 listen.setAttribute('aria-pressed',String(audible));listen.title=audible?'Ton ausschalten (M)':'Ton einschalten (M)';
 if(audible)ambience.enable();else ambience.mute();
 soundButton.classList.toggle('active',audible);
 soundButton.setAttribute('aria-pressed',String(audible));
 soundButton.title=audible?'Ton ausschalten (M)':'Ton einschalten (M)';
 volume.value=audible?Math.round(level*100):0;
}
function syncSound(jump=false){
 if(!playing||!audible||document.hidden)ambience.mute();
 track.playbackRate=speed;
 if(jump&&audible)track.currentTime=flight?clock%120:U.time.value%120;
 if(!playing||!audible||document.hidden){track.pause();return}
 if(track.paused)track.play().catch(err=>{
  if(err.name==='AbortError')return;
  audible=false;soundState();soundButton.title='Ton konnte nicht gestartet werden';
 });
}
soundButton.onclick=()=>{audible=!audible;if(!level)level=.62;setGain();soundState();syncSound(audible)};
volume.oninput=()=>{
 let off=!audible;level=+volume.value/100;setGain();audible=level>0;
 soundState();syncSound(off&&audible);
};
document.addEventListener('visibilitychange',()=>syncSound(true));
soundState();

const chapters=['Anflug','Trümmerring','Plasmaströme','Scheibendurchflug','Photonenring','Aufstieg','Polarorbit','Rückflug'];
const ts=t=>('0'+Math.floor(t/60)).slice(-2)+':'+('0'+Math.floor(t%60)).slice(-2);
chapters.forEach((n,i)=>$('#chapter').add(new Option(('0'+(i+1)).slice(-2)+'   /   '+n,i)));
function seek(t){
 entry=null;elapsed=3;clock=t%duration();freeTime=clock;U.eddyTime.value=clock/settings.viscosity;U.time.value=clock;U.streamClock.value=clock*settings.flowRate;base=0;startTour();resetExposure=true;syncSound(true);
}
$('#seek').oninput=o=>seek(+o.target.value);
$('#chapter').onchange=o=>seek(+o.target.value*15);
$('#quality').onchange=o=>{pixelScale=1;tier=+o.target.value;U.tier.value=tier;size()};
$('#jets').onclick=()=>{U.jets.value=1-U.jets.value;$('#jets').classList.toggle('active',!!U.jets.value);$('#jets').setAttribute('aria-pressed',String(!!U.jets.value));dirty=true};
size();onresize=size;
document.addEventListener('visibilitychange',()=>last=0);
// The solar system is the main menu. While it is open, the scene behind it rests.
const solarSystem=createSystem(gl,U,mat,draw),solarMenu=createMenu({spots:solarSystem.spots,visit});
const strip=createStrip(visit);
let solarOpen=false,solarTime=40,shown=false;
// The last picture stays on top and dissolves into the next one.
U.left={value:null};U.leaving={value:new T.Vector3(0,1,0)};
const dissolve=mat(dissolveShader);dissolve.transparent=true;
function keepPicture(growing=false){
 if(!shown||document.hidden)return;
 if(solarOpen)renderSystem(0);else if(spatial())render5(0,0);else renderWorld(0,flight&&route===0?clock:0);
 const copy=new T.FramebufferTexture(canvas.width,canvas.height);
 copy.minFilter=copy.magFilter=T.LinearFilter;
 gl.setRenderTarget(null);gl.copyFramebufferToTexture(copy);
 U.left.value?.dispose();U.left.value=copy;U.leaving.value.set(1,1,growing?1:0);dirty=true
}
function fadePicture(dt){
 const v=U.leaving.value;
 if(!U.left.value)return;
 v.x-=dt/1.3;v.y*=Math.exp(.55*v.z*dt);
 if(v.x<=0){U.left.value.dispose();U.left.value=null;v.x=0;return}
 gl.autoClear=false;draw(dissolve,null);gl.autoClear=true;dirty=true
}
const still=Array.from({length:worldNames.length},(_,i)=>i?0:1),silent=Array.from({length:20},(_,i)=>i?0:1),plain=new Float32Array([1,0,0,0,0,0,0,0,0]);
function renderSystem(dt){
 // From afar the planets do without displacement maps. They are usually ready long before a visit.
 if(solarMenu.zoom.focus?.distance||!('requestIdleCallback' in window))reliefs.shape(tier);
 solarTime+=Math.min(dt,.1);
 const {zoom,sway}=solarMenu;
 solarMenu.update(Math.min(dt,.1),canvas.clientWidth,canvas.clientHeight);
 if(!solarOpen)return;
 solarSystem.render(levels[0],{time:solarTime,focus:zoom.focus,amount:zoom.amount,sway,tier});
 // The menu keeps its own neutral look, whatever style the scene behind it wears.
 const borrowed=['focus','shutter','pan','lift','colorMix','styles','rays','lens5','bloom5'].map(k=>[U[k],U[k].value]),sun=solarSystem.spots[0];
 U.focus.value=U.shutter.value=U.colorMix.value=U.rays.value=0;U.styles.value=plain;
 // Beams would repeat the edge of the large sun as rings, streaks would grey the black sky.
 U.lens5.value*=.25;U.bloom5.value*=.7;
 U.pan.value=Math.max(-1,Math.min(1,sun.x-.5));U.lift.value=Math.max(-1,Math.min(1,.5-sun.y));
 develop5(dt);
 for(const [slot,value] of borrowed)slot.value=value;
 shown=true
}
function openSystem(){
 if(solarOpen)return;
 keepPicture();
 const from=bodies.find(b=>b.world===selectedWorld&&b.sky===selectedFx);
 const calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
 if(shown)solarMenu.zoom.leave(route===JOURNEY||dream?null:from,1,calm);
 else solarMenu.zoom.leave(bodies[0],.22,calm);
 solarOpen=resetExposure=true;canvas.style.opacity='1'
}
function closeSystem(growing=false){
 if(!solarOpen)return;
 keepPicture(growing);solarOpen=false;resetExposure=dirty=true
}
// Arrive at a body: its scene takes over from the start, seen by a free camera.
function visit(body){
 if(!solarOpen)keepPicture(true);
 menuState(false);menuClose(true);
 if(dream)dreamOff();cycle(false);
 launch(FREE);entry=null;
 pickWorld(body.world,false);pickFx(body.sky);
 worldWeights.fill(0);worldWeights[body.world]=1;fx.fill(0);fx[body.sky]=1;sceneFade=fxFade=1;
 eventAge[body.sky]=body.age;
 if(paletteIndex===8){palette(0);fadeColor=0;updateArt(3)}
}
function frame(now){
 requestAnimationFrame(frame);let dt=last?(now-last)/1000:0;last=now;
 if(solarOpen&&!document.hidden){
  tick5(dt);
  ambience.update(audible&&$('#ambient').checked,level,still,silent,solarTime,.4,0);
  renderSystem(dt);return
 }
 strip.mark(route===JOURNEY||dream?-1:selectedWorld,selectedFx);
 if(!document.hidden){if(sceneFade<1&&!dream&&route!==JOURNEY)dirty=true;tick5(dt);updateArt(dt);}if(document.hidden||(!playing&&!dirty))return;
 if(playing)U.time.value+=dt*speed*settings.dilation;
 if(flight){
  if(playing){if(route===JOURNEY&&shuffle&&clock+dt*speed>=duration())setProgram('infinity');freeTime+=dt*speed;clock=route===0&&audible&&!track.paused&&track.readyState>=2?track.currentTime%120:(clock+dt*speed)%duration();elapsed+=dt}
  let pose=path5(clock),t=Math.min(1,elapsed/2.6),mix=t*t*t*(10+t*(-15+6*t));
  keys.forEach((k,i)=>U[k].value=entry?T.MathUtils.lerp(entry[i],pose[i],mix):pose[i]);
  if(t===1)entry=null;
  // The Star Eater plays out beside the hole: flights keep their distance and look down on the stream.
  if(route<JOURNEY&&fx[7]>0){
   const calm={zoom:.72+.13*(1-Math.exp(-.6*U.zoom.value)),tilt:.2+.06*Math.sin(4*U.tilt.value),bank:.45*U.bank.value,pan:.25*U.pan.value,lift:.25*U.lift.value};
   for(const k in calm)U[k].value+=(calm[k]-U[k].value)*fx[7]
  }
  dirty=false;
 }else{
  let a=1-Math.exp(-dt*4.4);dirty=false;
  for(let [k,v] of Object.entries({tilt:e,yaw:y,zoom:z,bank:.128,pan:0,lift:0})){
    U[k].value+=(v-U[k].value)*a;
    if(Math.abs(U[k].value-v)>.0001)dirty=true
  }
 }
 $('#seek').value=clock;$('#seek').style.setProperty('--pos',clock/duration()*100+'%');
 $('#stamp').textContent=route===FREE||route===JOURNEY&&shuffle?ts(freeTime)+' / ∞':ts(clock)+' / '+ts(duration());$('#chapter').value=Math.floor(clock/15);
 if(spatial()){
  const k=journeyIndex(clock),world=itinerary[k][1]
  $('#journeyPart').value=k;selectedWorld=world;worldMenu(world)
  worldWeights.fill(0);worldWeights[world]=1;sceneFade=1
  fx.fill(0);fx[0]=1;fxFade=1;showFx(0)
  U.focus.value=U.shutter.value=0
  canvas.style.opacity='1'
  ambience.update(audible&&playing&&$('#ambient').checked&&!document.hidden,level,worldWeights,fx,clock,world===0?1.5:.04,0)
  render5(dt,0);if(photoJob)exportFrame(0)
  return
 }
 const beat=flight&&route===0?clock:0;
 const dive=(route<JOURNEY?1-fx[7]:1)*(flight?(route===JOURNEY?(program===programs.classic?windowed(clock,720,765,789,843):program===programs.beyond?windowed(clock,926,971,1008,1072):0):route===0?windowed(beat,36,49,52.6,61.8):route===4?.76+.17*Math.sin(clock*Math.PI/30):route===1?windowed(clock,52,74,79,89):0):0);
 U.focus.value=flight?Math.max(windowed(beat,15,21,26,32),dive*.37)*settings.focus5:0;
 U.shutter.value=playing?speed:0;
 const amountDive=route===0?windowed(beat,41,48,52.4,59.7)*(1-fx[7]):dive*.75;
 U.invDistance.value=T.MathUtils.lerp(U.invDistance.value,dive/7.25,1-Math.exp(-dt*4));
 U.immersion.value=T.MathUtils.lerp(U.immersion.value,amountDive,1-Math.exp(-dt*4));
 if(amountDive===0&&U.immersion.value<1e-5)U.immersion.value=0;
 if(dive===0&&U.invDistance.value<1e-6)U.invDistance.value=0;
 if(!playing&&Math.abs(U.immersion.value-amountDive)>.001)dirty=true;
 renderWorld(dt,beat);
}
function render5(dt,beat){
 const originalZoom=U.zoom.value;U.zoom.value*=settings.mass;
 if(spatial()){
  reliefs.shape(tier)
  spatialRenderer??=createFlight(gl,U,mat,draw)
  spatialRenderer(clock,look,levels[0],program===silver,holeLook==='silver')
 }else{placeGiant();drawPhenomena()}
 // Beams would repeat the edge of a large sun as rings.
 const beams=U.rays.value;U.rays.value*=1-.92*Math.min(1,fx[15]+fx[18]);
 develop5(dt);U.rays.value=beams;U.zoom.value=originalZoom;shown=true
}
// From the light in the first buffer to the finished picture.
function develop5(dt){
 for(let i=1;i<7;i++){U.src.value=levels[i-1].texture;draw(blur,levels[i])}
 draw(streakPass,glare);U.dt.value=resetExposure?10:dt;resetExposure=false;
 U.previous.value=meters[meterIndex].texture;meterIndex=1-meterIndex;draw(meter,meters[meterIndex]);
 U.exposure.value=meters[meterIndex].texture;finish();fadePicture(dt);
}

canvas.onpointerdown=o=>{drag=o;canvas.setPointerCapture(o.pointerId)};
canvas.onpointermove=o=>{if(!drag)return;
 if(spatial()){
  look[0]+=(o.clientX-drag.clientX)*.004
  look[1]=T.MathUtils.clamp(look[1]+(o.clientY-drag.clientY)*.004,-1.45,1.45)
  drag=o;dirty=true;return
 }manual();y-=(o.clientX-drag.clientX)*.005;e=T.MathUtils.clamp(e+(o.clientY-drag.clientY)*.004,.012,1.56);drag=o;dirty=true;select(-1)};
canvas.onlostpointercapture=()=>drag=null;
canvas.ondblclick=()=>{if(spatial()){look.splice(0,3,0,0,1);dirty=true}}
canvas.onwheel=o=>{if(spatial()){look[2]=T.MathUtils.clamp(look[2]*Math.exp(-o.deltaY*.001),.78,2.4);dirty=true;return}manual();select(-1);z=T.MathUtils.clamp(z*Math.exp(-o.deltaY*.001),.55,2.4);dirty=true};
function select(i){document.querySelectorAll('.view').forEach((b,j)=>b.classList.toggle('active',i===j))}
document.querySelectorAll('.view').forEach((b,i)=>b.onclick=()=>{manual();select(i);e=[.16,.60,1.54][i];z=[1,.85,.66][i];y=Math.round(y/(2*Math.PI))*2*Math.PI;dirty=true});
$('#play').onclick=()=>{playing=!playing;syncSound(true);$('#play').classList.toggle('paused',!playing);$('#play').title=playing?'Pause':'Abspielen'};
$('#speed').onclick=()=>{speed=speed==1?2:speed==2?.25:speed==.25?.5:1;syncSound();$('#speed').textContent=String(speed).replace('.',',')+'×'};
$('#full').onclick=()=>document.fullscreenElement?document.exitFullscreen():document.documentElement.requestFullscreen();
$('#hide').onclick=()=>document.body.classList.toggle('clean');
onkeydown=o=>{if(o.ctrlKey||o.altKey||o.metaKey)return;if(o.key.toLowerCase()=='m'&&!o.repeat)$('#sound').click();if(o.target.tagName=='SELECT'&&o.code!='Space'&&!['h','k','r','s','l','d','g'].includes(o.key))return;if(o.code=='Space'){o.preventDefault();$('#play').click()}if(o.key=='k')$('#tour').click();if(o.key=='h')$('#hide').click();if(o.key=='r')$('.view').click();if(o.repeat)return;if(o.key==='d')toggleDream();if(o.key==='l')panel(2);};
requestAnimationFrame(frame);



let dream=false;const names=['Cinematic','Starry Void','The Watcher','Singular Bloom','Cosmic Ink','Liquid Chrome','Seraphim','Event Ocean','Wireframe'];
const palettes=[
 ['Original','151928','bd7761','94e5f7'],['Solar Gold','0d0707','ce7629','ffeb98'],
 ['Abyss','020619','1365ad','83f8ff'],['Inferno','0e0106','bf2210','ffad38'],
 ['Nebula','09031c','9237bc','ff99db'],['Jade','001010','09816e','90ffd6'],
 ['Obsidian','030406','838690','edf0f6'],['Aurora','070823','494bc4','5dffbd'],['Molten Gold','030204','a34218','ffdf97']
];
const menu=$('#studio'),toggle=$('#openArt'),auto=$('#gallery');
let styleIndex=0,paletteIndex=0,cycling=false,ageArt=0;
U.gold8={value:0};let prevGold=0;
let fromStyle=weights.slice(),phase=1,fadeColor=1,prevTone,prevMix;
const tones=[U.lowTone.value,U.midTone.value,U.highTone.value];
const targets=tones.map(v=>v.clone());
function menuState(open){
 menu.hidden=!open;toggle.setAttribute('aria-expanded',String(open));
}
toggle.onclick=()=>panel(0);
$('#dismiss').onclick=()=>menuState(false);
document.addEventListener('pointerdown',e=>{if(!e.target.closest('#studio,#artbar'))menuState(false)});
function cycle(on){if(on&&dream)dreamOff();
 cycling=on;ageArt=0;auto.classList.toggle('active',on);auto.setAttribute('aria-pressed',String(on))
}
auto.onclick=()=>cycle(!cycling);
function mark(container,i){
 [...$(container).children].forEach((el,j)=>el.setAttribute('aria-pressed',String(j===i)));
}
function choose(i){
 ageArt=0;styleIndex=i;fromStyle=weights.slice();phase=0;
 $('#current').textContent=names[i];mark('#previews',i);
}
function palette(i){
 prevGold=U.gold8.value;paletteIndex=i;prevMix=U.colorMix.value;prevTone=tones.map(v=>v.clone());
 if(i)targets.forEach((v,j)=>{
  const rgb=parseInt(palettes[i][j+1],16);
  v.set(rgb>>16,(rgb>>8)&255,rgb&255).multiplyScalar(1/255);
  if(prevMix===0)prevTone[j].copy(v);
 });
 fadeColor=0;mark('#palettes',i);$('#paletteName').textContent=palettes[i][0];
}
function button(parent,i,label,action){
 const el=document.createElement('button'),pic=document.createElement('i');
 el.dataset.index=i;el.append(pic,label);el.onclick=action;$(parent).append(el);return pic;
}
names.forEach((label,i)=>{
 button('#previews',i,label,()=>choose(i)).style.backgroundPosition=(i%3)*50+'% '+Math.floor(i/3)*50+'%';
 if(i>=palettes.length)return;
 const [title,...colors]=palettes[i];
 button('#palettes',i,title,()=>palette(i)).style.background='linear-gradient(110deg,#'+colors.join(',#')+')';
});
choose(0);palette(0);phase=fadeColor=1;
$('#whole').onchange=()=>dirty=true;
$('#intensity').oninput=e=>{
 U.amount.value=e.target.value/100;$('#percent').textContent=e.target.value+' %';dirty=true;
};
function updateArt(dt){
 if(cycling&&playing&&(ageArt+=dt)>=settings.interval)choose((styleIndex+1)%names.length);
 if(phase<1){
  phase=Math.min(1,phase+dt/(dream?32:cycling?2.3:1.04));
  const k=smooth(phase,0,1);
  weights.forEach((v,j)=>weights[j]=fromStyle[j]*(1-k)+(k*((styleIndex===j?1-blendRatio():0)+(+$('#blend').value===j?blendRatio():0))));dirty=true
 }
 if(fadeColor<1){
  fadeColor=Math.min(1,fadeColor+dt/(dream?29:.78));
  const k=smooth(fadeColor,0,1);
  tones.forEach((v,j)=>v.lerpVectors(prevTone[j],targets[j],k));
  U.gold8.value=T.MathUtils.lerp(prevGold,paletteIndex===8?1:0,k);U.colorMix.value=T.MathUtils.lerp(prevMix,paletteIndex?1:0,k);dirty=true
 }
}
addEventListener('keydown',e=>{
 if(e.ctrlKey||e.altKey||e.metaKey||e.repeat)return;
 const key=e.key.toLowerCase();
 if(/^[1-9]$/.test(key))choose(+key-1);
 if(key==='s'){document.body.classList.remove('clean');panel(0)}
 if(key==='g')cycle(!cycling);
 if(key==='escape'){menuState(false);document.body.classList.remove('clean')}
});

const all=q=>[...document.querySelectorAll(q)];
let noticeTimer;
function notify(text,ms=3800){
 const box=$('#message');box.textContent=text;box.hidden=false;clearTimeout(noticeTimer);
 if(ms)noticeTimer=setTimeout(()=>box.hidden=true,ms)
}
const load=(key,fallback)=>{try{return JSON.parse(localStorage.getItem('umbra9-'+key)??(key==='favorites'?localStorage.getItem('umbra8-favorites'):null))??fallback}catch{return fallback}};
function save(key,data){try{localStorage.setItem('umbra9-'+key,JSON.stringify(data))}catch{notify('Speichern ist in diesem Browser gesperrt.')}}
let currentTab=0;
function panel(i,force=false){
 document.body.classList.remove('clean');const show=force||menu.hidden||currentTab!==i;
 currentTab=i;menuState(show);menu.scrollTop=0;
 all('.pane').forEach((el,j)=>{el.hidden=i!==j;all('#tabs button')[j].classList.toggle('active',i===j)});
}
all('#tabs button').slice(0,6).forEach((b,i)=>b.onclick=()=>panel(i,true));
$('#instruments').onclick=()=>panel(2);
let lastInput=performance.now();
function wakeUI(){lastInput=performance.now();document.body.classList.remove('idle')}
for(const ev of ['pointermove','pointerdown','keydown','wheel'])addEventListener(ev,wakeUI,{passive:true});
canvas.addEventListener('pointerdown',()=>document.body.classList.remove('clean'));
$('#zen').onclick=()=>{menuState(false);document.body.classList.add('clean');if(!document.fullscreenElement)document.documentElement.requestFullscreen().catch(()=>{})};
const settings={},defaults={},controls={};
function slider(group,key,label,min,max,value,step=.01,unit=''){
 const target=$('#'+group),row=document.createElement('div'),input=document.createElement('input'),out=document.createElement('output');
 row.className='line';const name=document.createElement('label');name.htmlFor=input.id='slider-'+key;name.textContent=label;
 input.type='range';input.min=min;input.max=max;input.step=step;row.append(name,out);target.append(row,input);
 if(!U[key])U[key]={value};
 defaults[key]=value;
 controls[key]=v=>{input.value=v;settings[key]=U[key].value=+input.value;out.textContent=input.value.replace('.',',')+unit;dirty=true};
 controls[key](value);
 input.oninput=()=>{controls[key](input.value);if(key==='ratio'){if(dream)dreamOff();setBlendNow()}};
}
slider('blendControls','ratio','Mischanteil',0,100,45,1,' %');
slider('pace','interval','Galerieintervall',5,90,15,1,' s');
for(const row of [
 ['mass','Masse',.55,1.7,1],['spin','Spin',0,.46,.366,.001],['temperature','Temperatur',.45,1.65,1],
 ['matter','Materiedichte',.12,2.4,1],['doppler','Doppler-Effekt',0,1.45,1],['dilation','Zeitdilatation',.1,2,1],
 ['fieldStrength','Magnetfeld',0,2.5,1],['erupt','Plasmaeruptionen',0,3,1]])slider('lab',...row);
for(const row of [['rays','Lichtstrahlen',0,2.5,1],['lens5','Lichtreflexe',0,3,1.2],['blur5','Bewegungsunschärfe',0,2,.75],['focus5','Tiefenschärfe',0,1.35,1],['chromatic','Farbsäume',0,3,.8],['grain5','Filmkorn',0,4,.72]])slider('lensSettings',...row);
for(const row of [['exp5','Belichtung',.2,2.5,1],['contrast5','Kontrast',.5,1.6,1],['sat5','Sättigung',0,2,1],['bloom5','Bloom',0,2.6,1]])slider('grade',...row);
function configure(data){for(let k in controls)if(k in data)controls[k](data[k])}
$('#resetLab').onclick=()=>{configure(defaults);setBlendNow()};
$('#blend').add(new Option('Aus',-1));names.forEach((v,i)=>$('#blend').add(new Option(v,i)));
function blendRatio(){return +$('#blend').value<0?0:settings.ratio/100}
function setBlendNow(){
 phase=1;weights.fill(0);weights[styleIndex]=1-blendRatio();
 if(+$('#blend').value>=0)weights[+$('#blend').value]+=blendRatio();
 dirty=true
}
function blending(i){
 $('#blend').value=i;$('#blendControls').hidden=i<0;
}
$('#blend').onchange=()=>{if(dream)dreamOff();blending(+$('#blend').value);choose(styleIndex)};
let spatialRenderer=null
const look=[0,0,1],spatial=()=>route===JOURNEY&&program.spatial
let program=programs.beyond,itinerary=program.chapters,stops=itinerary.map(c=>c[0]),shuffle=false;
let holeLook
$('#tripLook').replaceChildren(...Array.from($('#holeLook').options,o=>o.cloneNode(true)))
function setHoleLook(value){
 holeLook=value==='silver'?'silver':'classic'
 $('#holeLook').value=$('#tripLook').value=holeLook
}
setHoleLook(load('holeLook','classic'))
$('#holeLook').onchange=$('#tripLook').onchange=e=>{
 setHoleLook(e.target.value)
 dirty=true
 save('holeLook',holeLook)
}
function setProgram(id){
 $('#tripHole').hidden=id!=='voyage'
 shuffle=id==='infinity';
 program=id==='silver'?silver:id==='voyage'?voyage:shuffle?generate(Date.now()):programs[id]||programs.beyond;
 itinerary=program.chapters;stops=itinerary.map(row=>row[0]);times[JOURNEY]=program.duration;
 $('#journeyPart').replaceChildren(...itinerary.map(([start,,name],i)=>new Option(ts(start)+' · '+name,i)));
 $('#program').value=id;
}
const routes=['Odyssey','Descent','Eternity','Slingshot','Inside the Storm',"God’s Eye",'Infinity','Journey','Ascension','Into the Abyss'];
const times=[120,90,300,60,120,180,3600,1200,180,300];
let route=0,freeTime=0;
const duration=()=>times[route];
for(const el of [$('#route'),$('#flightName')]){
 routes.forEach((name,i)=>el.add(new Option(name,i)));el.onchange=()=>{if(dream)dreamOff();launch(+el.value);el.blur()}
}
function describe(){
 routeBadge();
 $('#flightName').value=$('#route').value=route;
 $('#routeInfo').textContent=(route===FREE?'Endlos':ts(duration()))+' · '+['Die ursprüngliche Reise mit acht Kapiteln','Langsamer Sturz mit Rückkehr in die Ferne','Schwereloser, weiter Orbit','Schnelles Manöver entlang des Lichtrings','Flug durch wirbelnde Gasschichten','Wechselnde Perspektiven aus großer Entfernung','Fortlaufende Bahn mit variierender Neigung und Distanz',program.name,'Vom Tal durch die Lichtfasern bis über die Galaxie','Tiefflug über Plasma, durch Staub und entlang der Photonringe · B'][route];
 $('#chapter').hidden=route!==0;$('#seek').max=duration()-.01;$('#seek').hidden=route===FREE;
}
function syncJourneySound(){
 if(audible){track.currentTime=0;syncSound()}
}
function launch(i){
 if(i>=JOURNEY)cycle(false);
 if(i===ABYSS){pickWorld(0,false);pickFx(0);if(!dream){blending(-1);choose(0);palette(8)}}
 if(i===JOURNEY){look.splice(0,3,0,0,1);pickFx(0);syncJourneySound()}
 if(i===ASCENSION&&!selectedFx){pickFx(1);pickWorld(1,false)}
 if(route===ASCENSION&&i!==ASCENSION)canvas.style.opacity=1;
 if(route>=JOURNEY&&i!==route)pickWorld(selectedWorld,false);
 route=i;describe();entry=keys.map(k=>U[k].value);
 base=U.yaw.value;clock=elapsed=freeTime=0;
 base+=entry[5]-path5(0)[5];
 startTour();if(!playing)$('#play').click();
}
$('#restart').onclick=()=>{if(dream)dreamOff();launch(route);syncSound(true)};
function path5(t){
 if(route===ABYSS)return abyssPose(t,base,smooth,windowed);
 if(spatial())return [.2,1,0,0,0,0];
 if(route===JOURNEY)return program===programs.classic?journeyPose(t,base,windowed):pose(program,t,base);
 if(route===ASCENSION){
  const k=smooth(t,0,180),d=windowed(t,40,107,117,166);
  return [.13+1.25*k,.68+1.12*d,.16*Math.sin(k*7),.09*Math.sin(k*10),.045*k,base+3.7*k]
 }
 if(!route)return tourAt(t,base);
 const a=2*Math.PI*t/duration(),s=Math.sin,c=Math.cos;
 const x=1-c(a),rush=(x*.5)**4;
 if(route===1){
  const k=windowed(t,0,80,81,90);
  return [.48-.41*k,.53+3.45*k*k,.1+.45*k,.085*s(a),.04*s(2*a),base+a-.6*s(a)]}
 if(route===2)return [.59+.51*s(a),.83+.18*c(2*a),.16*c(a),.06*s(a),.05*c(a),base+a];
 if(route===3)return [.15+.27*x,.58+2.42*rush,.48*s(a),.24*s(a),.09*s(2*a),base+2*a-1.6*s(a)];
 if(route===4)return [.12+.11*s(2*a),1.41+.34*c(a),.28*s(a),.14*s(3*a),.1*c(a),base+2*a];
 if(route===5)return [.72+.68*c(a),.51+.21*s(2*a),.16*s(a),.12*c(a),.06*s(a),base+a];
 const f=freeTime;
 if(dream){
  const chapter=f%dreamLoop-dreamCalm;
  const close=(.5-.5*c(f*.057))**3, high=(.5+.5*c(f*.047+.9))**2;
  const normal=[.14+1.23*high*(1.-close)+.09*s(f*.12),.68+.21*high+1.19*close+.11*s(f*.097),.31*s(f*.062),.118*s(f*.073),.08*c(f*.051),base+f*.045+.52*s(f*.051)];
  if(chapter<0)return normal;
  const target=abyssPose(chapter,base,smooth,windowed);
  target[5]+=Math.round((.045*(f-chapter))/(2*Math.PI))*Math.PI*2;
  const weight=windowed(chapter,0,18,282,300);
  if(chapter>282)target[5]+=Math.round((normal[5]-target[5])/(Math.PI*2))*Math.PI*2;
  return normal.map((v,j)=>T.MathUtils.lerp(v,target[j],weight))
 }
 return [.67+.42*s(.041*f)+.19*c(.0863*f),.93+.26*s(.063*f)+.13*c(.019*f),.25*s(.049*f),.085*s(.051*f),.05*c(.037*f),base+.041*f+.41*s(f*.039)];
}
let dreamAge=0,dreamIndex=0,previousRoute=0;
function dreamBadge(){
 for(const id of ['#dream','#dream2']){
 const b=$(id);b.classList.toggle('active',dream);b.setAttribute('aria-pressed',String(dream))}
}
function dreamOff(){dream=false;pickFx(selectedFx);pickWorld(selectedWorld,false);dreamBadge();phase=fadeColor=1;choose(styleIndex);palette(paletteIndex)}
function dreamScene(){
 const seq=[0,2,6,3,7,5,8,1,4],colors=[0,4,1,7,2,6,5,0,1];
 choose(seq[dreamIndex%9]);palette(colors[dreamIndex%9]);dreamIndex++;
}
function toggleDream(){
 if(dream){dreamOff();launch(previousRoute);return}
 cycle(false);previousRoute=route;dream=true;dreamBadge();blending(-1);
 $('#intensity').value=100;$('#intensity').oninput({target:$('#intensity')});
 dreamIndex=styleIndex===2?2:1;dreamAge=0;launch(6);dreamScene();menuState(false);
}
$('#dream').onclick=$('#dream2').onclick=toggleDream;
document.addEventListener('click',ev=>{
 if(dream&&ev.target.closest('#previews,#palettes,#randomize,#favorites'))dreamOff()
},true);
addEventListener('keydown',e=>{if(dream&&/^[1-9]$/.test(e.key))dreamOff()},true);
$('#randomize').onclick=()=>{blending(-1);choose(Math.floor(Math.random()*9));palette(Math.floor(Math.random()*8))};
const snapshot=()=>({program:$('#program').value,quiet:$('#quiet').checked,ambient:$('#ambient').checked,aspect:$("#aspect8").value,phenomenon:selectedFx,pair:$("#pairWorld").checked,world:selectedWorld,styleIndex,paletteIndex,blend:+$('#blend').value,whole:$('#whole').checked,strength:U.amount.value,settings:{...settings},route,tier,jets:U.jets.value,idle:$('#idle').checked,opt:$('#optimize').checked});
function restore(v,full=false){
 if(!v)return;
 pickFx(hiddenFx.includes(v.phenomenon)?1:v.phenomenon??1);$("#pairWorld").checked=v.pair??true;pickWorld(hiddenWorlds.includes(v.world)?1:v.world||0,false);
 if(full){
 $("#aspect8").value=v.aspect||0;configure(v.settings);$('#idle').checked=v.idle;$('#optimize').checked=v.opt;
 $('#quality').value=tier=U.tier.value=v.tier;size();
 if(U.jets.value!==v.jets)$('#jets').click();

 if(v.program)setProgram(v.program)
 $('#quiet').checked=!!v.quiet;U.quietMode.value=Number(!!v.quiet);$('#ambient').checked=v.ambient??true;
 if(route!==v.route)launch(v.route)
 }else {controls.ratio(v.settings.ratio);for(const el of all("#fxLab input,#lab8 input")){let key=el.id.slice(7);controls[key](v.settings[key])}}
 $('#whole').checked=v.whole??true;blending(v.blend);choose(v.styleIndex);palette(v.paletteIndex);
 $('#intensity').value=v.strength*100;$('#intensity').oninput({target:$('#intensity')});
}
let favorites=load('favorites',[]);
function listFavorites(){
 const list=$('#favorites');list.replaceChildren();
 favorites.forEach((v,i)=>{
 const b=document.createElement('button');b.textContent='★ '+names[v.styleIndex]+' · '+palettes[v.paletteIndex][0];b.onclick=()=>restore(v);
 const remove=document.createElement('button');remove.textContent='×';remove.title='Favorit entfernen';remove.onclick=()=>{favorites.splice(i,1);listFavorites()};
 list.append(b,remove)
 });save('favorites',favorites);
}
$('#favorite').onclick=()=>{favorites.unshift(snapshot());listFavorites();notify('Favorit gespeichert')};
$('#saveLab').onclick=()=>{save('config',snapshot());notify('Konfiguration gespeichert')};
$('#loadLab').onclick=()=>{let data=load('config',null);if(!data)return notify('Noch keine Konfiguration gespeichert');if(dream)dreamOff();restore(data,true)};
function remember(){if(!dream&&!document.body.classList.contains('landing'))save('last',snapshot())}
addEventListener('pagehide',remember);document.addEventListener('change',remember);document.addEventListener('click',remember);
let framesSeen=0,fpsTime=0,frames=0;
function tick5(dt){
 if(playing&&dream){
  const next=(freeTime+dt*speed)%dreamLoop;
  if(next>=dreamCalm&&freeTime%dreamLoop<dreamCalm){choose(0);palette(8)}
  if(next<dreamCalm&&((dreamAge+=dt*speed)>46||next<freeTime%dreamLoop)){dreamAge=0;dreamScene()}
 }
 if(!playing||framesSeen++<3)wakeUI();
 if($('#idle').checked&&menu.hidden&&playing&&!recorder&&performance.now()-lastInput>5500)document.body.classList.add('idle');
 fpsTime+=dt;frames++;
 if(fpsTime>2){
  let fps=frames/fpsTime;fpsTime=frames=0;
  $('#fps').textContent=Math.round(fps)+' FPS · '+gl.domElement.width+' × '+gl.domElement.height;
  if(playing&&$('#optimize').checked&&!recorder&&!photoJob){
   const next=adapt(pixelScale,fps);
   if(next!==pixelScale){pixelScale=next;size()}
  }
 }
}
$('#idle').onchange=wakeUI;
$('#showFPS').onchange=()=>$('#fps').hidden=!$('#showFPS').checked;
$('#optimize').onchange=()=>{pixelScale=1;size()};
$('#step').onclick=()=>{
 if(playing)$('#play').click();
 clock=(clock+1/30)%duration();freeTime+=1/30;U.eddyTime.value+=settings.dilation/settings.viscosity/30;U.streamClock.value+=settings.dilation*settings.flowRate/30;U.time.value+=settings.dilation/30;elapsed+=1/30;dirty=true
};
let photoJob=null,recorder=null,audioBus=null;
function download(blob,ext){
 if(!blob?.size)return notify('Export fehlgeschlagen. Bitte eine kleinere Auflösung wählen.');
 const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download='UMBRA-'+names[styleIndex]+'-'+Date.now()+'.'+ext;
 a.click();setTimeout(()=>URL.revokeObjectURL(a.href),60000);notify('Download gestartet · '+ext.toUpperCase())
}
const gpu=gl.getContext();
const maxEdge=Math.min(gl.capabilities.maxTextureSize,gpu.getParameter(gpu.MAX_RENDERBUFFER_SIZE),...gpu.getParameter(gpu.MAX_VIEWPORT_DIMS));
for(const option of $('#format').options)if(+option.value>maxEdge)option.disabled=true;
$('#photo').onclick=()=>{
 if(recorder)return notify('Bitte zuerst die Aufnahme beenden.');
 const edge=+$('#format').value;
 const ratio=[canvas.width/canvas.height,16/9,21/9,9/16][+$('#aspect8').value];
 let w=edge?Math.round(edge*Math.min(1,ratio)):canvas.width,h=edge?Math.round(edge/Math.max(1,ratio)):canvas.height;
 if(w>maxEdge||h>maxEdge)return notify('Diese Auflösung übersteigt das GPU-Limit.');
 photoJob=[w,h];notify('Foto wird gerendert · '+w+' × '+h,0);dirty=true
};
function exportFrame(beat){
 let [w,h]=photoJob;photoJob=null;
 const changed=canvas.width!==w||canvas.height!==h;
 try{
 if(changed){resizeBuffers(w,h);render5(0,beat)}
 if(gpu.isContextLost()||canvas.width!==w||gpu.drawingBufferWidth!==w||gpu.drawingBufferHeight!==h)throw Error();
 canvas.toBlob(blob=>download(blob,'png'),'image/png');
 }catch{notify('Foto fehlgeschlagen. Bitte kleinere Auflösung wählen.')}
 finally{if(changed){size();dirty=true}last=0}
}
function endRecording(){if(recorder?.state==='recording')recorder.stop()}
$('#recording').onclick=endRecording;
$('#movie').onclick=async()=>{
 if(recorder)return endRecording();
 if(!canvas.captureStream||!window.MediaRecorder)return notify('Videoaufnahme wird hier nicht unterstützt.');
 let stream;
 try{
 if(!playing)$('#play').click();
 const shape=+$('#aspect8').value;
 if(shape){
  const [x,y]=[[0,0],[16,9],[21,9],[9,16]][shape];
  const unit=Math.max(2,2*Math.floor(Math.sqrt(Math.min(2073600,[1150000,2450000,5900000][tier])/(x*y))/2));
  resizeBuffers(unit*x,unit*y)
 }
 recordingLock=true;$('#aspect8').disabled=true;stream=canvas.captureStream(30);
 if(audible){
  if(!audioBus){
   const {ctx,dest}=ambience.recordingBus();
   for(const a of [$('#asmr'),$('#epic')]){
    const source=ctx.createMediaElementSource(a);source.connect(ctx.destination);source.connect(dest)
   }
   audioBus={ctx,dest}
  }
  await audioBus.ctx.resume();stream.addTrack(audioBus.dest.stream.getAudioTracks()[0].clone())
 }
 let type=['video/webm;codecs=vp9','video/webm','video/mp4'].find(m=>MediaRecorder.isTypeSupported(m));
 let chunks=[];recorder=new MediaRecorder(stream,{...(type?{mimeType:type}:{}),videoBitsPerSecond:14000000});
 recorder.ondataavailable=ev=>{if(ev.data.size)chunks.push(ev.data)};
 recorder.onerror=()=>notify('Fehler bei der Aufnahme');
 recorder.onstop=()=>{
  const mime=recorder.mimeType;stream.getTracks().forEach(t=>t.stop());
  download(new Blob(chunks,{type:mime}),mime.includes('mp4')?'mp4':'webm');
  recordingLock=false;$('#aspect8').disabled=false;size();recorder=null;$('#recording').hidden=true;$('#movie').textContent='Aufnahme starten';$('#quality').disabled=false
 };
 recorder.start(1000);$('#recording').hidden=false;$('#quality').disabled=true;$('#movie').textContent='Stoppen und speichern';menuState(false)
 }catch(err){recordingLock=false;$('#aspect8').disabled=false;size();stream?.getTracks().forEach(t=>t.stop());recorder=null;notify('Aufnahme fehlgeschlagen · '+err.message)}
};
let selectedWorld=1,sceneFade=1,sceneFrom=worldWeights.slice(),activeWorld=-1;
function worldMenu(i){
 if(activeWorld===i)return;
 activeWorld=i;mark('#worldCards',shownWorlds.indexOf(i));
 $('#worldNow').textContent=worldLabels[i];
 $('#worldButton').title=worldNames[i]+' · Szenen (W)';
}
function pickWorld(i,manualPick=true){
 if(manualPick){
  if(dream)dreamOff();
  if(route===JOURNEY||route===ABYSS){const wasPlaying=playing;launch(6);if(!wasPlaying)$("#play").click()}
 }
 selectedWorld=i;sceneFrom=worldWeights.slice();sceneFade=0;worldMenu(i);dirty=true;
}
function journeyIndex(t){return Math.max(0,stops.findLastIndex(v=>t>=v))}
function timedWorld(prev,next,mix){
 worldWeights.fill(0);worldWeights[prev]=1-mix;worldWeights[next]+=mix;
 worldMenu(mix<.5?prev:next)
}
// Phenomena listed here stay in the code but are left out of the menu and Dream.
// 3 Starfall Ocean, 5 Tree of Creation

// Each Dream chapter pairs a landscape and a phenomenon, with a shared dissolve.
const dreamChapters=[[1,1],[0,13],[1,2],[1,6],[0,10],[1,4],[0,7],[14,8],[0,11],[2,0],[1,9],[5,0],[0,19],[13,0],[1,15],[0,14],[1,16],[14,17],[1,18],[0,12],[0,0]].filter(([,i])=>!hiddenFx.includes(i));
const dreamCalm=92*dreamChapters.length,dreamLoop=dreamCalm+300;
function dreamPair(channel,initial){
 const age=freeTime%dreamLoop;
 if(age>=dreamCalm)return [0,0,1];
 const step=Math.floor(age/92),k=step%dreamChapters.length;
 const prev=(!step&&freeTime>=dreamLoop)?0:step?dreamChapters[(k+dreamChapters.length-1)%dreamChapters.length][channel]:initial;
 return [prev,dreamChapters[k][channel],transition(age%92,18),age%92]
}
function updateWorld(dt){
 U.journeyLift.value=0;U.voyageHeight.value=0;
 if(route===JOURNEY){
  const k=journeyIndex(clock),start=stops[k];
  let next=itinerary[k][1],prev=k?itinerary[k-1][1]:next;
  if(program===programs.beyond&&clock>=766&&clock<840)next=nextWorld[0];
  if(program===programs.beyond&&clock>=840&&clock<860)prev=nextWorld[0];
  timedWorld(prev,next,transition(clock-start,20));
  U.journeyLift.value=program===programs.classic?smooth(clock,325,470):program===programs.beyond?smooth(clock,170,345):0;
  if(program===programs.beyond){
   U.voyageHeight.value=.145*windowed(clock,57,137,175,229);
   // The planet falls away below and waits for the return.
   U.journeyLift.value=(U.journeyLift.value+1.84*transition(clock-333,42))*(1-smooth(clock,1090,1160));
  }
  selectedWorld=next;sceneFade=1;
  $('#journeyPart').value=k;
 }else if(dream){
  // A flight through the Wormhole changes the landscape within its chapter.
  const [prev,next,a,age]=dreamPair(0,selectedWorld),[fxPrev,fxNext]=dreamPair(1,selectedFx);
  timedWorld(fxPrev===9?beyond(prev,passages(age+92)):prev,fxNext===9?beyond(next,passages(age)):next,a);
 }else if(route===ASCENSION){
  timedWorld(selectedWorld,0,smooth(clock,76,114));sceneFade=1
 }else if(sceneFade<1){
  sceneFade=Math.min(1,sceneFade+dt/2.6);
  const a=transition(sceneFade,1);
  worldWeights.forEach((v,j)=>worldWeights[j]=sceneFrom[j]*(1-a)+(j===selectedWorld?a:0));
  dirty=sceneFade<1||dirty;
 }
}
function renderWorld(dt,beat){
 updateWorld(dt);
 const cover=1-worldWeights[0];
 const originalBank=U.bank.value;
 const z=U.zoom.value,l=U.lift.value,p=U.pan.value;
 // Above the clouds the horizon starts out tilted and slowly levels, black hole and all.
 const sea=worldWeights[6];U.bank.value=originalBank*(1-.65*sea)-sea*(.11+.09*Math.cos(U.time.value*.075));
 U.zoom.value=z*(1-cover)+cover*(.8+.26*(z-.8));
 U.lift.value=l*(1-.75*cover)+.132*cover;
 U.pan.value=p*(1-.65*cover)+.105*worldWeights[2]-.2*worldWeights[5];
 update8(dt);updatePhenomena(dt);
 ambience.update(audible&&playing&&$('#ambient').checked&&!document.hidden,level,worldWeights,fx,U.time.value,U.zoom.value,eventAge[6]%70);
 canvas.style.opacity=route===ASCENSION?String(.025+.975*smooth(clock,0,1.3)*(1-smooth(clock,178,180))):'1';
 const amount=U.amount.value;
 if(dream)U.amount.value*=.52+.48*fx[0];
 render5(dt,beat);
 if(photoJob)exportFrame(beat);
 U.amount.value=amount;
 U.bank.value=originalBank;U.zoom.value=z;U.lift.value=l;U.pan.value=p;
}
function startJourney(){
 if(dream)dreamOff();cycle(false);palette(0);blending(-1);choose(0);launch(7);menuState(false)
}
function routeBadge(){
 const touring=route===JOURNEY;
 $('#journeyPart').hidden=!touring;$('#journey').classList.toggle('active',touring);
 $('#journey').setAttribute('aria-pressed',String(touring));
 $('#startJourney').textContent=touring?'Journey neu starten':'Journey starten · '+ts(program.duration);
}
function setupWorlds(){
 shownWorlds.forEach(i=>{
  const name=worldNames[i],card=document.createElement('button');card.dataset.index=i;
  const pic=document.createElement('img');pic.alt='';pic.src=worldImages[i];
  const label=document.createElement('strong');label.textContent=name;
  const note=document.createElement('small');note.textContent=worldLabels[i];
  card.append(pic,label,note);card.onclick=()=>{
   pickWorld(i);
   // The ice giant and the clouds come with their own light and colours, not in the gold of the opening flight.
   if(i>=5&&$('#pairWorld').checked){pickFx(0);if(paletteIndex===8)palette(0)}
   menuState(false)
  };
  $('#worldCards').append(card)
 });
 for(const [key,p] of Object.entries({voyage,silver,...programs,infinity:{name:'Infinity',duration:0}}))$('#program').add(new Option(p.name+' · '+(p.duration?ts(p.duration):'∞'),key));
 setProgram('voyage');$('#program').onchange=e=>{setProgram(e.target.value);startJourney()};
 $('#journeyPart').onchange=e=>{seek(stops[+e.target.value]);e.target.blur()};
 $('#worldButton').onclick=()=>panel(4);$('#startJourney').onclick=startJourney;
 $('#journey').onclick=()=>{if(route===JOURNEY)launch(0);else startJourney()};
 addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey||e.repeat)return;
  if(e.key.toLowerCase()==='w')panel(4);
  if(e.key.toLowerCase()==='j')$('#journey').click()
 });
 worldMenu(selectedWorld);
}

import galaxySource from '../phenomena/galaxy.glsl';
import strandSource from '../phenomena/filament.glsl';

const shownPhenomena=phenomenonNames.map((_,i)=>i).filter(i=>!hiddenFx.includes(i));
const fx=new Float32Array(phenomenonNames.length);fx[1]=1;
let selectedFx=1,shownFx=-1,fxFade=1,oldFx=fx.slice();
const galaxy=mat(galaxySource);
galaxy.transparent=true;galaxy.depthWrite=galaxy.depthTest=false;
for(const [key,value] of Object.entries({fx:fx.subarray(0,12),ascent:new T.Vector4(),beacon:new T.Vector2(),travelSign:1,effect:1,powerScale:1,streamClock:0,skyMix:1}))U[key]={value};
for(const row of [
 ['glowPower','Stromintensität',0,3,1],['strandCount','Lichtfasern',100,3000,1600,50],
 ['streamWidth','Breite',.2,2.4,1],['flowDirection','Richtung',-1,1,0,1],
 ['flowRate','Geschwindigkeit',0,3,1],['flowNoise','Turbulenz',0,3,1],
 ['branching','Verzweigung',0,2,1],['galaxyTilt','Galaxienneigung',-60,60,13,1,'°'],
 ['cloudMass','Wolkendichte',0,3,1],['groundLight','Bodenlicht',0,3,1],
 ['dustCount','Partikel',0,18000,7500,250],['skyHeight','Galaxienhöhe',-.12,.19,0]
])slider('fxLab',...row);
const events=mat(eventSource.replace('//SPACE',spaceSource)),tidalStar=mat(starSource.replace('//ORBIT',orbitSource));
const quasar=mat(quasarSource),comet=mat(cometSource);
// Over the rings the comet passes in front, everywhere else it belongs to the sky.
const cometFront=mat('#define FRONT\n'+toneSource+cometSource);
cometFront.transparent=true;cometFront.depthWrite=cometFront.depthTest=false;cometFront.blending=T.CustomBlending;
cometFront.blendSrc=T.OneFactor;cometFront.blendDst=T.OneMinusSrcAlphaFactor;cometFront.blendSrcAlpha=T.ZeroFactor;cometFront.blendDstAlpha=T.OneFactor;
function passInFront(target){if(U.cometNear.value*fx[11]<.0001)return;gl.autoClear=false;draw(cometFront,target);gl.autoClear=true}
for(const m of [quasar,comet]){m.transparent=true;m.blending=T.AdditiveBlending;m.depthWrite=m.depthTest=false}
events.transparent=tidalStar.transparent=true;tidalStar.premultipliedAlpha=true;
events.depthWrite=events.depthTest=tidalStar.depthWrite=tidalStar.depthTest=false;
const setDirection=controls.flowDirection;
controls.flowDirection=v=>{
 setDirection(v);
 $('#slider-flowDirection').previousElementSibling.lastChild.textContent=['Aufwärts','Auto','Abwärts'][settings.flowDirection+1]
};
controls.flowDirection(0);
function particles7(motes){
 const geo=motes?new T.BufferGeometry():new T.InstancedBufferGeometry();
 const seed=new Float32Array((motes?18000:3000)*4);
 let rand=173;
 for(let i=0;i<seed.length;i++){rand=(Math.imul(rand,1664525)+1013904223)>>>0;seed[i]=rand/4294967296}
 if(motes){
  geo.setAttribute('position',new T.BufferAttribute(new Float32Array(18000*3),3));
  geo.setAttribute('seeds',new T.BufferAttribute(seed,4));
 }else{
  const verts=[],indices=[];
  for(let i=0;i<=64;i++){
   verts.push(-1,i/64,0,1,i/64,0);
   let k=i*2;if(i)indices.push(k-2,k-1,k,k,k-1,k+1);
  }
  geo.setAttribute('position',new T.Float32BufferAttribute(verts,3));geo.setIndex(indices);
  geo.setAttribute('seeds',new T.InstancedBufferAttribute(seed,4))
 }
 const material=new T.ShaderMaterial({uniforms:U,vertexShader:strandSource.replace('//ORBIT',orbitSource),defines:motes?{MOTES:1}:{},
  fragmentShader:'varying vec3 radiance;void main(){gl_FragColor=vec4(radiance'+(motes?'*exp(-14.*dot(gl_PointCoord-.5,gl_PointCoord-.5))':'')+',1.);}',
  side:T.DoubleSide,forceSinglePass:true,transparent:true,blending:T.AdditiveBlending,depthTest:false,depthWrite:false});
 const obj=motes?new T.Points(geo,material):new T.Mesh(geo,material);
 obj.frustumCulled=false;return obj
}
const filaments=particles7(false),motes7=particles7(true);
function drawPhenomena(){
 placeClouds();
 // The dust comes first, because it decides where the sky behind it is needed in full.
 const open=U.portal.value.x>.0004||U.portal.value.y>.0005;
 if(profiled&&(worldWeights[14]>.0001||open&&nextWorld[activeWorld]===14))drawSoft(dustPass,dustFrame);
 const mix=U.skyMix.value,event=U.eventSky.value,hole=fx[0]+fx[2]+fx[7],flare=fx[7]*U.tide.value.w;
 // The sun of the ice giant stands where the black hole would be.
 // Original belongs to the giant's sun during a paired fade, not to the distant lens.
 const covered=worldWeights[5]>.00001&&fx[0]<=worldWeights[5]+.00001&&fx[2]+fx[7]<.00001;
 if(mix<.99999&&hole>.00001&&!covered){
  // A swallowed star makes the disc and the photon rings flare up.
  const calm=[U.matter.value,U.crown.value,U.rays.value];
  U.matter.value*=1+.55*flare;U.crown.value*=1+.9*flare;U.rays.value*=1+1.6*flare;
  if(tier>0)stir(U.time.value);
  const dusty=layered&&worldWeights[14]>.9999;
  U.veiled.value=dusty?1:0;
  if(layered)draw(fogPass,fogLayers);
  if(dusty){
   const {x,y}=U.res.value;behindDust.setSize(Math.ceil(x*.3),Math.ceil(y*.3));
   U.res.value.set(behindDust.width,behindDust.height);U.veiled.value=2;
   // A target must not be bound as a texture while it is drawn into.
   U.behindDust.value=null;draw(lens,behindDust);U.behindDust.value=behindDust.texture;
   U.res.value.set(x,y);U.veiled.value=1
  }
  lens.uniformsNeedUpdate=true;draw(lens,levels[0]);U.veiled.value=0;
  [U.matter.value,U.crown.value,U.rays.value]=calm;
  if(U.mode.value<3){drawBelt();if(flight&&route===0&&worldWeights[0]>.9999&&fx[0]>.999){transit(clock);nearField(clock)}}
 }else{gl.setRenderTarget(levels[0]);gl.clear()}
 if(fx[0]>.99999)return;
 gl.autoClear=false;
 if(mix>.00001&&event<.99999)draw(galaxy,levels[0]);
 if(U.cosmos.value.some(v=>v>.00001)){reliefs.shape(tier);drawCosmos(levels[0],event)}
 if(event>.00001)draw(events,levels[0]);
 if(fx[10]>.00001)draw(quasar,levels[0]);
 if(fx[11]>.00001)draw(comet,levels[0]);
 gl.setRenderTarget(levels[0]);
 const density=[.36,.68,1][tier],count=Math.round(settings.strandCount*density);
 filaments.geometry.instanceCount=count;
 motes7.geometry.setDrawRange(0,Math.round(settings.dustCount*density));
 for(const i of [1,2,3,4,5,7])if(fx[i]>.00001){
  U.effect.value=i;U.travelSign.value=settings.flowDirection||([2,5].includes(i)?-1:1);
  U.powerScale.value=.105*Math.min(1.45,U.res.value.y/600)*1000/count*(i===4?2:1);
  filaments.material.uniformsNeedUpdate=true;gl.render(filaments,cam);
  if(settings.dustCount){U.powerScale.value=1.5;motes7.material.uniformsNeedUpdate=true;gl.render(motes7,cam)}
 }
 if(fx[7]>.00001)draw(tidalStar,levels[0]);
 gl.autoClear=true
}
// Keeps a place on screen inside limit, easing over the last third of the way.
function within(x,limit){const k=.7*limit,over=Math.abs(x)-k;return over<=0?x:Math.sign(x)*(k+.3*limit*Math.tanh(over/(.3*limit)))}
// Path of the comet: time, place on screen (x in half widths) and distance. Among the stars it comes
// in from afar, the view keeps up with it for a while, then it overtakes. Over land it crosses the sky.
// Events run on their own clocks. Each repeats after a quiet end.
const eventAge=new Float32Array(phenomenonNames.length),cycles={nova:70,eater:80,pulsar:9,portal:64,quasar:46,comet:44},crossingAt=46;
// Where the Wormhole leads. The five worlds from Deep Space on form a closed round.
const nextWorld=[2,0,5,0,0,14,0,0,0,0,0,0,0,0,1];
U.eclipseTrack={value:-1};U.cosmos={value:fx.subarray(12)};U.ages={value:eventAge.subarray(12)};
// One program per phenomenon, so each is built and drawn only when it is on screen.
U.share={value:1};
const cosmosFull=cosmosSource.replace('//SPACE',spaceSource).replace('//LIGHT',lightSource).replace('//RESAMPLE',resampleSource);
const cosmos=Array.from({length:8},(_,i)=>Object.assign(mat((profiled?'':'#define COARSE\n')+'#define EVENT '+i+'\n'+cosmosFull),{transparent:true,blending:T.NormalBlending,depthTest:false,depthWrite:false}));
// The gas of the Cosmic Web and the dust of the Stellar Nursery are soft volumes. Like the fog around
// the hole they render at half resolution, while the stars and galaxies in them stay sharp.
const softFrame=()=>new T.WebGLRenderTarget(1,1,{depthBuffer:false,type:levels[0].texture.type});
const webFrame=softFrame(),dustFrame=softFrame(),behindDust=softFrame();
Object.assign(U,{webFrame:{value:webFrame.texture},dustFrame:{value:dustFrame.texture},behindDust:{value:behindDust.texture},veiled:{value:0}});
const webPass=mat('#define WEB_PASS\n#define EVENT 5\n'+cosmosFull);
const dustPass=mat(`varying vec2 st;
uniform vec2 res;uniform float time,yaw,pan,tilt,voyageHeight;uniform highp sampler3D turbulence;uniform sampler2D noise;uniform int tier;
#define soft n
`+spaceSource+dustSource+`void main(){
 vec2 p=(st-.5)*res/res.y;p.x+=.12*sin(yaw)+pan;p.y+=voyageHeight+.08*(tilt-.25);
 gl_FragColor=min(dustCloud(p),26.);
}`);
function drawSoft(pass,frame){
 const {x,y}=U.res.value,k=Math.min(.5,Math.sqrt(2100000/(x*y))),clear=gl.autoClear;
 frame.setSize(Math.ceil(x*k),Math.ceil(y*k));gl.autoClear=true;draw(pass,frame);gl.autoClear=clear
}
function drawCosmos(target,covered){
 if(profiled&&U.cosmos.value[5]>1e-4)drawSoft(webPass,webFrame);
 const track=U.eclipseTrack.value,weight=Array.from(U.cosmos.value,w=>w/Math.max(1e-5,1-covered));
 // The occulting body stays opaque, even while the two solar programs overlap.
 if(track>=0&&track<20){const all=weight.reduce((a,w)=>a+w,0);weight.fill(0);weight[6]=all}
 // Drawn one over the other, each picture keeps exactly its share.
 let left=1;const list=[];
 for(let i=7;i>=0;i--)if(weight[i]>1e-4){list.unshift([i,Math.min(1,weight[i]/Math.max(1e-5,left))]);left-=weight[i]}
 for(const [i,share] of list){U.share.value=share;cosmos[i].uniformsNeedUpdate=true;draw(cosmos[i],target)}
}
let starView=0,quasarTurn=0,quasarLift=0,lastYaw=0,lastTilt=.2,passed=0;
const passages=t=>Math.max(0,Math.floor((t-crossingAt)/cycles.portal)+1);
function beyond(world,times){for(let i=0;i<times%5;i++)world=nextWorld[world];return world}
const warm9=new T.Vector3(.65,.27,.09),cold9=new T.Vector3(.09,.34,.68);
function updateEvents(dt){
 U.eclipseTrack.value=route===JOURNEY&&program===programs.beyond&&clock>=240&&clock<=380?clock-240:-1;
 if(route===JOURNEY){
  const k=journeyIndex(clock),row=itinerary[k];
  if(k)eventAge[itinerary[k-1][3]]=eventTime(itinerary,k-1,clock);
  eventAge[row[3]]=eventTime(itinerary,k,clock);if(program===programs.beyond)eventAge[9]=Math.min(63,eventAge[9]);
 }else if(dream){
  const [prev,next,,age]=dreamPair(1,selectedFx);
  if(age!==undefined){eventAge[prev]=92+age;eventAge[next]=age}
 }else if(playing)for(let i=6;i<eventAge.length;i++)eventAge[i]+=dt*speed*settings.dilation*settings.flowRate;
 const free=worldWeights[0],glow=settings.glowPower,{sin,cos,exp,pow,PI}=Math;
 const event=fx[6]+fx[8]+fx[9]+fx[10]+fx[11];
 U.eventSky.value=event;
 const heights=(fx[6]*(.205-.13*free)+fx[8]*(.235-.16*free)+fx[9]*(.075-.04*free)+fx[10]*(.17-.21*free)+fx[11]*(.20-.40*free))/Math.max(event,1e-5);
 U.eventPos.value.set(within(.16*sin(U.yaw.value)*(1-fx[9])+U.pan.value*.6-.05*fx[6],.5*U.res.value.x/U.res.value.y-.06),heights+.08*(U.tilt.value-.2)*(1-fx[9])+settings.skyHeight+.008*sin(U.time.value*.31));
 // Supernova: restless giant, collapse, flash, expanding remnant.
 {
  const t=eventAge[6]%cycles.nova,age=t-12,after=Math.max(0,age),end=1-smooth(t,56,69),rise=smooth(age,0,.45);
  const giant=smooth(t,0,3)*(.5+.12*sin(t*2.1)+.07*sin(t*5.3)+.9*smooth(age,-7,-1.6))*(1-.8*smooth(age,-1.6,-.05));
  const star=age<0?giant:end*(rise*(46*exp(-after/.95)+5*exp(-after/3.6))+.4);
  U.nova.value.set(age,.035+.45*pow(after/45,.42),star,rise*(1+1.6*exp(-after/2.6))*end);
  const light=fx[6]*glow/(1+.22*glow*rise)*settings.groundLight*(age<0?.035*giant:end*(rise*(3.1*exp(-after/1.5)+1.05*exp(-after/7))+.13));
  const cool=smooth(age,0,2)*(1-smooth(age,7,26));
  U.novaLight.value.set(1.02-.35*cool,.86-.06*cool,.72+.32*cool).multiplyScalar(light);
 }
 if(U.quietMode.value){U.nova.value.w*=.48;U.nova.value.z=Math.min(1.3,U.nova.value.z);U.novaLight.value.multiplyScalar(.25)}
 const light9=fx[12]+fx[14]+fx[15]+.4*fx[18],ice9=fx[13]*(.55+.25*cos(eventAge[13]*2.7))+fx[16]+fx[17]*.38;
 U.novaLight.value.addScaledVector(warm9,light9*settings.groundLight).addScaledVector(cold9,ice9*settings.groundLight);
 // Star Eater: approach, stretching, the stream, the last light.
 {
  const t=eventAge[7]%cycles.eater,shrink=smooth(t,30,65);
  const {x,y}=U.res.value,fit=Math.min(1,.54*x/Math.min(y,x*1.12));
  const reach=(21-8.4*smooth(t,0,13)-1.3*smooth(t,20,60))*fit;
  // A flight circles with the star, turning the view by hand looks around it.
  const turned=U.yaw.value-lastYaw;lastYaw=U.yaw.value;
  starView=flight?starView*exp(-.6*dt):starView-turned;
  quasarTurn=flight?quasarTurn*exp(-.6*dt):quasarTurn-turned;
  quasarLift=flight?quasarLift*exp(-.6*dt):quasarLift+U.tilt.value-lastTilt;lastTilt=U.tilt.value;
  U.eater.value.set(U.yaw.value+starView-.42+.021*t,Math.max(5.5,reach),1.3*(.4+.6*fit)*(1-.82*shrink)*(1-smooth(t,63,67)),.95*smooth(t,13,36));
  U.tide.value.set(1.1*smooth(t,17,41),t<63?1.12:1.12*(1-smooth(t,63,76)),(.65+.6*smooth(t,34,62))*(1-smooth(t,72,78)),smooth(t,37,60)*.6*(1-smooth(t,70,80))+smooth(t,64,69)*(1-smooth(t,69,80)));
 }
 // Quasar: a calm stretch, then the core flares up and lights the whole disc.
 {
  const t=eventAge[10]%cycles.quasar,burst=smooth(t,22,27.5)*(1-smooth(t,31,43))*(1+.05*sin(t*7.3)+.03*sin(t*17));
  const sway=U.time.value;
  U.quasar.value.set(quasarTurn+.10*sin(sway*.043),Math.min(1.35,Math.max(.16,.40+.45*quasarLift+.03*sin(sway*.061))),burst,smooth(t,7,9)*(1-smooth(t,9.4,13)));
  U.quasarView.value.set(U.eventPos.value.x-.02,U.eventPos.value.y,(.62+.42*free)*pow(U.zoom.value/.8,.65)*(.74+.26*smooth(U.res.value.x/U.res.value.y,.5,1.4)),.42+.5*U.bank.value);
  const light=fx[10]*glow*settings.groundLight*(.16+.85*burst);
  U.novaLight.value.x+=light;U.novaLight.value.y+=.68*light;U.novaLight.value.z+=.36*light;
 }
 // Comet: a path in space. The tail trails behind the true motion, so it swings and bends with the path.
 {
  const wide=U.res.value.x/U.res.value.y,place=U.eventPos.value,age=eventAge[11],t=age%cycles.comet;
  const at=s=>{const a=follow(chase,s),b=follow(crossing,s),mix=k=>b[k]+(a[k]-b[k])*free,z=exp(mix(2)),x=mix(0)*.5*Math.min(wide,2.2)+place.x;
   // Until it leaves, the head stays inside the picture.
   return new T.Vector3((x+(within(x,.5*wide-.05)-x)*(1-smooth(s,33,37)))*z,(mix(1)+place.y+.2*free)*z,z)};
  const h=.2,head=at(t),next=at(t+h),before=at(Math.max(0,t-h)),step=t>h?h:t;
  const lean=1.16-.46*smooth(wide,.6,1.8)+.5*U.bank.value,pace=.07+.57*free;
  const camera=new T.Vector3(-cos(lean),-sin(lean),.30*sin(U.yaw.value)-.12*free).multiplyScalar(pace);
  const speed=next.clone().sub(before).divideScalar(h+step).add(camera);
  const pull=step<h?new T.Vector3():next.clone().add(before).addScaledVector(head,-2).divideScalar(h*h);
  // Seen too much end on, the sheet of the tail would vanish.
  const sight=head.clone().normalize(),tail=speed.clone().normalize().negate(),c=Math.min(.78,Math.max(-.3,tail.dot(sight)));
  tail.addScaledVector(sight,-tail.dot(sight)).normalize().multiplyScalar(Math.sqrt(1-c*c)).addScaledVector(sight,c);
  const side=tail.clone().cross(head).normalize(),size=(.62+.33*free)*pow(U.zoom.value/.8,.65);
  const shown=smooth(t,0,2.2)*(1-smooth(t,41,43.5));
  U.cometHead.value.copy(head).divideScalar(size);
  U.cometTail.value.set(tail.x,tail.y,tail.z,within(.5*size*pull.dot(side)/speed.lengthSq(),.4));
  U.cometSide.value.set(side.x,side.y,side.z,shown);
  U.cometNear.value=worldWeights[2]+worldWeights[5];
  U.voyage.value.set(cos(lean),sin(lean),age*pace/(.07+.57),free);
  const light=fx[11]*glow*settings.groundLight*shown*(.21+.02*sin(U.time.value*1.7))*Math.min(1.5,pow(head.z,-.8));
  U.novaLight.value.x+=light;U.novaLight.value.y+=.80*light;U.novaLight.value.z+=.72*light;
  place.x+=fx[11]*(within(head.x/head.z,.7*wide)-place.x);
 }
 // Pulsar: the magnetic axis turns on a cone that passes over the valley once per turn.
 {
  const from=new T.Vector3(U.eventPos.value.x,U.eventPos.value.y+.087,1).normalize();
  const down=from.clone().negate();down.y-=.11;down.normalize();
  const axis=new T.Vector3(.28,.93,.22).normalize(),c=-down.dot(axis),s=Math.sqrt(Math.max(0,1-c*c));
  const a=axis.clone().cross(new T.Vector3(1,0,0)).normalize(),b=axis.clone().cross(a),turn=eventAge[8]*2*PI/cycles.pulsar;
  U.beam.value.copy(axis).multiplyScalar(c).addScaledVector(a,s*cos(turn)).addScaledVector(b,s*sin(turn)).normalize();
  const facing=exp(12*(Math.abs(U.beam.value.dot(down))-1));
  U.novaLight.value.x+=.05*fx[8]*glow+.55*facing*fx[8]*glow*(1-worldWeights[4]);
  U.novaLight.value.y+=.08*fx[8]*glow+.75*facing*fx[8]*glow*(1-worldWeights[4]);
  U.novaLight.value.z+=.13*fx[8]*glow+facing*fx[8]*glow*(1-worldWeights[4]);
 }
 // Wormhole: it opens, drifts closer and swallows the view. Journey and Ascension keep their route.
 {
  const t=eventAge[9],tied=!dream&&((route===JOURNEY&&program!==programs.beyond)||route===ASCENSION),count=tied?0:passages(t);
  const left=tied?999:crossingAt+count*cycles.portal-t,since=count?t-(crossingAt+(count-1)*cycles.portal):99;
  const opening=count?smooth(since,5,13):smooth(t,.4,7);
  const size=(program===programs.beyond&&route===JOURNEY?1-smooth(t,53,63):1)*.15*opening*(1+.035*sin(t*.9))*(1+pow(7/(left+.3),2));
  U.portal.value.set(fx[9]*size,fx[9]*Math.max(1-smooth(left,.45,1.7),count?1-smooth(since,.25,1.8):0),glow,1);
  if(fx[9]<.001)U.portal.value.set(0,0,1,1);
  if(!dream&&route!==JOURNEY&&fx[9]>.5&&count>passed){
   selectedWorld=nextWorld[selectedWorld];sceneFade=1;worldWeights.fill(0);worldWeights[selectedWorld]=1;worldMenu(selectedWorld)
  }
  passed=count;
  U.mirrored.value=count%2
 }
}
function showFx(i){
 if(shownFx===i)return;
 shownFx=i;mark('#fxcards',shownPhenomena.indexOf(i));$('#fxNow').textContent=phenomenonNames[i];
 $('#fxButton').classList.toggle('active',i>0);$('#fxButton').title=phenomenonNames[i]+' · Phänomene (P)'
}
function pickFx(i,pair=false){
 selectedFx=i;oldFx.set(fx);fxFade=0;dirty=true;showFx(i);eventAge[i]=0;if(i===7)starView=0;
 if(pair&&(route===JOURNEY||route===ABYSS))pickWorld(activeWorld);
 if(pair&&$('#pairWorld').checked)pickWorld(homes[i])
}
function updatePhenomena(dt){
 if(playing)U.streamClock.value+=dt*speed*settings.dilation*settings.flowRate;
 if(route===JOURNEY){
  const k=journeyIndex(clock),row=itinerary[k],a=transition(clock-row[0],20),prev=itinerary[Math.max(0,k-1)][3];
  selectedFx=row[3];fx.fill(0);fx[prev]=1-a;fx[selectedFx]+=a;showFx(a<.5?prev:selectedFx);fxFade=1
 }else if(dream){
  const [prev,next,a]=dreamPair(1,selectedFx);
  fx.fill(0);fx[prev]=1-a;fx[next]+=a;showFx(a<.5?prev:next)
 }else if(fxFade<1){
  fxFade=Math.min(1,fxFade+dt/2.6);let a=transition(fxFade,1);
  fx.forEach((v,j)=>fx[j]=oldFx[j]*(1-a)+(j===selectedFx?a:0));dirty||=fxFade<1
 }
 // Let Dream drift through the falls and back before the next scene change.
 const drift=dream&&freeTime%dreamLoop<92?windowed(freeTime%dreamLoop,22,56,60,90):0;
 const t=route===ASCENSION?clock:drift*106,arc=route===ASCENSION?1-smooth(t,22,68):0;
 const rise=.22*windowed(t,104,151,152,174);
 const approach=.72*windowed(t,43,103,143,168)+.21*windowed(t,82,106,108,134);
 const high=smooth(t,148,174);
 U.ascent.value.set(approach,rise,high,windowed(t,143,155,158,172));
 const x=.067*Math.sin(U.yaw.value)+U.pan.value*.6;
 const h=.216+.094*fx[5]+settings.skyHeight+.025*Math.sin(U.time.value*.15)+arc*.58+.08*(U.tilt.value-.45);
 U.beacon.value.set(T.MathUtils.lerp(x*(1-high),U.pan.value-.048*U.zoom.value,fx[2]),T.MathUtils.lerp(h*(1-high),U.lift.value,fx[2]));
 const field=fx[1]+fx[3]+fx[4]+fx[5],hole=fx[0]+fx[2]+fx[7];
 U.skyMix.value=field>0?field/(field+hole):0;
 updateEvents(dt)
}
function ascend(){
 if(dream)dreamOff();launch(8);menuState(false)
}
shownPhenomena.forEach(i=>{
 const name=phenomenonNames[i],b=document.createElement('button'),pic=new Image(),label=document.createElement('strong');
 pic.alt='';pic.src=effectImages[i];label.textContent=name;b.append(pic,label);
 b.onclick=()=>{if(dream)dreamOff();if(!i&&route===ASCENSION){const resume=playing;launch(0);if(!resume)$("#play").click()}pickFx(i,true);
  // Quasar and Comet start in their own colours, not in the gold of the opening flight.
  if(i>9&&paletteIndex===8&&$('#pairWorld').checked)palette(0);
  menuState(false)};
 $('#fxcards').append(b)
});
$('#fxButton').onclick=()=>panel(5);$('#ascend').onclick=ascend;
$('#tuneFx').onclick=()=>{panel(2,true);$('#studio').scrollTop=0};
addEventListener('keydown',e=>{
 if(e.ctrlKey||e.altKey||e.metaKey||e.repeat||e.target.tagName==='SELECT')return;
 if(e.key.toLowerCase()==='p'){document.body.classList.remove('clean');panel(5)}
 if(e.key.toLowerCase()==='a')ascend()
});
showFx(1);

for(const row of [
 ['plasmaHeight','Plasmahöhe',0,2,1],['vortexCount','Wirbeldichte',0,6,5,1],
 ['vortexPower','Wirbelstärke',0,2,1],['viscosity','Gasviskosität',.25,3,1],
 ['absorption','Staubabsorption',0,2.5,1],['embers','Glutdichte',0,3,1],
 ['crown','Photonringe',0,3,1],['gradient8','Temperaturgradient',.2,2,1],
 ['burst8','Eruptionsstärke',0,3,1],['roll8','Kamerarolle',-80,80,0,1,'°']
])slider('lab8',...row);
U.abyss={value:new T.Vector4()};
U.eddyTime={value:0};
U.eddies={value:Array.from({length:6},()=>new T.Vector4())};
function update8(dt){
 const auto=dream?freeTime%dreamLoop-dreamCalm:-1,t=route===ABYSS?clock:auto;
 const low=windowed(t,54,102,233,269);
 const orbit=smooth(t,120,200)*Math.PI*2;
 const dust=windowed(t,192,209,221,242);
 const close=windowed(t,227,251,264,284);
 const portrait=U.res.value.x<U.res.value.y;
 const weight=route===ABYSS?1:windowed(auto,0,18,282,300);
 U.bank.value+=settings.roll8*Math.PI/180-(portrait?.29:0)*weight;
 U.zoom.value*=portrait?1-.1*weight:1;
 U.abyss.value.set(low,.84-.49*low+.08*Math.sin(orbit),dust,close);
 if(playing)U.eddyTime.value+=dt*speed*settings.dilation/settings.viscosity;
 const age=U.eddyTime.value;
 U.eddies.value.forEach((v,i)=>{
  const phase=age*.091+i*2.39;
  const life=.5+.5*Math.sin(phase);
  if(!i)v.set(.36*Math.sin(orbit)+.09*Math.sin(phase),1.32+.17*Math.cos(orbit),.61+.07*Math.cos(phase),1.08+.16*Math.sin(age*.31));
  else v.set(1.42*Math.cos(phase)+.25*Math.sin(orbit),1.45+.84*Math.sin(phase*1.35+i),.29+.19*life,(i%2?-1:1)*life);
 });
}
function startAbyss(){
 if(dream)dreamOff();
 launch(9);menuState(false)
}
$('#abyssButton').onclick=startAbyss;
$('#aspect8').onchange=()=>{size();$('#aspect8').blur()};
addEventListener('keydown',e=>{if(!e.ctrlKey&&!e.metaKey&&!e.altKey&&!e.repeat&&e.key.toLowerCase()==='b'&&e.target.tagName!=='SELECT')startAbyss()});

setupWorlds();describe();blending(-1);restore(load('last',null),true);listFavorites();
if(!location.hash&&route!==JOURNEY){setProgram('voyage');routeBadge()}
if(location.hash==='#abyss'||(!location.hash&&!load('last',null))){
 startAbyss();worldWeights.fill(0);worldWeights[0]=1;fx.fill(0);fx[0]=1;sceneFade=fxFade=1;
 entry=null;phase=fadeColor=0;updateArt(3);
}else if(location.hash==='#ascension')ascend();else if(location.hash==='#journey'){setProgram('beyond');startJourney()}else if(location.hash==='#silver'){setProgram('silver');startJourney()}else if(location.hash==='#flight'){setProgram('voyage');startJourney()}else if(location.hash==='#dream')toggleDream();

let sleepId
$('#sleep').onchange=e=>{
 clearTimeout(sleepId)
 const minutes=Number(e.target.value)
 if(minutes)sleepId=setTimeout(()=>{
  if(playing)$('#play').click()
  $('#sleep').value='0';wakeUI();notify('Schlaftimer beendet')
 },minutes*60000)
}
$('#quiet').onchange=e=>{U.quietMode.value=Number(e.target.checked);dirty=true}
$('#ambient').onchange=()=>{if(!$('#ambient').checked)ambience.mute()}
const {close:menuClose}=navigation({setProgram,startJourney,openSystem,closeSystem,menu:solarMenu,explore(){
 if(dream)dreamOff()
 if(route>=JOURNEY)launch(FREE)
 panel(4,true)
},dream(){if(!dream)toggleDream()},studio(){panel(2,true)},wake:wakeUI})

// Compile the next full-screen passes during idle time without changing the displayed frame.
if('requestIdleCallback' in window){
 const queue=[...layered?[fogPass]:[],lens,...reliefs.materials,landscape,...shownWorlds.flatMap(id=>[scapes[id],sightLines[id]]).filter(Boolean),...profiled?[dustPass,webPass]:[],...cosmos,...hiddenWorlds.includes(6)?[]:[cloudPass,cloudJoin],events,wormhole,comet,solarSystem.material]
 const queued=queue.length
 const warm=async()=>{
  if(document.hidden||gl.getContext().isContextLost())return
  const scene=new T.Scene(),next=queue.shift()
  scene.add(new T.Mesh(quad.geometry,next))
  // A program belongs to the colours of its target, and all of these draw into a texture.
  gl.setRenderTarget(post);
  const ready=gl.compileAsync(scene,cam);
  gl.setRenderTarget(null);
  try{await ready}catch(error){console.warn('Shader-Vorladen',error)}
  // Direct3D builds a program with several outputs again when it is first drawn, which holds up the
  // picture for a while. A quiet moment in the menu is better for that than the arrival at the hole.
  if(next===fogPass){
   while(solarOpen&&(solarMenu.zoom.mode!=='rest'||performance.now()-lastInput<700))await new Promise(done=>setTimeout(done,150))
   if(solarOpen)draw(fogPass,fogLayers)
  }
  // With their programs ready, the maps take a moment and no journey has to wait for them.
  if(queue.length===queued-reliefs.materials.length-(layered?2:1))reliefs.shape(tier)
  if(queue.length)requestIdleCallback(warm)
 }
 requestIdleCallback(warm)
}
