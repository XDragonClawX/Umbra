uniform float matter,temperature,doppler,erupt,rays,fieldStrength;
varying vec2 st;
uniform sampler2D paths,sky,noise;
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
// Backtrace a parcel along a logarithmic spiral with radial acceleration.
vec2 flow(vec2 dir,float r,float age){
 float origin=pow(pow(r,1.5)+1.55*age,.666667);
 return rot(dir,yaw-4.9*log(origin/r))*origin;
}
vec4 gas(float r,vec3 pos,float L,float phase){
 float edge=smoothstep(1.65,3.45,r)*mix(.13,1.,smoothstep(2.35,3.58,r))*(1.-smoothstep(8.,16.,r));

 vec2 parcel=flow(normalize(pos.xz),r,phase);
 vec2 p=normalize(parcel);
 float warp=fb(parcel*1.65);
 float a=log(length(parcel))+.086*(warp-.5);
 vec2 q=vec2(a*71.,0.)+p*6.;
 float streams=fb(q)+.45*fb(q*3.1)+.22*fb(q*8.);
 float density=matter*exp((streams-.835)*2.25+(warp-.5)*3.65);
 float g=sqrt(max(.001,1.-1.5/r+.41012*pow(r,-1.5)))/max(.34,1.+(.29-L*doppler)*.7071*pow(r,-1.5));
 float heat=temperature*pow(3.2/r,.78)*pow(g,.63)*pow(density,.17);
 vec3 tint=mix(vec3(1.,.084,.014),vec3(1.,.36,.09),smoothstep(.22,.82,heat));
 tint=mix(tint,vec3(1.,.88,.66),smoothstep(.78,1.52,heat));
 tint=mix(tint,vec3(.39,.73,1.),smoothstep(.94,1.47,heat));
 float flux=2.11*pow(3.25/r,2.85)*density*pow(g,2.24);
 return vec4(tint*flux*edge,edge*.94);
}

