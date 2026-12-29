// Ray intersections in the same world coordinates as the terrain and debris.
// The depth buffer allows foreground meshes to pass behind a planet or its rings.
varying vec2 st;
uniform mat3 orientation;
uniform vec3 eye;
uniform vec2 lens,res;
uniform vec4 bodies[15];
uniform vec3 lights[15],planes[15];
uniform sampler2D sky,noise;
uniform highp sampler3D turbulence;
uniform float seconds;
uniform int tier;
const float PI=3.14159265;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
float fb(vec3 p){
 float g=0.,w=.52;
 for(int j=0;j<5;j++){g+=w*n(p);p=p.yzx*2.08+13.71;w*=.49;}
 return g;
}
// The same noise for a pixel w wide: octaves finer than that fade into their mean.
float fbFine(vec3 p,float w){
 float g=0.,a=.52;
 for(int j=0;j<5;j++){g+=a*mix(n(p),.5,smoothstep(.4,1.2,w));p=p.yzx*2.08+13.71;w*=2.08;a*=.49;}
 return g;
}
vec2 hit(vec3 o,vec3 d,float r){
 float b=dot(-o,d);
 vec3 h=o+d*b;
 float k=r*r-dot(h,h);
 if(k<0.)return vec2(1e6,-1.);
 return b+vec2(-1.,1.)*sqrt(k);
}
vec3 skyColor(vec3 d){
 vec2 uv=vec2(atan(d.z,d.x)*.15915494,asin(clamp(d.y,-1.,1.))*.31830989)+.5;
 vec3 stars=textureLod(sky,uv,clamp(log2(950./res.y),0.,2.)).rgb;
 vec3 q=d*4.8;
 float gas=fb(q),band=exp(-abs(d.y+.32*d.x+.22*d.z+.26*(gas-.5))*6.);
 float veil=fb(q*5.+gas*4.);
 vec3 dust=mix(vec3(.028,.082,.17),vec3(.36,.125,.061),smoothstep(.3,.72,gas));
 return vec3(.0008,.001,.003)+dust*band*(.09+1.2*pow(veil,3.))+stars*(.38+1.4*band);
}
vec3 air(int id){
 if(id==7||id==9)return vec3(1.,.31,.064);
 if(id==12)return vec3(.025,.68,.59);
 if(id==11||id==5)return vec3(.078,.58,1.);
 if(id==13||id==10)return vec3(.02,.024,.038);
 return vec3(.12,.43,1.);
}
vec3 sunLight(vec3 d,vec3 v,float size,vec3 tint){
 float l=length(v);
 float r=length(d-v/l)*l/size;
 float disc=1.-smoothstep(.94,1.04,r);
 float atten=min(1.,sq(405./l))*smoothstep(.0,.48,dot(d,v/l));
 return tint*atten*(disc*3.8+.54*exp(-abs(r-1.)*.75)+.22*exp(-r*.39)+.13*exp(-r*.14));
}
//LIGHT
vec3 ocean(int id,vec3 p,vec3 N,vec3 d,vec3 L,float dist){
 vec3 q=p-bodies[id].xyz;
 vec2 slope=vec2(0.),axis=vec2(.32,.95);
 // Waves are drawn out in depth, so the grazing view decides what a pixel can still show.
 float k=1.45,a=.087,crest=0.,foot=dist/(res.y*max(.10,dot(-d,N)));
 for(int j=0;j<9;j++){
  float omega=round(sqrt(9.81*k)*LAP/(2.*PI))*2.*PI/LAP;
  float f=k*dot(q.xz,axis)-omega*seconds;
  float weight=a*(1.-smoothstep(.33,3.,k*foot));
  slope+=weight*axis*cos(f+.42*sin(f));
  crest+=weight*sin(f);
  axis=rot(2.4)*axis;k*=1.83;a*=.78;
 }
 // Ripples between the waves come from a displacement map drifting over the water.
 vec2 a1=rot(.7)*q.xz,a2=rot(2.2)*q.xz;
 vec2 ripple=relief(6.,a1/11.+vec2(.16,.28)*sin(2.*PI*seconds/LAP),foot/11.).yz*rot(.7)+relief(1.,a2/6.3-vec2(.24,.12)*cos(2.*PI*seconds/LAP),foot/6.3).yz*rot(2.2);
 slope+=.0045*ripple;
 vec3 M=normalize(N+vec3(slope.x,0.,slope.y));
 vec3 r=reflect(d,M);
 float F=.022+.978*pow(1.-sat(dot(-d,M)),5.);
 float spec=.32*lit(M,-d,L,vec3(0.),sqrt(.085+.10*smoothstep(.2,4.,foot)),.022).r;
 float glow=pow(sat(dot(r,L)),13.);
 float foam=smoothstep(.115,.23,crest)*smoothstep(.37,.75,fb(q*6.));
 vec3 color=id==7?vec3(.083,.032,.006):vec3(.002,.029,.056);
 color+=F*(air(id)*.22+vec3(1.,.49,.18)*glow);
 color+=vec3(1.,.68,.37)*(min(5.,3.1*spec)+.25*glow)+vec3(.54,.77,.89)*foam;
 if(id==12)color+=vec3(.005,1.05,.71)*smoothstep(.47,.72,fb(q*.53+vec3(sin(2.*PI*seconds/LAP),0.,cos(2.*PI*seconds/LAP))*5.)+crest)*(.19+2.2*foam);
 return color;
}
vec3 surface(int id,vec3 p,vec3 d,float t){
 vec3 c=bodies[id].xyz,N=normalize(p-c),L=normalize(lights[id]-p);
 float mu=sat(dot(-d,N)),day=dot(N,L);
 float facing=smoothstep(-.18,.54,day);
 vec3 q=N*8.;
 q.xz=rot(2.*PI*seconds/LAP)*q.xz;
 float px=1.4*t/(res.y*bodies[id].w*max(.15,mu))*8.;
 float g=fbFine(q,px),f=fbFine(q*5.+g*2.3,px*5.);
 vec3 color=vec3(.092,.074,.066)*(.48+f);
 float solid=1.;
 if(id==3||id==7||id==12)color=ocean(id,p,N,d,L,t);
 if(id==1){
  float broad=fbFine(q*.33+3.7,px*.33);
  float land=smoothstep(.47,.53,broad+.16*(g-.5)+.07*(f-.5));
  color=mix(vec3(.006,.047,.12),vec3(.09,.17,.12),land);
  float veil=fbFine(q*vec3(.9,1.9,.9)+broad*3.+1.6*g+.5*sin(2.*PI*seconds/LAP),px*1.9)+.30*(f-.5);
  float cloudy=smoothstep(.47,.74,veil);solid=land*(1.-cloudy);
  color=mix(color,vec3(.79,.84,.9)*(.44+.6*f),cloudy);
  color+=vec3(1.,.5,.1)*pow(n(q*73.),13.)*land*(1.-facing)*2.;
 }
 if(id==5||id==2||id==11){
  vec3 axis=planes[id];
  float lat=dot(N,axis);
  vec3 flow=q;
  if(id==11){
   vec2 v=N.xz;
   v=rot(5.2*exp(-length(v)*8.)+18.*PI*seconds/LAP)*v;
   flow=vec3(v*47.,length(v)*185.);
  }else flow=vec3(q.x*.64,lat*48.,q.z*.64);
  float fine=px*(id==11?20.:6.);
  float w=fbFine(flow+.85*fbFine(flow*.36,fine*.36),fine);
  float bands=fbFine(flow*2.7+3.1*w,fine*2.7);
  color=mix(vec3(.008,.045,.13),id==2?vec3(.98,.58,.29):vec3(.23,.76,.94),smoothstep(.13,.93,w*.78+.32*bands));
  if(id==11){
   float cyclone=length(N.xz)+.021*(bands-.5);
   float wall=exp(-sq((cyclone-.085)*33.));
   float convection=fbFine(flow*2.15+bands*1.7,fine*2.15);
   color=mix(vec3(.002,.015,.057),vec3(.21,.56,.98),smoothstep(.3,.78,.62*w+.38*convection));
   color*=.045+smoothstep(.039,.091,cyclone);
   color+=vec3(.32,.68,.94)*wall*pow(convection,2.)*1.9;
  }
  if(id!=11){
   float plane=dot(c-p,axis)/dot(L,axis);
   float range=length(p+L*plane-c)/bodies[id].w;
   if(plane>0.&&range>1.19&&range<2.1)color*=.32+.25*sin(131.*range);
  }
 }
 if(id==6){
  float b=fbFine(q*2.+2.*sin(2.*PI*seconds/LAP),px*2.);
  float relief=fbFine(q*12.+b*4.,px*12.);
  color=mix(vec3(.106,.175,.32),vec3(1.,.84,.67),smoothstep(.22,.74,b+relief*.28));
 }
 if(id==4||id==8)color=mix(vec3(.035,.19,.29),vec3(.91,.97,.99),f);
 if(id==9)color=mix(vec3(.28,.044,.014),vec3(.92,.44,.17),g);
 vec3 molten=vec3(0.);
 if(id==13)return color*.015;
 // Relief from the displacement maps, lit at a low angle near the terminator.
 float pixel=1.4*t/(res.y*bodies[id].w*max(.15,mu)),turn=2.*PI*seconds/LAP;
 vec3 u=N,sunny=L;u.xz=rot(turn)*u.xz;sunny.xz=rot(turn)*sunny.xz;
 if(id==5||id==2){
  vec3 A=planes[id],B=normalize(cross(A,vec3(0.,0.,1.))),C=cross(B,A);
  vec3 a=vec3(dot(N,B),dot(N,A),dot(N,C)),b=vec3(dot(L,B),dot(L,A),dot(L,C));
  a.xz=rot(turn)*a.xz;b.xz=rot(turn)*b.xz;
  color*=mix(1.,raised(a,belts(a,g,pixel).yzw,b,.030),.8);
 }else if(id==11)color*=1.;
 else if(id!=3&&id!=7&&id!=12){
  float layer=id==10?2.:id==9?1.:id==6?6.:id==1?3.:0.,tile=id==6?.16:id==9?.34:id==10?.62:.42;
  vec4 h=wrapped(layer,u,tile,pixel),fine=wrapped(id==10?4.:layer,u+.37,tile*.23,pixel);
  float depth=id==10?.055:id==6?.0016:id==1?.006:.022;
  color*=mix(1.,raised(u,h.yzw+.23*fine.yzw,sunny,depth)*mix(1.,.55+.75*fine.x,id==10?.8:.35),solid);
  if(id==10){
   // Molten rock shows only where the crust has torn open.
   vec4 crust=wrapped(7.,u+.11,.55,pixel);
   float torn=smoothstep(.42,.70,g+.25*(f-.5)),seam=1.-smoothstep(.02,.34,crust.x);
   molten=torn*(vec3(2.6,.40,.035)*seam*seam+vec3(.30,.030,.002)*smoothstep(.9,.2,crust.x));
  }
 }
 float illumination=.11+1.27*max(day,0.)+.36*facing;
 if(id==7||id==3||id==12)illumination=.76+.24*facing;
 vec3 rim=air(id)*pow(1.-mu,3.3)*(.09+.65*facing);
 return color*illumination+rim+molten;
}
// Integrate extinction and sunward optical depth in a finite spherical cloud layer.
vec3 cloudBank(vec3 o,vec3 d,float depth,vec3 background){
 float radius=bodies[6].w;
 vec2 span=hit(o,d,radius+4.4);
 float nearT=max(0.,span.x),farT=min(span.y,depth);
 if(farT<=nearT)return background;
 vec3 L=normalize(lights[6]-eye);
 vec3 drift=vec3(sin(2.*PI*seconds/LAP),0.,cos(2.*PI*seconds/LAP))*15.;
 float trans=1.;
 vec3 lit=vec3(0.);
 int steps=tier==0?11:tier==1?20:30;
 float ds=(farT-nearT)/float(steps);
 float forward=pow(max(0.,dot(d,L)),12.);
 for(int i=0;i<30;i++){
  if(i>=steps||trans<.012)break;
  vec3 p=o+(nearT+(float(i)+.5)*ds)*d;
  float h=(length(p)-radius)/4.4;
  vec3 v=(p+drift)*.43;
  float detail=1.-smoothstep(70.,390.,length(o)-radius);
  float g=mix(.35+.37*n(v*.11),fb(v),detail)+.23*n(v*.23);
  float thick=smoothstep(.32,.68,g-.48*h*h);
  float density=1.-exp(-thick*ds*.82);
  float sunDepth=0.;
  for(int j=1;j<=3;j++){
   float offset=float(j)*.83;
   float a=(length(p+L*offset)-radius)/4.4;
   sunDepth+=smoothstep(.29,.71,.65*mix(n(v*.13),n(v+L*offset*.43),detail)+.34*n(v*.23)+.12-.43*a*a);
  }
  vec3 light=vec3(.045,.085,.19)*(.65+.9*h)+vec3(1.,.69,.39)*exp(-sunDepth*1.6)*(.62+1.6*forward);
  lit+=light*trans*density;trans*=1.-density;
 }
 return lit+background*trans;
}
vec3 nursery(vec3 o,vec3 d,float depth,vec3 col){
 vec2 span=hit(o,d,214.);
 float a=max(0.,span.x),b=min(depth,span.y);
 if(b<=a)return col;
 float transmission=1.;vec3 total=vec3(0.);
 int count=tier==0?13:27;
 float stepSize=(b-a)/float(count);
 for(int j=0;j<27;j++){
  if(j==count)break;
  vec3 q=(o+d*(a+(float(j)+.5)*stepSize))/214.;
  float shell=1.-smoothstep(.45,1.,length(q));
  float gas=fb(q*8.+fb(q*3.)*3.8);
  float density=smoothstep(.43,.77,gas)*shell;
  float extinction=1.-exp(-density*stepSize*.036);
  vec3 tint=mix(vec3(.022,.24,.63),vec3(.87,.098,.023),smoothstep(.24,.74,n(q*3.+7.)));
  total+=transmission*extinction*tint*(.057+1.9*pow(gas,4.));
  transmission*=1.-extinction;
 }
 return col*transmission+total;
}
uniform bool silverEnabled;
//SILVER
void main(){
 vec3 ray=normalize(vec3((st-.5)*lens,-1.));
 vec3 d=orientation*ray;
 float closest=6000.;int id=-1;
 vec3 haze=vec3(0.);
 for(int i=1;i<15;i++){
  if(i==14||bodies[i].w==0.)continue;
  vec3 o=eye-bodies[i].xyz;
  float r=bodies[i].w;
  vec2 span=hit(o,d,r);
  if(span.x>0.&&span.x<closest){id=i;closest=span.x;}
 }
 vec3 col=id<0?skyColor(d):surface(id,eye+d*closest,d,closest);
 for(int i=0;i<15;i++){
  if(i!=14&&bodies[i].w==0.)continue;
  vec3 v=lights[i]-eye;
  if(i!=0&&i!=13&&i!=10&&i!=14&&dot(d,v)>0.&&length(v)<closest){
   col+=sunLight(d,v,i==3?16.:7.,i==6?vec3(.69,.85,1.):vec3(1.,.61,.29));
   if(i==9)col+=sunLight(d,v+vec3(41.,22.,17.),5.,vec3(.44,.77,1.));
  }
  if(i==0||i==14||i==id)continue;
  vec3 o=eye-bodies[i].xyz;
  float r=bodies[i].w,u=-dot(d,o);
  if(u>0.&&u<closest){
   vec3 h=o+d*u;
   float gap=max(0.,length(h)-r);
   float sunlight=sat(dot(normalize(h),normalize(lights[i]-bodies[i].xyz))*.7+.46);
   float path=smoothstep(0.,min(45.,.33*r),u)*smoothstep(0.,6.,closest-u);

   float scatter=exp(-gap*.74)+.17*exp(-gap*.13);
   haze+=air(i)*(.13+.85*sunlight)*path*scatter;
  }
 }
 col+=haze;
 // The annuli are intersected in their own inclined planes.
 for(int i=2;i<=7;i++){
  if(i!=2&&i!=5&&i!=7||bodies[i].w==0.)continue;
  vec3 c=bodies[i].xyz,N=planes[i];
  float t=dot(c-eye,N)/dot(d,N);
  if(t>0.&&t<closest){
   vec3 q=eye+t*d-c;float r=length(q)/bodies[i].w;
   if(r>1.18&&r<2.15){
    float width=clamp(t/res.y,.01,1.);
    float grains=mix(n(q*.61),.5,smoothstep(.35,1.3,t/res.y));
    float bands=.47+.23*sin(110.*r)*(1.-width)+.19*sin(61.*r)+.11*sin(402.*r)*(1.-width);
    float gap=smoothstep(.012,.029,abs(r-1.63))*smoothstep(1.18,1.23,r)*(1.-smoothstep(2.02,2.15,r));
    vec3 L=normalize(lights[i]-c-q);
    float shadow=hit(q,L,bodies[i].w).x<1e5?.12:1.;
    vec3 tint=i==5?vec3(.51,.69,.83):vec3(.95,.65,.36);
    float opacity=sat((.14+bands)*gap);
    col=mix(col,tint*(.23+grains)*shadow,opacity);
    if(opacity>.56)closest=t;
   }
  }
 }
 // The local direction to the singularity is derived from the moving observer.
 vec3 v=bodies[0].xyz-eye;float b=dot(v,d);
 if(b>0.&&b<closest){
  if(silverEnabled){
  float impact=length(cross(v,d))/29.;
  if(impact<7.)col=silverHole(d,v,col);
  if(impact<.965)closest=b;
  }else{
  vec3 axis=normalize(v),right=normalize(cross(axis,vec3(0.,1.,0.))),up=cross(right,axis);
  vec2 q=rot(.23)*vec2(dot(d,right),dot(d,up))*length(v)/29.;
  float r=length(q),aa=max(.003,length(v)/res.y/29.);
  vec2 warped=q*(1.-1.16/max(.015,r*r));
  float disk=length(warped*vec2(.34,3.5));
  float gas=fb(vec3(warped*6.+3.*sin(2.*PI*seconds/90.),6.*cos(2.*PI*seconds/90.)));
  float arc=exp(-abs(disk-.79)*3.)*(.25+gas*gas*2.8);
  vec3 fire=mix(vec3(1.,.29,.047),vec3(1.,.88,.68),gas*gas);
  col=(col+fire*(arc*1.65+2.*exp(-abs(r-1.)*33.)+.1*exp(-abs(r-1.1)*2.)))*smoothstep(.898-aa,.91+aa,r);
  if(r<.91)closest=b;
  }
 }
 if(bodies[6].w>0.)col=cloudBank(eye-bodies[6].xyz,d,closest,col);
 col=nursery(eye-bodies[14].xyz,d,closest,col);
 float viewZ=max(.48,-ray.z*closest);
 gl_FragDepth=6400./(6400.-.48)*(1.-.48/viewZ);
 gl_FragColor=vec4(col,1.);
}
