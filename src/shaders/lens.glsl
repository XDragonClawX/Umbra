// Built in up to two passes. FOG_ONLY integrates the soft, expensive fog into a small target,
// one layer per stretch between disc crossings. FOG_LAYERS renders everything else at full
// resolution and puts the layers back between the crossings. Without either, one pass does it all.
#ifdef FOG_ONLY
layout(location=0) out vec4 layer0;
layout(location=1) out vec4 layer1;
layout(location=2) out vec4 layer2;
layout(location=3) out vec4 layer3;
#endif
#ifdef FOG_LAYERS
uniform sampler2D fog0,fog1,fog2,fog3;
#endif
uniform int tier;
uniform float matter,temperature,doppler,erupt,rays,fieldStrength;
varying vec2 st;
uniform sampler2D sky,noise;
uniform vec2 res;
uniform float time,tilt,yaw,zoom,bank,pan,lift;
uniform int mode;
const float PI=3.14159265;
float n(vec2 p){return textureLod(noise,p/512.,0.).r;}
float fb(vec2 p){return n(p)*.49+n(p*2.08)*.26+n(p*4.3)*.14+n(p*8.6)*.075+n(p*17.)*.035;}
vec2 rot(vec2 p,float a){return mat2(cos(a),sin(a),-sin(a),cos(a))*p;}
vec3 cosmos(vec3 d){
 vec2 uv=vec2(atan(d.z,d.x)/(2.*PI)+.5,asin(clamp(d.y,-1.,1.))/PI+.5);
 vec2 dx=dFdx(uv),dy=dFdy(uv);dx.x-=round(dx.x);dy.x-=round(dy.x);
 vec3 s=textureGrad(sky,uv,dx,dy).rgb;
 vec2 p=d.xy*9.+d.z*vec2(4.,2.);
 float band=dot(d,normalize(vec3(.48,1.,.24)))+.32*(fb(p)-.5);
 float w=fb(p*3.+fb(p*2.)*4.);
 float dust=pow(w,3.)*exp(-abs(band)*5.);
 return s*.54+vec3(.00055,.00094,.0022)+dust*.84*mix(vec3(.09,.11,.34),vec3(.27,.124,.065),smoothstep(.42,.75,fb(p*.6)));
}
// Local equatorial patch viewed at grazing incidence. The foreground is
// integrated in camera-relative disc coordinates before HDR bloom.
uniform float plasmaHeight,vortexCount,vortexPower,viscosity,absorption,embers,crown,gradient8,burst8,eddyTime;
uniform vec4 abyss;
uniform vec4 eddies[6];
float ridge8(float x){return exp(-abs(x)*13.);}
vec2 curl8(vec2 p,out float well){
 well=0.;
 for(int i=0;i<6;i++){
  if(float(i)>=vortexCount||i>tier*2+1)break;
  vec4 e=eddies[i];
  vec2 d=(p-e.xy)/e.z;
  float r2=dot(d,d);
  if(r2>10.)continue;
  float a=e.w*vortexPower*exp(-.51*r2);
  well+=abs(a)*exp(-r2*2.);
  p=e.xy+rot(d,a*3.47)*e.z;
 }
 return p;
}
float relief8(vec2 p){
 float w=0.;
 vec2 q=p;
 if(vortexCount>0.){vec2 d=p-eddies[0].xy;w=exp(-6.*dot(d,d))*vortexPower;}
 q+=vec2(.26,-.048)*eddyTime;
 float swell=n(q*vec2(.68,2.4));
 return plasmaHeight*(.14*(swell-.5)+.058*(n(q*vec2(2.,7.)+swell)-.5)-.067*w);
}
vec3 sea8(vec3 back,vec2 screen){
 float strength=abyss.x;
 if(strength<.0001||screen.y>-.025)return back;
 float down=-screen.y-.021;
 float altitude=abyss.y;
 vec3 ray=vec3(screen.x,-down,1.);
 float nearT=(altitude-.13*plasmaHeight)/down;
 float farT=(altitude+.21*plasmaHeight)/down;
 if(nearT>12.)return back;
 float t=max(.03,nearT),prev=t;
 int count=tier==0?4:(tier==1?8:14);
 float stepT=(farT-t)/float(count);
 float lastGap=1.;
 for(int i=0;i<15;i++){
  if(i>count)break;
  float gap=altitude-down*t-relief8(t*ray.xz);
  if(gap<=0.){t=mix(prev,t,lastGap/max(.0001,lastGap-gap));break;}
  prev=t;lastGap=gap;t+=stepT;
 }
 vec2 p=ray.xz*t;
 float depth=1.-smoothstep(4.,11.,t);
 if(depth<=.001)return back;
 float well;
 vec2 drift=p+vec2(.13,-.055)*eddyTime;
 vec2 waves=vec2(fb(drift*4.3),fb(drift*3.9+21.))-.5;
 vec2 q=curl8(p+.057*waves,well);
 vec2 m=q+vec2(.26,-.048)*eddyTime;
 float warp=fb(m*1.52);
 vec2 band=m*vec2(1.35,6.8)+warp*1.55;
 float strand=fb(band);
 float fine=fb(band*4.8+strand*2.7);
 float billow=fb(m*7.+fine*1.2);
 vec2 lava=drift*vec2(12.,18.)+waves*2.1;
 float knot=fb(lava+warp*.85);
 float flake=n(lava*4.+billow*1.6);
 float fracture=fb(lava*2.5+1.6*knot);
 if(tier==2)fine+=.114*(fb(m*90.+fine*4.)-.5);
 float v=.57*strand+.2*fine+.15*billow+.08*knot+.17*(fracture-.5);
 float edge=ridge8(v-.64)*smoothstep(.41,.69,fine);
 float dust=smoothstep(.46,.79,knot+.27*(fracture-.5)+.37*(billow-.5));
 float heat=clamp(gradient8*(v-.47)*2.65+.38+.12*well,0.,1.);
 vec3 tint=mix(vec3(.33,.033,.01),vec3(1.,.34,.045),heat);
 tint=mix(tint,vec3(1.,.91,.54),smoothstep(.68,1.,heat));
 float pulse=pow(max(0.,sin(q.x*4.+q.y*2.+time*1.4+warp*5.)),12.);
 float vein=exp(-abs(strand+.15*warp-.68)*25.)*(.23+1.5*knot);
 float light=.14*exp(11.*(v-.5))+vein*(.21+1.34*well)+edge*(.67+burst8*2.3*pulse);
 light*=.34+2.55*knot*knot;
 float ash=exp(-absorption*4.3*dust);
 vec3 col=tint*light*ash+vec3(1.,.51,.16)*vein*pow(fracture,3.)*2.6*ash;
 col+=vec3(1.,.26,.044)*ridge8(dust-.54)*.095*absorption;
 float fleck=smoothstep(.69,.94,flake)*smoothstep(.49,.67,knot)*embers;
 col+=vec3(1.,.55,.14)*fleck*(1.9+burst8*4.*pulse);
 col*=.47+.71*smoothstep(.32,3.,t);
 col+=vec3(.17,.043,.009)*smoothstep(1.1,5.,t);
 float veil=abyss.z*smoothstep(.21,.76,fb(m*.82+time*.09));
 col=mix(col,vec3(.024,.006,.003)+fleck*vec3(1.,.35,.04),veil);
 return mix(back,col,strength*depth*smoothstep(.0,.115,down));
}