uniform int tier;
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
// The filaments and their extinction share a comoving material coordinate.
// Two timed parcels prevent unbounded shear in the thin inner spiral arms.
vec3 fog(vec3 p,float ds,float L,inout float tr){
 float r=length(p.xz),h=p.y/(.059*r+.062);
 if(abs(h)>4.4||r<1.38||r>17.)return vec3(0.);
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
 float waving=sin(4.*shear-.82*time)+.45*sin(9.*shear+1.6*time);
 h-=.17*waving;
 for(int k=0;k<2;k++){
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
 float hot=exp(5.4*(f-.5)+1.85*(ribbon-.33)-.60*h*h);
 float edge=smoothstep(1.48,3.8,r)*(1.-smoothstep(10.,17.,r));
 float g=1./max(.58,1.-doppler*.707*L*pow(max(3.,r),-1.5));
 float path=matter*hot*edge*min(ds,2.4);
 float soot=smoothstep(.43,.75,smoke+.27*(layer-.5))*smoothstep(4.4,8.,r);
 float tau=path*(.056+.32*soot)+min(ds,2.)*.14*soot*exp(-.30*h*h)*edge;
 float prev=tr;tr*=exp(-min(7.,tau));
 vec3 tint=mix(vec3(1.,.092,.018),vec3(1.,.56,.23),smoothstep(.19,.83,f+.19*(g-1.)));
 tint=mix(tint,vec3(.57,.81,1.),smoothstep(1.18,1.84,g+.32*(ribbon-.25)));
 float pulse=pow(max(0.,cos(shear*3.-time*1.95)),24.);
 float flare=pulse*pow(max(0.,sin(.87*time+2.*r)),8.);
 float radiance=pow(3.55/max(3.,r),2.65)*g*(.312+flare*1.28+.17*wake);
 float absorb=tau<.001?1.:(1.-exp(-tau))/tau;
 vec3 result=tint*path*radiance*absorb*(1.-.68*soot);
 // Intermittent loops of plasma arch over the co-rotating disc.
 float arc=sin(2.*shear-.54*time);
 float height=1.98*arc+.54*sin(6.*shear+time*.28)+.46*(f-.5);
 float strand=exp(-abs(h-height)*5.7)*pow(max(0.,sin(3.*shear-.51*time)),6.);
 result+=fieldStrength*edge*strand*vec3(1.,.34,.067)*min(ds,.7)*(.32+.68*ribbon)*(.15+.45*pow(sin(.34*time+r*.39)*.5+.5,3.));
  // Volumetric shafts and arcing, intermittent plasma prominences.
 float cycle=time*.54+1.4;
 float event=pow(max(0.,cos(cycle)),8.);
 float az=atan(p.z,p.x)+yaw-.34*time;
 float footprint=exp(-6.*abs(r-4.9-.76*sin(az*3.+time)));
 float loop=abs(h)-(.6+3.45*event)*cos(az*3.);
 float burst=event*footprint*exp(-2.8*abs(loop))*smoothstep(.15,.87,cos(az*3.));
 result+=erupt*burst*vec3(3.9,1.48,.57)*min(ds,1.2)*(.6+2.*ribbon);
 float shafts=pow(max(0.,cos(az*13.+.53*h+2.*smoke)),9.);
 result+=rays*edge*shafts*vec3(.99,.52,.24)*exp(-.51*abs(h)-.26*r)*min(ds,1.5)*(.13+.71*event)*(.39+ribbon);
 result*=mix(vec3(1.16,.65,.36),vec3(.62,1.02,1.8),smoothstep(.45,1.55,temperature)) * vec3(1.12,1.19,.93);

 return prev*result*(1.-immersion*.33);
}

// Backward Kerr null geodesic in Mino time, Rs=1. Use a unit direction
// with frame dragging factored out to avoid the polar-coordinate singularity.
uniform float spin;
float radial(float u,float A,float B,float C){return u*(A+u*(1.5*B-2.*C*u));}
vec3 traverse(vec3 col,vec3 ray,vec3 from){
 // Resolve the wakes nearest to the moving camera with constant-distance samples.
 if(immersion<.002)return col;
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
 return mix(col,lit+trans*col,immersion*.77);
}

void main(){
 vec2 screen=rot((st-.5)*res/min(res.y,res.x*1.12)-vec2(pan,lift),-bank);
 vec2 v=screen/max(length(screen),.000001);
 float flatB=max(.001,length(screen)*12.8/zoom);
 float b=flatB*inversesqrt(1.+flatB*flatB*invDistance*invDistance*(1.-invDistance)),c=cos(tilt),s=sin(tilt);
 vec3 from=vec3(0.,s,c),side=vec3(v.x,v.y*c,-v.y*s);
 float L=b*v.x*c,Q=b*b-L*L-spin*spin*s*s;
 float A=spin*spin-Q-L*L,B=Q+(L-spin)*(L-spin),C=spin*spin*Q;
 float w=max(1.3,sqrt(max(.0,-A)));
 float da=tier==0?.163:(tier==1?.104:.067);
 float stepM=da/w,k=2.*(1.-cos(da))/(w*w),init=sin(da)/w;
 vec3 n=from,prevN=from*cos(da)-b*side*init;
 float u=invDistance;
 float radialSpeed=sqrt(max(.0,1.+u*u*(A+u*(B-C*u))));
 float prevU=u+.5*k*radial(u,A,B,C)-init*radialSpeed,twist=0.,tr=1.,steps=0.;
 vec3 col=vec3(0.);bool escaped=false;int hits=0;
 for(int i=0;i<224;i++){
  float nextU=2.*u-prevU+k*radial(u,A,B,C);
  vec3 nextN=2.*n-prevN+k*((A-2.*spin*spin*n.y*n.y)*n+vec3(0.,spin*spin*n.y,0.));
  float mid=.5*(u+nextU);
  float drag=stepM*spin*mid*(1.-spin*L*mid)/max(.06,1.-mid+spin*spin*mid*mid);
  if(mid>.056&&mid<.72&&mode!=1){
   float ds=stepM/(mid*mid);
   int sub=1;
   if(immersion>.0&&mid<.33){
    sub=tier==0?2:(tier==1?4:6);
   }
   for(int part=0;part<10;part++){
    if(part>=sub)break;
    float phase=mix(.5,(float(part)+.5)/float(sub),smoothstep(.0,.26,immersion)*(1.-smoothstep(.275,.33,mid)));
    float uu=max(.03,mix(u,nextU,phase));
    vec3 p=normalize(mix(n,nextN,phase))/uu;
    p.xz=rot(p.xz,-twist-phase*drag);
    col+=fog(p,stepM/(uu*uu*float(sub)),L,tr);
   }
  }
  if(n.y*nextN.y<0.){
   float t=n.y/(n.y-nextN.y);
   float r=1./max(.001,mix(u,nextU,t));
   if(r>1.49&&r<16.){
    vec3 pos=normalize(mix(n,nextN,t));pos.xz=rot(pos.xz,-twist-t*drag);
    float age=mod(time,8.);
    vec4 light=mix(gas(r,pos,L,age),gas(r,pos,L,age+8.),.5+.5*cos(age*.39269908));
    float thin=1.-immersion;col+=light.rgb*tr*thin;tr*=1.-light.a*thin;hits++;
   }
  }
  steps+=1.;
  if(nextU<0.){n=normalize(mix(n,nextN,u/(u-nextU)));escaped=true;break;}
  if(nextU>1.189||tr<.008)break;
  prevN=n;n=nextN;prevU=u;u=nextU;twist+=drag;
 }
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
 col+=vec3(1.,.57,.27)*ring*(.28+.85*tr)*mix(1.,tr,immersion);
 if(jets>0.&&c>.08){
  vec2 p=screen*12.8/zoom;
  float h=abs(p.y)/c;
  float width=.095+.046*h;
  float jet=exp(-pow(abs(p.x-.11*sin(h*2.6-time*2.))/width,2.))*smoothstep(2.4,4.,h)*exp(-h*.076);
  col+=jets*fieldStrength*(.82+.18*sin(time*2.7))*vec3(.32,.54,1.)*jet*(.25+fb(vec2(p.x*7.,h*1.7-time*4.)))*smoothstep(.13,.41,c)*smoothstep(2.4,3.7,b);
 }
 if(mode==0)col=traverse(col,normalize(-from+side*(flatB*invDistance)),from);
 if(mode==3)col=escaped?d*.45+.45:vec3(0.);
 if(mode==4)col=vec3(steps/165.,float(hits)*.32,escaped?.4:0.);
 gl_FragColor=vec4(clamp(col,0.,26.),1.);
}
