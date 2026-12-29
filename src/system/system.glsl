// The solar system of the main menu: sun, planets, dust disc and Milky Way in one pass.
// Rocks are meshes and share the depth written here.
varying vec2 st;
uniform mat3 sysView;
uniform vec3 sysEye;
uniform vec2 sysLens,res;
uniform vec4 sysBodies[8];
uniform float sysTime,sysClear,sysBand;
uniform sampler2D noise;
uniform highp sampler3D turbulence;
uniform int tier;
const float PI=3.14159265,SUN=8.,PLANE=-.6,NEAR=.2,FAR=900.,SPREAD=.2875;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
// Octaves finer than a pixel w wide fade into their mean.
float fb(vec3 p,float w){
 float g=0.,a=.52;
 for(int j=0;j<6;j++){
  if(w>1.2)return g+a*.98*.5;
  g+=a*mix(n(p),.5,smoothstep(.4,1.2,w));p=p.yzx*2.08+13.71;w*=2.08;a*=.5;
 }
 return g;
}
vec4 dice(ivec2 c){
 return vec4(texelFetch(noise,c&511,0).r,texelFetch(noise,(c+ivec2(71,193))&511,0).r,texelFetch(noise,(c.yx+ivec2(311,37))&511,0).r,texelFetch(noise,(c.yx+ivec2(17,401))&511,0).r);
}
//LIGHT
// One star per cell at most. Points stay round and sharp at any focal length.
vec3 starfield(vec2 q,float cells,float chance,float bright,float pixel){
 vec2 g=q*cells,c=floor(g);vec4 h=dice(ivec2(c)+int(cells)*7);
 if(h.x>chance)return vec3(0.);
 vec2 at=c+.2+.6*h.yz;
 float power=pow(h.w,7.),size=max(.75,.55+1.5*power)*pixel*cells,d=length(g-at)/size;
 vec3 tint=mix(vec3(1.,.72,.48),vec3(.62,.78,1.),fract(h.y*7.3+h.z*3.1));
 return tint*bright*(.16+4.*power)*(exp(-1.6*d*d)+.035*power*exp(-.55*d));
}
// Direction in half widths of the resting picture, measured from its middle.
vec2 chart(vec3 d){
 const vec3 F=vec3(0.,-.3051,-.9523),Y=vec3(0.,.9523,-.3051);
 return vec2(atan(d.x,dot(d,F)),asin(clamp(dot(d,Y),-1.,1.)))/SPREAD;
}
vec3 heavens(vec3 d){
 vec2 q=chart(d);float pixel=sysLens.x/(res.x*SPREAD);
 const vec2 along=vec2(.915,-.403),across=vec2(.403,.915);
 vec2 m=q-vec2(0.,sysBand);float u=dot(m,along),v=dot(m,across);
 float bend=n(vec3(u*2.3,4.,9.))-.5;v+=.13*bend;
 float broad=fb(vec3(q*4.6,2.),pixel*4.6),fine=fb(vec3(q*13.+broad*3.,7.),pixel*13.);
 float wide=.215+.07*n(vec3(u*3.1,1.,2.));
 float band=exp(-sq(v/wide)),core=exp(-sq(v/(.50*wide)));
 // Dust lanes run along the band and split it.
 float lane=fb(vec3(u*5.5+fine*1.5,v*15.+broad*3.,11.),pixel*15.);
 float dark=smoothstep(.47,.66,lane)*exp(-sq((v-.02)/(.62*wide)));
 float cloud=smoothstep(.28,.78,.55*broad+.55*fine);
 vec3 warm=mix(vec3(.36,.13,.045),vec3(.74,.40,.20),cloud),cool=mix(vec3(.050,.060,.19),vec3(.22,.27,.66),cloud);
 vec3 gas=mix(warm,cool,smoothstep(.34,.66,n(vec3(q*2.7+3.,5.))+.35*smoothstep(.1,1.1,u)));
 vec3 c=vec3(.0011,.0016,.0040)+vec3(.004,.006,.013)*broad;
 c+=gas*(.022*band+.40*core*cloud*cloud*cloud)*(1.-.92*dark);
 // Knots of young stars, pink and gold.
 float knot=pow(sat(n(vec3(u*9.,v*9.,21.))*1.25-.18),6.)*core;
 c+=mix(vec3(1.,.40,.17),vec3(.82,.36,.72),smoothstep(-.1,.7,u))*knot*(.4+1.6*fine)*(1.-.7*dark)*.85;
 // A second, distant cloud low on the right.
 vec2 e=rot(.62)*(q-vec2(.80,-.10-1.22*sysBand))*vec2(3.2,9.);
 c+=mix(vec3(.30,.17,.24),vec3(.17,.20,.42),broad)*exp(-dot(e,e))*cloud*.42;
 float crowd=band*(1.-.8*dark);
 c+=starfield(q,30.,.16,.42,pixel)+starfield(q+3.7,90.,.07+.10*band,.13,pixel);
 c+=starfield(q*rot(.7)+1.3,210.,.06+.55*crowd,.045+.075*crowd,pixel);
 if(tier>0)c+=starfield(q*rot(1.9)+5.1,420.,.70*crowd,.065*crowd,pixel);
 return c;
}
vec2 meet(vec3 o,vec3 d,float r){
 float b=dot(-o,d);vec3 h=o+d*b;float k=r*r-dot(h,h);
 return k<0.?vec2(1e6,-1.):b+vec2(-1.,1.)*sqrt(k);
}
// Seething surface: bright grains between darker, glowing filaments.
vec3 photosphere(vec3 N,float mu,float pixel){
 vec3 q=N;q.xz=rot(.006*sysTime)*q.xz;
 float slow=fb(q*5.+vec3(0.,.025*sysTime,0.),pixel*5.);
 vec3 w=q*15.+3.6*vec3(slow,n(q*7.+17.),n(q*7.+41.));
 float cells=fb(w+vec3(.05*sysTime),pixel*18.),fold=1.-abs(2.*n(w*.62+vec3(0.,-.03*sysTime,3.))-1.);
 float heat=sat(.62*cells+.50*fold*fold+.38*slow-.36);
 vec3 c=mix(vec3(.50,.050,.003),vec3(1.75,.42,.040),smoothstep(.12,.50,heat));
 c=mix(c,vec3(4.0,1.75,.34),smoothstep(.46,.86,heat));
 float spot=smoothstep(.69,.77,n(q*3.4+8.));
 c*=1.-.62*spot;
 return c*(.62+.40*mu)+vec3(2.6,.80,.12)*pow(1.-mu,2.6);
}
// Flames at the edge of the sun and the glow around it.
vec3 corona(vec3 o,vec3 d){
 // Looking away from the sun, the closest point of the ray is the eye itself.
 float ahead=dot(-o,d),b=max(0.,ahead);
 vec3 h=o+d*b;float gap=max(0.,length(h)-SUN);
 vec3 u=h/max(.001,length(h));
 float lick=n(u*13.+vec3(0.,0.,.05*sysTime))*.6+n(u*31.+vec3(.12*sysTime,0.,0.))*.4;
 float stream=n(u*6.+4.)*.7+n(u*19.)*.3;
 vec3 c=vec3(3.0,1.15,.24)*exp(-gap*(7.5-7.*lick))*(.35+lick);
 c+=vec3(1.,.42,.10)*(.95*exp(-gap*.62)*(.35+1.1*stream)+.20*exp(-gap*.17)*(.7+.6*stream));
 c+=vec3(1.,.46,.17)*.050*exp(-gap*.052);
 // Loops of plasma standing on the edge.
 vec3 X=normalize(cross(vec3(0.,1.,0.),-normalize(o))),Y=cross(-normalize(o),X);
 vec2 p=vec2(dot(h,-X),dot(h,Y));
 for(int i=0;i<4;i++){
  float k=float(i),a=vec4(.62,1.32,-.44,2.25)[i],r=vec4(.72,1.05,.52,.85)[i]*(1.+.06*sin(.09*sysTime+k*2.));
  vec2 s=(p-vec2(cos(a),sin(a))*(SUN-.10))*rot(a);
  float ring=length(s*vec2(.82,1.25))-r,frayed=n(vec3(s*3.2,k*9.+.04*sysTime));
  c+=vec3(3.2,1.05,.20)*exp(-abs(ring+.16*(frayed-.5))*(15.-7.*frayed))*(.12+frayed)*smoothstep(-.1,.25,s.x)*.8*smoothstep(3.6,2.,gap);
 }
 return c;
}
// How much sunlight the planets let through to a point of the disc.
float shade(vec3 p){
 float light=1.;
 for(int i=0;i<8;i++){
  vec3 c=sysBodies[i].xyz;float r=sysBodies[i].w,l=length(c);vec3 a=c/l;
  float beyond=dot(p,a)-l;
  if(beyond<-r)continue;
  float off=length((p-a*dot(p,a)).xz);
  float soft=.12+.10*beyond/r*.5;
  light*=1.-.86*(1.-smoothstep(r*(1.-soft),r*(1.05+soft),off))*exp(-max(0.,beyond)/(7.*r))*smoothstep(-r,r*.2,beyond);
 }
 return light;
}
// Dust circling the sun, drawn out into fine streaks. Alpha holds what it covers.
vec4 dust(vec3 p,float t,float slant){
 float r=length(p.xz);
 if(r<SUN*.9||r>98.)return vec4(0.);
 float a=atan(p.z,p.x)-.0022*sysTime;vec2 e=vec2(cos(a),sin(a));
 float w=t*sysLens.y/res.y/max(.05,slant);
 float warp=n(vec3(e*3.5,r*.16)),x=r+2.6*(warp-.5);
 float s1=n(vec3(e*5.,x*1.1)),s2=mix(n(vec3(e*9.+3.,x*4.3)),.5,smoothstep(.10,.32,w));
 float s3=mix(n(vec3(e*13.+7.,x*13.)),.5,smoothstep(.03,.11,w)),s4=mix(n(vec3(e*17.+1.,x*39.)),.5,smoothstep(.01,.036,w));
 float streak=.30*s1+.28*s2+.24*s3+.18*s4;
 float veil=smoothstep(.36,.68,streak),thread=pow(sat(1.35*(.45*s3+.35*s4+.20*s2)),5.);
 float inner=smoothstep(SUN+.2,SUN+3.2,r)*exp(-max(0.,r-SUN)/7.5);
 float middle=smoothstep(11.,20.,r)*(1.-smoothstep(38.,62.,r));
 // A far arm sweeps through the foreground, gold towards the sun and blue away from it.
 float bow=r-59.-7.*cos(a+.9)+5.*(warp-.5),arm=exp(-sq(bow/(bow>0.?9.:5.2)));
 vec3 gold=vec3(1.,.41,.095),pale=vec3(.62,.33,.17),blue=vec3(.17,.30,.66);
 float side=smoothstep(-.35,.62,e.x);
 vec3 c=gold*inner*(.10+1.25*veil*veil+3.4*thread);
 c+=mix(mix(gold,pale,smoothstep(14.,30.,r)),vec3(.24,.27,.52),smoothstep(31.,50.,r))*middle*(.004+.050*veil*veil+.42*thread);
 float grain=pow(n(vec3(p.xz*2.3,4.)),4.)+.5*pow(mix(n(vec3(p.xz*9.,8.)),.4,smoothstep(.04,.14,w)),7.);
 c+=mix(vec3(1.,.52,.22),blue,side)*arm*(.006+.075*veil*veil+.40*thread+.34*grain*veil)*mix(1.9,.75,side);
 // Orbits of the planets, a thread of light each.
 for(int i=0;i<8;i++){
  float o=length(sysBodies[i].xyz),line=max(.018,.62*w);
  c+=mix(vec3(1.,.62,.30),vec3(.66,.62,.62),smoothstep(12.,46.,o))*.13*exp(-sq((r-o)/line))*min(1.,.030/line);
 }
 // The belt is filled with finer dust than its rocks.
 float ring=exp(-sq((r-28.7)/1.35));
 c+=vec3(.95,.60,.33)*ring*(.018+.13*veil);
 float cover=.62*inner+.30*middle*veil+.34*ring+.30*arm*veil;
 float open=1.;
 for(int i=0;i<8;i++)open*=smoothstep(1.02,2.1,length(p-sysBodies[i].xyz)/sysBodies[i].w);
 float light=shade(p);
 return vec4(c*light,sat(cover))*open;
}
vec3 clouded(vec3 c,vec3 q,float w,float amount){
 float swirl=fb(q*vec3(2.6,5.2,2.6)+2.6*n(q*2.2+9.),w*5.2)+.22*(fb(q*17.,w*17.)-.5);
 return mix(c,vec3(.86,.89,.93),smoothstep(.49,.70,swirl)*amount);
}
// Surface of planet i. q is the point on the turning body, L the light in the same frame.
vec3 ground(int i,vec3 q,vec3 L,float w,out float gloss,out vec3 glow){
 gloss=0.;glow=vec3(0.);
 float broad=fb(q*2.4+float(i)*7.,w*2.4),fine=fb(q*11.+broad*2.,w*11.);
 if(i==0){
  vec4 a=wrapped(2.,q,.95,w),b=wrapped(2.,q.yzx+.4,.33,w);
  vec3 c=mix(vec3(.17,.145,.125),vec3(.56,.49,.42),sat(.55*broad+.65*fine+.15*(a.x-.4)));
  float rays=smoothstep(.72,.80,n(q*5.+2.));
  return (c+.16*rays*fine)*raised(q,a.yzw+.5*b.yzw,L,.055);
 }
 if(i==1){
  vec3 k=q;k.xz=rot(1.5*abs(q.y))*k.xz;
  float f=fb(k*vec3(1.7,6.5,1.7)+1.5*fb(k*vec3(3.,5.,3.),w*5.),w*6.5);
  return mix(vec3(.60,.33,.11),vec3(1.,.83,.53),smoothstep(.26,.70,f+.12*(fine-.5)));
 }
 if(i==2){
  float cont=fb(q*1.55+3.1,w*1.55),land=smoothstep(.485,.515,cont+.16*(fine-.5));
  float cold=smoothstep(.80,.93,abs(q.y)+.10*(fine-.5)),dry=smoothstep(.42,.60,n(q*3.1+5.)+.35*(.42-abs(abs(q.y)-.33)));
  vec3 sea=mix(vec3(.008,.040,.125),vec3(.018,.125,.235),smoothstep(.40,.49,cont));
  vec3 soil=mix(vec3(.075,.150,.045),vec3(.46,.33,.17),dry)*(.62+.8*fine);
  vec4 h=wrapped(0.,q,.62,w);
  soil*=raised(q,h.yzw,L,.018);
  vec3 c=mix(mix(sea,soil,land),vec3(.80,.85,.90),cold);
  float before=c.b;c=clouded(c,q,w,.92);
  gloss=(1.-land)*(1.-cold)*(1.-smoothstep(.02,.3,abs(c.b-before)));
  // Cities glow on the night side.
  float night=smoothstep(.10,-.16,dot(q,L));
  glow=vec3(1.,.55,.19)*night*land*(1.-cold)*mix(pow(sat(1.5*n(q*46.)-.38),4.),.012,smoothstep(.006,.03,w))*(.3+dry)*9.*(1.-smoothstep(.02,.3,abs(c.b-before)));
  return c;
 }
 if(i==3){
  float dark=smoothstep(.50,.63,fb(q*1.9+17.,w*1.9)+.14*(fine-.5));
  vec3 c=mix(vec3(.80,.36,.145),vec3(.95,.55,.29),smoothstep(.3,.7,fine));
  c=mix(c,vec3(.25,.105,.060),.82*dark);
  float canyon=1.-smoothstep(.0,.045,abs(q.y+.09+.10*(broad-.5)));
  c*=1.-.30*canyon*smoothstep(.45,.85,q.x)*fine*1.6;
  vec4 a=wrapped(3.,q,.80,w),b=wrapped(2.,q.zxy,.52,w);
  c*=raised(q,a.yzw+.55*b.yzw,L,.040);
  return mix(c,vec3(.93,.90,.87),smoothstep(.885,.915,abs(q.y)+.05*(fine-.5)));
 }
 if(i==4){
  // Belts and zones, torn into eddies where they rub against each other.
  float y=q.y,shear=sin(y*23.+.6);
  vec3 k=vec3(q.x*2.6,y*21.,q.z*2.6);
  float eddy=fb(k+2.4*vec3(n(k*.8+3.),n(k*.7+31.),n(k*.8+57.)),w*21.);
  float roll=fb(vec3(q.x*7.,y*46.,q.z*7.)+3.*eddy,w*46.);
  float yy=y+.034*(eddy-.5)+.012*(roll-.5);
  float zone=.5+.5*sin(yy*25.+1.9*sin(yy*8.3+.8));
  vec3 c=mix(vec3(.56,.30,.155),vec3(.94,.85,.71),smoothstep(.18,.78,zone+.42*(eddy-.5)));
  c=mix(c,vec3(.79,.50,.28),.60*smoothstep(.42,.75,n(vec3(1.,yy*14.,4.))));
  c*=.80+.42*roll;
  c=mix(c,vec3(.47,.40,.37),smoothstep(.72,.98,abs(y)));
  vec2 s=vec2(atan(q.z,q.x)+1.15,y+.365)/vec2(.27,.105);float d=length(s);
  if(d<2.2&&abs(s.x)<6.){
   vec2 v=rot(4.*exp(-d*1.4))*s;float coil=fb(vec3(v*3.,8.),w*20.);
   c=mix(c,mix(vec3(.93,.84,.72),vec3(.72,.24,.11),smoothstep(1.12,.72,d))*(.72+.55*coil),1.-smoothstep(1.05,1.45,d));
  }
  return c;
 }
 if(i==5){
  float eddy=fb(vec3(q.x*1.6,q.y*26.,q.z*1.6),w*26.),yy=q.y+.010*(eddy-.5);
  float zone=.5+.30*sin(yy*31.)+.20*sin(yy*67.+1.3);
  vec3 c=mix(vec3(.70,.50,.28),vec3(.98,.86,.62),sat(zone+.5*(eddy-.5)));
  return mix(c,vec3(.55,.52,.44),smoothstep(.80,1.,abs(q.y)));
 }
 if(i==6){
  float haze=fb(vec3(q.x*1.2,q.y*9.,q.z*1.2),w*9.);
  return mix(vec3(.36,.68,.76),vec3(.70,.91,.93),smoothstep(.22,.80,haze*.5+.42*(.5+.5*q.y)+.08));
 }
 float wind=fb(vec3(q.x*2.,q.y*15.,q.z*2.)+1.4*broad,w*15.);
 vec3 c=mix(vec3(.030,.095,.42),vec3(.14,.37,.90),smoothstep(.28,.70,.6*wind+.4*(.5+.5*sin(q.y*11.+3.*broad))));
 float wisps=pow(sat(1.45*fb(vec3(q.x*3.4,q.y*30.,q.z*3.4)+7.,w*30.)-.32),5.);
 c+=vec3(.62,.75,.90)*wisps*1.3;
 vec2 s=vec2(atan(q.z,q.x)+1.25,q.y+.30)/vec2(.30,.115);
 return c*(1.-.62*exp(-dot(s,s)*1.3));
}
vec3 air(int i){
 if(i==1)return vec3(.95,.66,.30);
 if(i==2)return vec3(.16,.46,1.);
 if(i==3)return vec3(.80,.40,.22);
 if(i==4||i==5)return vec3(.62,.44,.26);
 if(i==6)return vec3(.32,.74,.88);
 if(i==7)return vec3(.12,.34,1.);
 return vec3(0.);
}
// Axis of each planet, and its turn in radians per second.
vec3 axis(int i){
 if(i==2)return vec3(.35,.90,.26);
 if(i==5)return normalize(vec3(-.17,.92,.33));
 if(i==6)return normalize(vec3(.83,.40,.38));
 if(i==7)return normalize(vec3(-.30,.92,.22));
 return normalize(vec3(.05,1.,.04));
}
vec4 rings(int i,vec3 d,vec3 c,float r,out float t){
 vec3 A=axis(i);t=dot(c-sysEye,A)/dot(d,A);
 if(t<0.){t=1e6;return vec4(0.);}
 vec3 q=sysEye+t*d-c;float x=length(q)/r,w=t*sysLens.y/res.y/r/max(.12,abs(dot(d,A)));
 if(x<1.15||x>2.2)return vec4(0.);
 vec3 L=normalize(-c);
 // Shadow of the planet on its rings.
 float along=dot(q,-L),off=length(q+L*along);
 float lit_=along>0.?mix(.05,1.,smoothstep(.96*r,1.03*r,off)):1.;
 if(i==6){
  float line=max(.006,w);
  float e=exp(-sq((x-1.95)/line))*min(1.,.012/line)+.35*exp(-sq((x-1.72)/line))*min(1.,.012/line);
  return vec4(vec3(.62,.72,.76)*lit_*e,e*.7);
 }
 float f1=n(vec3(x*31.,2.,3.)),f2=mix(n(vec3(x*96.,5.,1.)),.5,smoothstep(.004,.014,w)),f3=mix(n(vec3(x*310.,9.,4.)),.5,smoothstep(.0012,.0045,w));
 float body=smoothstep(1.20,1.28,x)*(1.-smoothstep(2.02,2.06,x));
 float dens=body*mix(.28,.94,smoothstep(1.42,1.50,x))*(.42+.55*f1+.38*(f2-.5)+.30*(f3-.5));
 dens*=1.-.93*exp(-sq((x-1.80)/max(.020,w)));dens*=1.-.55*exp(-sq((x-1.965)/max(.007,w)));
 dens=sat(dens);
 vec3 tint=mix(vec3(.62,.46,.30),vec3(1.,.87,.66),sat(.2+.9*f2*f1+.25*f3));
 return vec4(tint*1.18*lit_*dens,dens);
}
void main(){
 vec3 ray=normalize(vec3((st-.5)*sysLens,-1.)),d=normalize(sysView*ray);
 float pixel=sysLens.y/res.y,closest=FAR*.9;
 vec3 col=heavens(d);
 vec2 s=meet(sysEye,d,SUN);
 float b=dot(-sysEye,d);vec3 h=sysEye+d*b;
 vec3 flare=corona(sysEye,d);
 float face=b>0.?smoothstep(SUN+.5,SUN-.5,length(h)):0.;
 if(b>0.){
  float edge=sat(.5+(SUN-length(h))/(b*pixel));
  if(edge>0.){
   float t=s.y>0.?s.x:b;vec3 N=normalize(sysEye+t*d);
   col=mix(col+flare,photosphere(N,sat(dot(N,-d)),t*pixel/SUN),edge);
   if(edge>.5)closest=t;
   flare=vec3(0.);
  }
 }
 col+=flare;
 // Two thin layers give the dust some depth.
 vec4 sheet=vec4(0.);float level=1e6;
 for(int j=0;j<2;j++){
  float t=(PLANE-.34*float(j)-sysEye.y)/d.y;
  if(t<0.||t>closest)continue;
  vec4 v=dust(sysEye+t*d,t,abs(d.y));
  // Hardly any dust hangs between the viewer and the face of the sun.
  v*=(j==0?.68:.5)*(1.-.72*sysClear)*(1.-.88*face);
  sheet.rgb+=v.rgb*(1.-.5*sheet.a);sheet.a+=(1.-sheet.a)*v.a;
  if(j==0)level=t;
 }
 col=col*(1.-.8*sheet.a)+sheet.rgb;
 // Find the planet in front first. Its surface is the expensive part and is worked out once.
 int id=-1,hits=0;float edge=0.,near=1e6;
 for(int i=0;i<8;i++){
  vec3 o=sysEye-sysBodies[i].xyz;float u=dot(-o,d);
  if(u<0.)continue;
  float gap=length(o+d*u)-sysBodies[i].w,cover=sat(.5-gap/(u*pixel));
  if(cover<=0.)continue;
  hits++;
  if(u<near&&(id<0||gap<0.||edge<.5)){id=i;near=u;edge=cover;}
 }
 if(hits>1)edge=1.;
 vec3 before=vec3(0.),after=vec3(0.);
 for(int i=1;i<8;i++){
  vec3 c=sysBodies[i].xyz,o=sysEye-c;float r=sysBodies[i].w,u=dot(-o,d),gap=length(o+d*u)-r;
  if(u<0.||gap<0.||gap>r)continue;
  float facing=dot(normalize(o+d*u),normalize(normalize(-c)+.42*normalize(o)));
  vec3 a=air(i)*smoothstep(-.25,.7,facing)*(.62*exp(-gap/(.022*r))+.13*exp(-gap/(.10*r)));
  if(u<near)after+=a;else before+=a;
 }
 col+=before;
 float t5,t6;vec4 band5=rings(5,d,sysBodies[5].xyz,sysBodies[5].w,t5),band6=rings(6,d,sysBodies[6].xyz,sysBodies[6].w,t6);
 if(t5>near)col=col*(1.-band5.a)+band5.rgb;
 if(t6>near)col=col*(1.-band6.a)+band6.rgb;
 if(id>=0){
  vec3 c=sysBodies[id].xyz,o=sysEye-c;float r=sysBodies[id].w;
  // Some of the light comes from the side of the viewer, or half of every planet would be lost.
  vec3 L=normalize(normalize(-c)+.42*normalize(o)),A=axis(id);
  vec2 m=meet(o,d,r);float t=m.y>0.?m.x:near;
  vec3 N=normalize(o+t*d),V=-d,B=normalize(cross(A,vec3(0.,0.,1.))),C=cross(B,A);
  mat3 frame=mat3(B,A,C);
  float mu=max(.04,dot(N,V)),turn=sysTime*(id==4||id==5?.034:id==1?-.012:.022)+vec4(.4,1.,2.2,.7)[id&3]*float(id+1);
  vec3 q=N*frame,l=L*frame;q.xz=rot(turn)*q.xz;l.xz=rot(turn)*l.xz;
  float gloss;vec3 glow,skin=ground(id,q,l,t*pixel/(r*mu),gloss,glow);
  // The sun is large and near, so day fades softly into night.
  float nl=dot(N,L),day=smoothstep(-.10,.16,nl)*max(.06,.10+.92*nl);
  vec3 sun=vec3(1.95,1.62,1.28);
  if(id==5){
   // Shadow of the rings on Saturn.
   float k=dot(-(o+t*d),A)/dot(L,A),x=length(o+t*d+L*k)/r;
   if(k>0.)day*=1.-.72*smoothstep(1.22,1.30,x)*(1.-smoothstep(2.,2.06,x))*(1.-.8*exp(-sq((x-1.80)/.03)));
  }
  vec3 lit3=skin*(sun*day+vec3(.010,.014,.024)+vec3(.030,.016,.007)*sat(.5-.5*N.y))+glow;
  float shine=sat(dot(N,normalize(L+V)));
  lit3+=sun*vec3(1.,.86,.66)*gloss*(.55*pow(shine,60.)+.10*pow(shine,9.))*smoothstep(0.,.2,nl);
  lit3+=air(id)*pow(1.-mu,2.8)*(.02+1.05*smoothstep(-.25,.65,nl));
  col=mix(col,lit3,edge);
  if(edge>.5&&t<closest)closest=t;
  if(level<t)col=col*(1.-.8*sheet.a*edge)+sheet.rgb*edge;
 }
 col+=after;
 if(t5<=near){col=col*(1.-band5.a)+band5.rgb;if(band5.a>.5)closest=min(closest,t5);}
 if(t6<=near)col=col*(1.-band6.a)+band6.rgb;
 float viewZ=max(NEAR,-ray.z*closest);
 gl_FragDepth=FAR/(FAR-NEAR)*(1.-NEAR/viewZ);
 // Faint light sinks towards black, so the dust keeps its depth.
 col=max(col,vec3(0.));float l=dot(col,vec3(.3,.6,.1));
 gl_FragColor=vec4(col*l/(l+.018),1.);
}