// Backtrace a parcel along a logarithmic spiral with radial acceleration.
vec2 flow(vec2 dir,float r,float age){
 float origin=pow(pow(r,1.5)+1.55*age,.666667);
 return rot(dir,yaw-4.9*log(origin/r))*origin;
}
float discEdge(float r){
 return smoothstep(1.65,3.45,r)*mix(.13,1.,smoothstep(2.35,3.58,r))*(1.-smoothstep(8.,16.,r));
}
vec4 gas(float r,vec3 pos,float L,float phase){
 float edge=discEdge(r);

 vec2 parcel=flow(normalize(pos.xz),r,phase);
 vec2 p=normalize(parcel);
 float warp=fb(parcel*1.65);
 float a=log(length(parcel))+.086*(warp-.5);
 vec2 q=vec2(a*71.,0.)+p*6.;
 float streams=fb(q)+.45*fb(q*3.1)+.22*fb(q*8.);
 float density=matter*exp((streams-.835)*2.25+(warp-.5)*3.65);
 float g=sqrt(max(.001,1.-1.5/r+.41012*pow(r,-1.5)))/max(.34,1.+(.29-L*doppler)*.7071*pow(r,-1.5));
 float heat=temperature*pow(3.2/r,.78*gradient8)*pow(g,.63)*pow(density,.17);
 vec3 tint=mix(vec3(1.,.084,.014),vec3(1.,.36,.09),smoothstep(.22,.82,heat));
 tint=mix(tint,vec3(1.,.88,.66),smoothstep(.78,1.52,heat));
 tint=mix(tint,vec3(.39,.73,1.),smoothstep(.94,1.47,heat));
 float flux=2.11*pow(3.25/r,2.85)*density*pow(g,2.24);
 float soot=smoothstep(.57,.82,warp+.19*(streams-.8))*smoothstep(3.,7.,r);
 float grain=n(parcel*102.);
 float sparks=embers*smoothstep(.82,.99,grain)*smoothstep(.54,.77,warp);
 return vec4(edge*(tint*flux*exp(-absorption*soot*3.)+sparks*vec3(2.,.84,.24)),edge*.94);
}


uniform float jets;uniform vec4 disturbers[5];
vec3 galaxy(vec3 d,vec3 anchor,float size,float spin){
 vec3 ax=normalize(cross(anchor,vec3(0,1,0))),ay=cross(ax,anchor);
 if(dot(anchor,d)<.95)return vec3(0.);
 vec2 p=rot(vec2(dot(ax,d),dot(ay,d)),spin)/size;p.y*=2.6;
 float r=length(p);
 if(r>2.7)return vec3(0.);
 float cloudiness=fb(rot(p,r*3.)*14.);
 float arms=.5+.5*cos(2.*atan(p.y,p.x)-6.*log(.1+r)+cloudiness*3.);
 return (vec3(.23,.36,.78)*arms*cloudiness*exp(-r*2.7)+vec3(.87,.64,.48)*exp(-r*14.))*(1.-smoothstep(1.6,2.7,r));
}
float cloud(vec2 q){return textureLod(noise,q/512.,0.).r;}
uniform highp sampler3D turbulence;
uniform float invDistance, immersion;
float field(vec3 p){
 return textureLod(turbulence,(p+.5)/96.,0.).r;
}
// Mean of exp(-a|x|) between two points. Sheets thinner than a step keep their share this way,
// where single samples would hit or miss them and leave ripples in the shadow.
float sheet(float a,float from,float to){
 float d=to-from;
 if(abs(d)<.02)return exp(-a*abs(.5*(from+to)));
 return (sign(to)*(1.-exp(-a*abs(to)))-sign(from)*(1.-exp(-a*abs(from))))/(a*d);
}
// Mean of the filaments met last, for the prominences.
float weave=.33;
// The filaments and their extinction share a comoving material coordinate.
// Two timed parcels prevent unbounded shear in the thin inner spiral arms.
// ds is the length of the whole step, part the share this sample stands for.
// The limits on ds, in units of reach, apply to the step, so its total does not depend on the split.
float reach=2.;
vec3 heatTint(){return mix(vec3(1.16,.65,.36),vec3(.62,1.02,1.8),smoothstep(.45,1.55,temperature))*vec3(1.12,1.19,.93);}
vec3 shafts(vec3 p,float r,float h,float smoke,float dh,float da){
 float event=pow(max(0.,cos(time*.54+1.4)),8.),az=atan(p.z,p.x)+yaw-.34*time;
 float beam=mix(pow(max(0.,cos(az*13.+.53*h+2.*smoke)),9.),.13,smoothstep(.03,.075,da+.04*dh));
 return rays*beam*vec3(.99,.52,.24)*exp(-.51*abs(h)-.26*r)*(.13+.71*event);
}
// dh, da and wind: how far height, azimuth and the phase of the spiral move along the sample.
// Whatever turns too far within one sample is replaced by its mean.
vec3 fog(vec3 p,float ds,float part,float L,float dh,float da,float wind,inout float tr){
 float r=length(p.xz),h=p.y/(.059*r+.062);
 if(abs(h)>4.4||r<1.38||r>17.)return vec3(0.);
 float edge=smoothstep(1.48,3.8,r)*(1.-smoothstep(10.,17.,r));
 // Above the gas only the shafts are left.
 if(abs(h)>3.1)return tr*edge*shafts(p,r,h,.5,dh,da)*part*min(ds,1.5*reach)*.72*heatTint()*(1.-immersion*.33);
 float wake=0.;
 if(tier>0){
 for(int i=0;i<5;i++){
 vec3 delta=p-disturbers[i].xyz;
 float power=disturbers[i].w*max(0.,1.-dot(delta,delta)*.52);
 p.xz+=vec2(-delta.z,delta.x)*power*power*1.46;
 h+=power*sin(time*3.+delta.x*5.);
 wake+=power;
 }
 }
 float age=mod(time,8.),f=0.,ribbon=0.,smoke=0.,layer=0.;
 float shear=atan(p.z,p.x)+yaw+4.9*log(r);
 float waving=sin(4.*shear-.82*time)*(1.-smoothstep(.4,1.2,wind))+.45*sin(9.*shear+1.6*time)*(1.-smoothstep(.2,.55,wind));
 h-=.24*waving*plasmaHeight;
 if(r>3.&&r<12.&&vortexCount>.5){
  vec2 disc=rot(p.xz,yaw);
  for(int j=0;j<6;j++){
   if(float(j)>=vortexCount||j>2*tier+1)break;
   vec4 eddy=eddies[j];
   float a=float(j)*2.399-eddyTime*.124;
   vec2 anchor=rot(vec2(5.9+eddy.x,eddy.y),a);
   vec2 delta=disc-anchor;
   float amp=eddy.w*vortexPower*max(0.,1.-dot(delta,delta)/6.);
   disc=anchor+rot(delta,amp*amp*2.6);
   h+=amp*.57;
  }
  p.xz=rot(disc,-yaw);
 }
 float blur=smoothstep(.55,1.4,wind);
 if(blur<1.)for(int k=0;k<2;k++){
  float blend=.5+(float(k)-.5)*cos(age*.39269908);
  vec2 parcel=flow(normalize(p.xz),r,age+8.*float(k));
  vec3 q=vec3(parcel*1.34,h*.87);
  vec3 warp=vec3(field(q*.73),field(q*.71+13.7),field(q*.77-17.5))-.5;
  q+=warp*1.65;
  vec3 tmp=vec3(normalize(parcel)*5.,length(parcel)*5.8+h*1.3);
  tmp+=warp*2.7;
  float billows=.48*field(q)+.29*field(q*2.13)+.15*field(q*4.47)+.08*field(q*9.12);
  float thread=field(tmp*.93+billows*1.55);
  float braid=sin(31.*thread+billows*17.+h*.75);
  float thin=pow(max(0.,1.-abs(braid)),3.);
  f+=blend*billows;
  ribbon+=blend*(.45*thread+.55*thin);
  layer+=blend*field(tmp*.4+1.48*billows);
  smoke+=blend*field(q*.55-billows+vec3(3.1,-.8,1.4));
 }
 f=mix(f,.52,blur);ribbon=mix(ribbon,.34,blur);smoke=mix(smoke,.5,blur);layer=mix(layer,.5,blur);
 weave=ribbon;
 float spread=1.+.1*dh*dh;
 float hot=exp(5.4*(f-.5)+1.85*(ribbon-.33)-.60*h*h/spread)*inversesqrt(spread);
 float g=1./max(.58,1.-doppler*.707*L*pow(max(3.,r),-1.5));
 float path=matter*hot*edge*part*min(ds,2.4*reach);
 float soot=smoothstep(.43,.75,smoke+.27*(layer-.5))*smoothstep(4.4,8.,r);
 soot*=absorption;
 float tau=path*(.056+.32*soot)+part*min(ds,2.*reach)*.14*soot*exp(-.30*h*h)*edge;
 float prev=tr;tr*=exp(-min(7.,tau));
 vec3 tint=mix(vec3(1.,.092,.018),vec3(1.,.56,.23),smoothstep(.19,.83,f+.19*(g-1.)));
 tint=mix(tint,vec3(.57,.81,1.),smoothstep(1.18,1.84,g+.32*(ribbon-.25)));
 float loose=smoothstep(.25,.8,wind);
 float pulse=mix(pow(max(0.,cos(shear*3.-time*1.95)),24.),.08,loose);
 float flare=pulse*(.24+1.4*pow(.5+.5*sin(.36*time+.54*sin(.71*time)),3.))*pow(max(0.,sin(.87*time+2.*r)),8.);
 float radiance=pow(3.55/max(3.,r),2.65)*g*(.312+flare*1.28+.17*wake);
 float absorb=tau<.001?1.:(1.-exp(-tau))/tau;
 vec3 result=tint*path*radiance*absorb*max(.025,1.-.68*soot);
 // Intermittent loops of plasma arch over the co-rotating disc.
 float arc=sin(2.*shear-.54*time);
 float height=1.98*arc+.54*sin(6.*shear+time*.28)+.46*(f-.5);
 float strand=sheet(5.7,h-height-.5*dh,h-height+.5*dh)*pow(max(0.,sin(3.*shear-.51*time)),6.);
 float loopOffset=.22+.13*sin(7.*shear+.3*time);
 strand+=.31*sheet(9.,h-height-loopOffset-.5*dh,h-height-loopOffset+.5*dh)*pow(max(0.,sin(3.*shear-.51*time)),5.);
 strand=mix(strand,.0095*(1.-smoothstep(1.4,3.,abs(h))),loose);
 result+=fieldStrength*edge*strand*vec3(1.,.34,.067)*part*min(ds,.7*reach)*(.32+.68*ribbon)*(.15+.45*pow(sin(.34*time+r*.39)*.5+.5,3.));
 // Volumetric shafts. Turned too far within one sample, they blend into their mean.
 result+=edge*shafts(p,r,h,smoke,dh,da)*part*min(ds,1.5*reach)*(.39+ribbon);
 result*=heatTint();

 return prev*result*(1.-immersion*.33);
}

// Backward Kerr null geodesic in Mino time, Rs=1. Use a unit direction
// with frame dragging factored out to avoid the polar-coordinate singularity.
uniform float spin;
float radial(float u,float A,float B,float C){return u*(A+u*(1.5*B-2.*C*u));}
// Intermittent plasma prominences: thin walls around the ring near r=4.9, met at most once per step.
// a and b hold radius and height at both ends of the step, turn its change in azimuth.
vec3 prominence(vec2 a,vec2 b,float az,float turn,float stepM){
 float event=pow(max(0.,cos(time*.54+1.4)),8.);
 if(event<.0005||erupt*burst8<=0.||max(a.x,b.x)<3.||min(a.x,b.x)>7.)return vec3(0.);
 float dr=b.x-a.x,s=.5,wall=4.9;
 for(int i=0;i<2;i++){
  wall=4.9+.76*sin((az+s*turn-.34*time)*3.+time);
  s=abs(dr)<.001?.5:clamp((wall-a.x)/dr,0.,1.);
 }
 float around=az+s*turn,r=mix(a.x,b.x,s),h=mix(a.y,b.y,s);
 float shear=around+4.9*log(r);
 h-=.24*plasmaHeight*(sin(4.*shear-.82*time)+.45*sin(9.*shear+1.6*time));
 float lobe=cos((around-.34*time)*3.),d=.5*abs(b.y-a.y)*min(1.,.35/max(.001,abs(dr)));
 float loop=abs(h)-(.6+3.45*event)*lobe;
 float burst=event*sheet(6.,a.x-wall,b.x-wall)*sheet(2.8,loop-d,loop+d)*smoothstep(.15,.87,lobe)*(1.-smoothstep(3.9,4.6,abs(h)));
 vec3 light=burst8*erupt*burst*vec3(3.9,1.48,.57)*min(stepM*r*r,2.4)*(.6+2.*weave);
 return light*heatTint()*(1.-immersion*.33);
}
// Radius and height in units of the local thickness.
vec2 station(vec3 n,float u){
 float r=length(n.xz)/u;
 return vec2(r,n.y/(u*(.059*r+.062)));
}
// Light in rgb, transmission in a.
vec4 traverse(vec3 ray,vec3 from){
 // Resolve the wakes nearest to the moving camera with constant-distance samples.
 if(immersion<.002)return vec4(0.,0.,0.,1.);
 float trans=1.;
 vec3 lit=vec3(0.);
 int samples=tier==0?12:(tier==1?21:32);
 vec3 origin=from/max(.06,invDistance);
 float ds=3.15/float(samples);
 float materialTime=mod(time,120.);
 for(int i=0;i<32;i++){
  if(i>=samples)break;
  float distance=(float(i)+.5)*ds;
  vec3 p=origin+ray*distance;
  float r=length(p.xz);
  float h=p.y/(.33+.035*r);
  if(abs(h)>3.)continue;
  vec3 q=vec3(p.x*.9+materialTime*1.45,h*2.18,p.z*3.-materialTime*.71);
  float w=field(q*.47+vec3(0.,time*.17,0.));
  q.y+=.83*sin(.62*q.x+w*3.1);
  q.z+=w*1.85;
  vec3 drift=vec3(field(q*.55),field(q*.62+12.7),field(q*.74-6.3))-.5;
  q+=drift*1.25;
  float fine=field(q*4.1);
  float f=.52*field(q)+.29*field(q*2.1)+.14*fine+.05*field(q*9.3);
  float fil=exp(-abs(f-.548)*46.);
  float cloud=smoothstep(.38,.75,f+.4*(w-.5));
  float density=(cloud*cloud*1.95+.19*fil)*exp(-h*h*.59)*smoothstep(.0,.32,distance);
  float transmission=exp(-density*ds*.76);
  vec3 light=mix(vec3(.018,.004,.006),vec3(1.52,.46,.085),smoothstep(.22,.74,w+.4*drift.z));
  light*=.19+.96*fil+fine*.31;
  lit+=trans*(1.-transmission)*light;
  trans*=transmission;
 }
 return vec4(lit,trans);
}

// Fog along the stretch [start,end] of one geodesic step.
vec3 haze(vec3 n,vec3 nextN,float u,float nextU,float twist,float drag,float stepM,float L,float start,float end,inout float tr){
 vec3 sum=vec3(0.);
 float mid=.5*(u+nextU);
#ifdef FOG_ONLY
 // Far out a step covers a long way and needs more samples.
 int sub=tier==2?(mid>.2?2:3):(mid>.11?1:2);
#else
 int sub=1;
#endif
 reach=tier==2?3.:2.;
 float spread=sub>1?1.:smoothstep(.0,.26,immersion)*(1.-smoothstep(.275,.33,mid));
 if(immersion>.00001&&mid<.33){
  sub=tier==0?2:(tier==1?4:6);reach=float(sub);
 }
 float ua=max(.03,mix(u,nextU,start)),ub=max(.03,mix(u,nextU,end));
 vec2 a=station(normalize(mix(n,nextN,start)),ua),b=station(normalize(mix(n,nextN,end)),ub);
 float sweep=atan(n.x*nextN.z-n.z*nextN.x,dot(n.xz,nextN.xz))-drag,before=tr;
 // Only the stretch inside the gas is sampled. Judged by its middle alone, a long step would
 // count fully or not at all, which leaves lines where the disc is seen at a low angle.
 // Along the chord both the height and the thickness change evenly.
 vec2 thick=.059*vec2(a.x,b.x)+.062,y=vec2(a.y,b.y)*thick;
 vec2 top=y-4.4*thick,low=-y-4.4*thick;
 float enter=0.,leave=1.;
 if(top.x>0.)enter=top.y<0.?top.x/(top.x-top.y):1.;else if(top.y>0.)leave=top.x/(top.x-top.y);
 if(low.x>0.)enter=max(enter,low.y<0.?low.x/(low.x-low.y):1.);else if(low.y>0.)leave=min(leave,low.x/(low.x-low.y));
 if(leave>enter){
  vec2 ends=vec2(enter,leave),h=mix(y.xx,y.yy,ends)/mix(thick.xx,thick.yy,ends);
  float share=(leave-enter)/float(sub);
  for(int part=0;part<6;part++){
   if(part>=sub)break;
   float at=mix(enter,leave,mix(.5,(float(part)+.5)/float(sub),spread));
   // From evenly spaced places on the chord back to the parameter of the step.
   float phase=mix(start,end,at*ua/mix(ub,ua,at));
   vec3 p=normalize(mix(n,nextN,phase))/max(.03,mix(u,nextU,phase));
   p.xz=rot(p.xz,-twist-phase*drag);
   sum+=fog(p,stepM/(ua*ub),(end-start)*share,L,abs(h.y-h.x)/float(sub),abs(sweep)*(end-start)*share,abs(sweep)*(end-start)*share+4.9*share*abs(b.x-a.x)/max(1.,min(a.x,b.x)),tr);
  }
 }
 sum+=(end-start)*mix(before,tr,.5)*prominence(a,b,atan(n.z,n.x)+yaw-twist+start*sweep,sweep*(end-start),stepM);
 return sum;
}

//CLOUDS
// 1 while the Sea of Clouds covers the lower part of the picture. Nothing has to be worked out behind it,
// a dim even tone stands in for the exposure.
uniform float cloudCover;
#if defined(FOG_LAYERS)||defined(FOG_ONLY)
//RESAMPLE
// Behind the dense dust of the Stellar Nursery only a faint glow of the hole remains. A coarse picture
// of it is enough there, with fog in longer steps. veiled: 0 no dust, 1 full picture, 2 the coarse one, only where it is needed.
uniform float veiled;
uniform sampler2D dustFrame,behindDust;
bool dense(float reach,float limit){
 vec2 e=reach/res;vec4 v=vec4(texture2D(dustFrame,st+e).a,texture2D(dustFrame,st-e).a,texture2D(dustFrame,st+vec2(e.x,-e.y)).a,texture2D(dustFrame,st+vec2(-e.x,e.y)).a);
 if(veiled>1.5)v=-v;
 return max(max(v.x,v.y),max(v.z,v.w))<limit;
}
#endif
void main(){
 bool rough=false;
#ifdef FOG_ONLY
 rough=veiled>.5&&dense(6.,.09);
 if(cloudCover>.5&&aboveEdge(cloudRay(cloudScreen(st,res)))<-.08){layer0=layer1=layer2=layer3=vec4(0.);return;}
#else
 if(cloudCover>.5&&aboveEdge(cloudRay(cloudScreen(st,res)))<-.05){gl_FragColor=vec4(.16,.09,.05,1.);return;}
#ifdef FOG_LAYERS
 rough=veiled>1.5;
 if(veiled>1.5&&dense(3.,-.24)){gl_FragColor=vec4(0.,0.,0.,1.);return;}
 if(veiled>.5&&veiled<1.5&&dense(2.,.10)){gl_FragColor=vec4(min(resample(behindDust,st).rgb,26.),1.);return;}
#endif
#endif
 vec2 screen=rot((st-.5)*res/min(res.y,res.x*1.12)-vec2(pan,lift),-bank);
 vec2 v=screen/max(length(screen),.000001);
 float flatB=max(.001,length(screen)*12.8/zoom);
 float b=flatB*inversesqrt(1.+flatB*flatB*invDistance*invDistance*(1.-invDistance)),c=cos(tilt),s=sin(tilt);
 vec3 from=vec3(0.,s,c),side=vec3(v.x,v.y*c,-v.y*s);
 float L=b*v.x*c,Q=b*b-L*L-spin*spin*s*s;
 float A=spin*spin-Q-L*L,B=Q+(L-spin)*(L-spin),C=spin*spin*Q;
 float w=max(1.3,sqrt(max(.0,-A)));
 // A whole number of steps per half orbit, so every disc crossing of a ray has the
 // same phase within its step.
 float da=PI/(rough||tier==0?19.:(tier==1?30.:47.));
 float stepM=da/w,k=2.*(1.-cos(da))/(w*w);
 // Begin a fraction of a step behind the camera, chosen to put the crossings in
 // mid-step. With a free phase the thin fog layer slips between samples and
 // leaves radial seams. The latitude oscillates with frequency swing.
 float swing=sqrt(max(.01,-A-spin*spin)),slope=b*side.y;
 swing=sqrt(swing*swing+1.5*spin*spin*(s*s+slope*slope/(swing*swing)));
 float meet=atan(abs(s),(s<0.?1.:-1.)*slope/swing)/(swing*stepM);
 // Inside the fog the free phase is less visible than the pattern this would add.
 float lead=fract(.5-meet)*(1.-smoothstep(0.,.03,invDistance));
 float u=invDistance;
 float radialSpeed=sqrt(max(.0,1.+u*u*(A+u*(B-C*u))));
 float now=lead*da,before=now+da,pull=radial(u,A,B,C)/(w*w);
 vec3 n=from*cos(now)-b*side*sin(now)/w,prevN=from*cos(before)-b*side*sin(before)/w;
 float prevU=u+(1.-cos(before))*pull-sin(before)/w*radialSpeed,twist=0.,tr=1.,steps=0.;
 u+=(1.-cos(now))*pull-sin(now)/w*radialSpeed;
 vec3 col=vec3(0.);bool escaped=false;int hits=0,part=0;
#ifdef FOG_ONLY
 vec4 layers[3];layers[0]=layers[1]=layers[2]=vec4(0.,0.,0.,1.);
 float open=1.;
#endif
#ifdef FOG_LAYERS
 vec4 layers[3];
 layers[0]=texture2D(fog0,st);layers[1]=texture2D(fog1,st);layers[2]=texture2D(fog2,st);
#endif
 for(int i=0;i<224;i++){
  float nextU=2.*u-prevU+k*radial(u,A,B,C);
  vec3 nextN=2.*n-prevN+k*((A-2.*spin*spin*n.y*n.y)*n+vec3(0.,spin*spin*n.y,0.));
  float mid=.5*(u+nextU);
  float drag=stepM*spin*mid*(1.-spin*L*mid)/max(.06,1.-mid+spin*spin*mid*mid);
  // Fog in front of the disc, the disc itself, then the fog behind it.
  float cut=n.y*nextN.y<0.?n.y/(n.y-nextN.y):-1.;
  bool hazy=mid>.056&&mid<.72&&mode!=1;
#ifndef FOG_LAYERS
  if(hazy)col+=haze(n,nextN,u,nextU,twist,drag,stepM,L,i==0?lead:0.,cut<0.?1.:cut,tr);
#endif
  if(cut>=0.){
#ifdef FOG_LAYERS
   if(part<3){col+=tr*layers[part].rgb;tr*=layers[part].a;part++;}
#endif
#ifdef FOG_ONLY
   if(part<2){layers[part]=vec4(col,tr);part++;open*=tr;col=vec3(0.);tr=1.;}
#endif
   float r=1./max(.001,mix(u,nextU,cut));
   if(r>1.49&&r<16.){
#ifdef FOG_ONLY
    open*=1.-.94*discEdge(r)*(1.-immersion);
#else
    vec3 pos=normalize(mix(n,nextN,cut));pos.xz=rot(pos.xz,-twist-cut*drag);
    float age=mod(time,8.);
    vec4 light=mix(gas(r,pos,L,age),gas(r,pos,L,age+8.),.5+.5*cos(age*.39269908));
    float thin=1.-immersion;col+=light.rgb*tr*thin;tr*=1.-light.a*thin;hits++;
#endif
   }
#ifndef FOG_LAYERS
   if(hazy)col+=haze(n,nextN,u,nextU,twist,drag,stepM,L,cut,1.,tr);
#endif
  }
  steps+=1.;
  if(nextU<0.&&i>0){n=normalize(mix(n,nextN,u/(u-nextU)));escaped=true;break;}
#ifdef FOG_ONLY
  if(nextU>1.189||open*tr<.008)break;
#else
  if(nextU>1.189||tr<.008)break;
#endif
  prevN=n;n=nextN;prevU=u;u=nextU;twist+=drag;
 }
 vec3 sight=normalize(-from+side*(flatB*invDistance));
#ifdef FOG_ONLY
 layers[part]=vec4(col,tr);
 layer0=min(layers[0],26.);layer1=min(layers[1],26.);layer2=min(layers[2],26.);
 layer3=traverse(sight,from);
#else
#ifdef FOG_LAYERS
 for(int i=0;i<3;i++)if(i>=part){col+=tr*layers[i].rgb;tr*=layers[i].a;}
#endif
 vec3 d=normalize(n);d.xz=rot(d.xz,-twist);
 vec2 skyPlane=rot((st-.5)*res/min(res.y,res.x*1.12),-bank);
 vec3 ray=normalize(-from+1.12*vec3(skyPlane.x,c*skyPlane.y,-s*skyPlane.y));
 float startAngle=atan(flatB*invDistance);
 vec3 reference=-from*cos(startAngle)+side*sin(startAngle);
 vec3 axis=cross(reference,d);
 float cs=clamp(dot(reference,d),-1.,1.);
 vec3 skyDir=normalize(ray+cross(axis,ray)+cross(axis,cross(axis,ray))/max(.0001,1.+cs));
 if(cs<-.995)skyDir=d;skyDir.xz=rot(skyDir.xz,yaw);
 vec3 background=cosmos(skyDir);
 background+=2.3*galaxy(skyDir,normalize(vec3(.192,-.163,-.968)),.165,.48);
 background+=1.28*galaxy(skyDir,normalize(vec3(-.263,-.24,-.934)),.081,-.93);
 if(tier>0){
 background+=galaxy(skyDir,normalize(vec3(.64,.19,-1.)),.107,.62);
 background+=galaxy(skyDir,normalize(vec3(-.69,-.55,-1.)),.058,-.52);
 background+=galaxy(skyDir,normalize(vec3(.46,-.36,1.)),.143,-.23);
 }
 if(escaped&&mode!=2)col+=background*tr*tr*exp(-3.8*col.r);
 // Critical curve from simultaneous R(u)=R'(u)=0 at fixed screen azimuth.
 float critical=2.598-2.*spin*v.x*c;
 float root=.67+.21*v.x*c;
 for(int j=0;j<4;j++){
  float m=v.x*c,a2=spin*spin;
  float aa=a2*(1.+s*s)-critical*critical;
  float bb=critical*critical-2.*spin*critical*m+a2*c*c;
  float cc=a2*(critical*critical*(1.-m*m)-a2*s*s);
  float deriv=2.*aa+3.*bb*root-4.*cc*root*root;
  float F=1./(root*root)+aa+root*(bb-cc*root);
  float db=-2.*critical+root*(2.*critical-2.*spin*m-2.*a2*critical*(1.-m*m)*root);
  critical-=F/db;
  root-=deriv/(3.*bb-8.*cc*root);
 }
 float pixel=12.8/(zoom*min(res.y,res.x*1.12));
 float gap=b-critical;
 float ring=exp(-abs(gap)/max(.004,pixel*.57))+.34*exp(-abs(gap-.046)/max(.005,pixel*.47))+.11*exp(-abs(gap-.127)/max(.009,pixel*.62));
 float upper=smoothstep(-.21,.68,v.y);
 float halo=0.;
 for(int j=1;j<=4;j++){
  float f=float(j),offset=.058*f*f*(.79+.33*s+.11*v.x);
  float width=max(.012+.006*f,pixel*.51);
  halo+=exp(-abs(gap-offset)/width)*(.89-.15*f);
 }
 col+=crown*upper*halo*vec3(1.46,.69,.19)*(.52+.48*tr)*(.86+.42*v.x);
 col+=crown*vec3(1.,.75,.41)*ring*(.28+.85*tr)*mix(1.,tr,immersion);
 if(jets>0.&&c>.08){
  vec2 p=screen*12.8/zoom;
  float h=abs(p.y)/c;
  float width=.095+.046*h;
  float jet=exp(-pow(abs(p.x-.11*sin(h*2.6-time*2.))/width,2.))*smoothstep(2.4,4.,h)*exp(-h*.076);
  col+=jets*fieldStrength*(.82+.18*sin(time*2.7))*vec3(.32,.54,1.)*jet*(.25+fb(vec2(p.x*7.,h*1.7-time*4.)))*smoothstep(.13,.41,c)*smoothstep(2.4,3.7,b);
 }
 if(mode==0&&immersion>=.002){
#ifdef FOG_LAYERS
  vec4 near=texture2D(fog3,st);
#else
  vec4 near=traverse(sight,from);
#endif
  col=mix(col,near.rgb+near.a*col,immersion*.77);
 }
 if(mode==0)col=sea8(col,screen);
 if(mode==3)col=escaped?d*.45+.45:vec3(0.);
 if(mode==4)col=vec3(steps/165.,float(hits)*.32,escaped?.4:0.);
 gl_FragColor=vec4(clamp(col,0.,26.),1.);
#endif
}
