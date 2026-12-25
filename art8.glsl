uniform float gold8;
varying vec2 st;
uniform sampler2D plate,noise;
uniform vec2 res;
uniform float time,bank,zoom,pan,lift,tilt,immersion,styles[9],amount,colorMix;
uniform vec3 lowTone,midTone,highTone;
float n(vec2 p){return texture2D(noise,(p+.5)/512.).r;}
float f(vec2 p){return .52*n(p)+.28*n(p*2.15+11.)+.14*n(p*4.6)+.06*n(p*9.5);}
float l(vec3 a){return dot(a,vec3(.27,.59,.14));}
float sq(float a){return a*a;}
float halo(float d,float w){return w/(abs(d)+w);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 src(vec2 p){return texture2D(plate,clamp(p,.001,.999)).rgb;}
float dots(vec2 p,float cut){
 vec2 cell=floor(p);float v=n(cell*3.);
 vec2 q=fract(p)-.5;
 return smoothstep(cut,1.,v)*exp(-9.*dot(q,q));
}
vec2 strokeFlow(vec2 p){
 vec2 v=vec2(-p.y,p.x)*.58;
 for(int i=0;i<4;i++){
  vec2 d=p-vec2(i%2==0?1.38:-1.35,i<2?.74:-.68);
  v+=vec2(-d.y,d.x)*((i%2==0?1.:-1.)*7.*exp(-2.2*dot(d,d)));
 }
 float bend=.82*(f(p*2.7+.05*time)-.5)+.19*sin(p.x*4.+time*.24);
 vec2 radial=p/max(.001,length(p));
 vec2 spiral=vec2(-radial.y,radial.x)-.31*radial;
 return rot(bend*.68)*normalize(mix(spiral,v/max(.001,length(v)),smoothstep(.72,1.66,length(p)))+vec2(.0001));
}
vec3 pigment(float value,float lit){
 vec3 blue=mix(vec3(.022,.036,.145),vec3(.07,.31,.69),smoothstep(.15,.64,value));
 blue=mix(blue,vec3(.49,.81,.92),smoothstep(.57,.98,value));
 vec3 gold=mix(vec3(.78,.32,.022),vec3(1.,.79,.16),smoothstep(.25,.68,value));
 gold=mix(gold,vec3(1.,.98,.71),smoothstep(.64,1.,value));
 return mix(blue,gold,smoothstep(.33,.64,lit));
}
vec3 night(vec2 p,float r,float a,vec2 unit){
 // Anchor the paint to the hole through zoom, roll and camera offsets.
 vec2 skyCoord=p;
 unit=min(res.y,res.x*1.12)*.36*zoom/res;
 p=rot(-bank)*((st-.5)*res/min(res.y,res.x*1.12)-vec2(pan,lift))/(.36*zoom);
 p.x+=.125*cos(tilt);
 r=length(p);
 vec2 radial=p/max(r,.001), tangent=vec2(-radial.y,radial.x);
 float lum=l(src(st));
 vec2 swirl=rot(3.25*log(max(.18,r)))*radial;
 float streak=n(swirl*5.2+vec2(.0,1.8*(r+.082*time)))-.5;
 float trace=streak*exp(-sq((r-.78)/.56));
 vec3 c=pigment(f(p*6.)*.77+.23*lum+.38*trace,lum+.32*trace);
 float relief=0.;
 // Overlapping tapered dabs with individual pigment loads and broken bristle marks.
 for(int layer=0;layer<2;layer++){
  float s=layer==0?20.:25.;
  // Stagger the paint layers to bound shear without resetting visible strokes.
  float age=mod(time+float(layer)*2.,4.);
  float weight=smoothstep(0.,1.4,age)*(1.-smoothstep(2.6,4.,age));
  float radius=max(.24,r),origin=radius+.082*age;
  float turn=3.25*log(origin/radius);
  vec2 sourceDir=rot(-turn)*radial;
  vec2 grid=sourceDir*origin*s+float(layer)*37.;
  vec2 cell=floor(grid);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
   vec2 id=cell+vec2(i,j);
   float seed=n(id),ink=n(id+67.);
   vec2 offset=id+.5+.56*(vec2(seed,ink)-.5)-grid;
   // Transport the stroke centre forward to sample the moving light.
   float dr=dot(offset,sourceDir);
   float arc=dot(offset,vec2(-sourceDir.y,sourceDir.x));
   vec2 shift=radial*dr+tangent*((arc+3.25*dr)*radius/origin-3.25*dr);
   vec2 center=p+shift/s;
   vec2 axis=rot(.32*(ink-.5))*strokeFlow(center);
   vec2 b=vec2(dot(-shift,axis),dot(-shift,vec2(-axis.y,axis.x)));
   b.y+=b.x*b.x*(seed-.5)*.49;
   b/=vec2(.73+.43*seed,.145+.20*ink);
   float bristle=n(vec2(b.x*1.6+seed*91.,b.y*5.+ink*81.));
   float edge=1.-dot(b,b)+.38*(bristle-.5);
   float dab=smoothstep(-.075,.23,edge);
   float light=l(src(st+rot(bank)*shift*unit/s));
   float load=.205+.38*trace+.34*ink+.18*seed+.24*light+.14*(bristle-.5);
   vec3 stroke=pigment(load,light+.32*trace+.24*(seed-.5));
   float ridge=exp(-sq((edge-.21)*6.));
   stroke*=.87+.22*bristle+.12*ridge;
   float opacity=weight*dab*(.8+.19*seed);
   c=mix(c,stroke,opacity);
   relief=mix(relief,.42*edge+.41*bristle+.17*ridge,opacity);
  }
 }
 float bump=clamp((dFdy(relief)-dFdx(relief))*res.y/630.,-.35,.35);
 c*=1.+bump*.46;
 p=skyCoord;
 vec2 grid=p*2.85,id=floor(grid);
 vec2 d=fract(grid)-.5+.46*(vec2(n(id*7.),n(id*11.+23.))-.5);
 float dist=length(d)+.048*(f(p*62.)-.5),seed=n(id*3.);
 float ring=sin(dist*65.+atan(d.y,d.x)*2.+time);
 float star=smoothstep(.51,.91,seed)*(.26+.74*exp(-dist*7.))*(1.-smoothstep(.17,.34,dist));
 c+=vec3(.98,.77,.17)*star*(1.46+.47*ring);
 c=mix(c,vec3(1.,.96,.6),smoothstep(.38,.6,star));
 vec2 weave=sin(gl_FragCoord.xy*2.09);
 c*=1.+.024*weave.x*weave.y+.045*(n(gl_FragCoord.xy)-.5);
 return mix(vec3(.006,.009,.025),c,smoothstep(.24,.55,r+.06*(f(p*13.)-.5)));
}
uniform highp sampler3D turbulence;
float irisNoise(vec3 v){return textureLod(turbulence,(v+.5)/96.,0.).r;}
uniform float yaw;
float mist(vec3 v){
 return .48*irisNoise(v)+.27*irisNoise(v*2.08+17.)+.15*irisNoise(v*4.3)+.10*irisNoise(v*9.2);
}
vec3 watcher(vec3 base){
 float t=time,face=abs(sin(tilt)),side=cos(tilt);
 float beat=mod(t+.48*sin(.55*t),10.);
 float blink=smoothstep(7.5,8.17,beat)*(1.-smoothstep(8.27,9.43,beat));
 // Camera frame and projected thickness of a tilted torus of gas.
 vec2 p=rot(-bank)*((st-.5)*res/min(res.y,res.x*1.12)-vec2(pan,lift))/zoom;
 p.x+=.048*side;
 p/=.445;
 float aspect=sqrt(.38+.62*face*face);
 vec2 q=vec2(p.x,p.y/aspect);
 float r=length(q);
 vec2 orbit=rot(yaw-.091*t+.72*log(.3+r))*q;
 float cloud=mist(vec3(orbit*4.,t*.11));
 vec2 w=orbit+.24*(vec2(cloud,mist(vec3(orbit*4.,8.+t*.12)))-.5);
 float gas=mist(vec3(w*8.,.14*t));
 float dust=mist(vec3(w*22.,t*.21));
 float vapor=.58*cloud+.29*gas+.13*dust;
 float pulse=.036*sin(1.13*t+.43*sin(.49*t))+.012*sin(2.26*t-.9);
 float rad=r+.25*(vapor-.5);
 float inner=mix(length(p),rad,.52)-.36-pulse;
 vec2 dir=rot(.28*(gas-.5)+.18*(cloud-.5))*orbit/max(.001,r);
 float filament=mist(vec3(dir*10.,rad*4.+t*.13));
 float light=clamp(1.8*vapor+.82*filament-.84,0.,1.3);
 vec3 tint=mix(vec3(.12,.22,.59),vec3(.16,.88,.94),smoothstep(.26,.72,gas));
 tint=mix(tint,vec3(1.,.51,.19),.8*exp(-sq((inner-.09)/.16)));
 float veil=smoothstep(-.06,.17,inner)*exp(-sq((rad-.72)/.37));
 vec3 iris=tint*(.27+1.77*light*light)*veil;
 iris+=vec3(.91,.67,.39)*exp(-sq((inner-.055)/.105))*light*.44;
   // Along a streamline r^1.5 decreases linearly. The logarithmic twist
   // accelerates each parcel as it falls toward the pulsing pupil.
   float radius=max(.12,r);
   float path=pow(radius,1.5)+.158*t;
   vec2 axis=rot(yaw+1.22*log(radius)-.083*t)*q/radius;
   float tendril=irisNoise(vec3(axis*8.,path*3.));
   axis=rot(.078*(tendril-.5)+.028*(cloud-.5))*axis;
   float braid=irisNoise(vec3(axis*21.,path*5.));
   float silk=irisNoise(vec3(axis*49.,path*8.+braid*.48));
   float fiber=smoothstep(.31,.77,.24*tendril+.38*braid+.38*silk);
   float glint=smoothstep(.57,.89,silk)*smoothstep(.26,.64,braid);
   float band=smoothstep(-.042,.105,inner)*(1.-smoothstep(.71,1.03,rad));
   float warmth=1.-smoothstep(.04,.31,inner);
   vec3 thread=mix(vec3(.18,.83,1.),vec3(1.,.61,.21),warmth);
   iris*=.56+.86*fiber;
   iris+=thread*band*(.68*fiber*fiber+.57*glint)*(.56+.8*light);
   iris+=vec3(1.,.62,.24)*exp(-sq((inner-.07)/.088))*(.09+.32*fiber);
 // Two billowing banks of vapor drift together during a blink.
 float span=1.-pow(abs(p.x)/1.69,1.63);
 float y=p.y/(.78+.22*face)+.15*span+.21*(cloud-.5)+.11*(gas-.5);
 float gap=min(.91*span*(1.-blink)-y,.55*span*(1.-blink)+y);
 float open=smoothstep(-.18,.19,gap)*(1.-blink);
 float wisps=exp(-sq(gap/.19))*smoothstep(-.18,.42,span);
 vec3 edge=mix(vec3(.35,.34,.72),vec3(1.,.54,.21),gas)*wisps*(.19+1.4*light*light);
 float fade=1.-smoothstep(1.3,1.96,length(p));
 vec3 sky=base*(.63+.29*open)*(1.-.33*band*open);
 sky*=1.-.84*open*(1.-smoothstep(-.11,.12,inner));
 vec3 mistLight=fade*(iris*open+edge+.09*tint*light);
 sky*=1.-.55*fade*exp(-sq((length(p)-.48)/.25));
 return sky+(1.-sky)*(1.-exp(-1.28*mistLight));
}
vec3 bloom(vec2 p,float r,float a,vec3 base){
 vec3 c=base*vec3(.38,.17,.42);
 for(int i=0;i<6;i++){
  float k=float(i),outer=1.16-k*.14+.06*sin(time*.45+k);
  float angle=a+2.39996*k+time*(.05+.013*k)-r*(.83+.18*k);
  float b=cos(angle*(5.+k));
  float d=r-outer*(.79+.21*b);
  float vein=pow(.5+.5*cos(angle*(5.+k)*8.+r*7.),7.);
  vec3 hue=mix(vec3(.54,.16,1.),vec3(1.,.48,.21),k*.2);
  c+=hue*(halo(d,.009)*.76+(.14+.15*vein)*exp(-5.*abs(d)))*smoothstep(.15,.38,r);
 }
 return c*smoothstep(.14,.24,r)+vec3(1.,.65,.23)*halo(r-.21,.008);
}
vec3 ink(vec2 p,vec2 unit){
 float paper=n(gl_FragCoord.xy)*.06+f(p*82.)*.06;
 vec2 uv=st+unit*.035*(vec2(f(p*34.),f(p*32.+17.))-.5);
 float v=l(src(uv)),edge=abs(v-l(src(uv+unit*.007)));
 float stain=smoothstep(.12,.75,v+.28*(f(p*12.)-.5));
 float black=clamp(stain*.9+edge*1.6+.18*smoothstep(.24,.27,v),0.,1.);
 return mix(vec3(1.,.967,.86)-paper,vec3(.022,.035,.057)+.34*paper,black);
}
vec3 chrome(vec2 p,float r,float a,vec3 base){
 float t=time*.36;
 float wave=r*3.+sin(a*3.+r*6.+t)*.34+.42*f(p*4.+t)+l(base)*1.32;
 float h=sin(wave*5.+sin(a*2.-t));
 float gloss=pow(1.-abs(h),6.);
 vec3 c=mix(vec3(.023,.037,.06),vec3(.69,.8,.91),smoothstep(-.18,.97,h));
 c+=gloss*vec3(.98,.89,.73)+pow(max(0.,-h),10.)*.34;
 return mix(base.bgr*.6,c,smoothstep(.19,.42,r)*(1.-smoothstep(.9,1.63,r))*.94)+base.bgr*.19;
}
vec3 angel(vec2 p,float r,vec3 base){
 vec3 c=base*vec3(.78,.61,.41);
 for(int i=0;i<5;i++){
  float k=float(i);
  vec2 q=rot(k*.628+time*.076)*p;
  q.y/= .48+.26*sin(time*.28+k*1.2);
  float d=length(q)-(.89+k*.062),a=atan(q.y,q.x)+time*(.12+.05*k);
  float engraving=pow(.5+.5*cos(a*84.),8.);
  float jewel=length(vec2(sin(a*6.)*.11,d));
  c+=vec3(1.,.61,.18)*(.69*halo(d,.005)+halo(abs(d)-.028,.002)*.45+engraving*exp(-45.*abs(d))*.7+halo(jewel,.005)*1.5);
  c+=vec3(1.,.98,.76)*exp(-65.*jewel);
 }
 return c+vec3(1.,.74,.34)*pow(.5+.5*sin(atan(p.y,p.x)*132.+time*.5),15.)*.31*exp(-3.*abs(r-.78));
}
float sea(vec2 p){
 float r=length(p);
 vec2 q=rot(2.5*log(r+.08)+time*.29)*p;
 return f(q*11.+time*.38)+.24*f(q*37.)+.11*sin(38.*r+time*2.+f(q*5.)*9.);
}
vec3 ocean(vec2 p,float r,vec3 base,vec2 unit){
 float h=sea(p);
 vec2 slope=(vec2(sea(p+vec2(.003,0.)),sea(p+vec2(0.,.003)))-h)*6.;
 float shine=pow(max(0.,dot(normalize(vec3(slope,1.)),normalize(vec3(.4,.55,1.)))),15.);
 vec3 c=mix(vec3(.004,.045,.112),vec3(.035,.55,.6),h*h);
 c+=vec3(.33,.77,.94)*l(src(st+.046*slope*unit))+.78*shine;
 c+=vec3(.76,.97,1.)*smoothstep(.81,.98,h+.1*n(p*210.));
 return mix(base.bgr*.48,c,smoothstep(.17,.41,r)*(1.-smoothstep(1.,1.65,r)))+vec3(.13,.86,1.)*halo(r-.28,.012);
}
vec2 rot(vec2 point,float angle){return rot(angle)*point;}
uniform float invDistance;
uniform int tier;
uniform float spin;
float radial(float u,float A,float B,float C){return u*(A+u*(1.5*B-2.*C*u));}
vec3 net(vec2 hit,float gain){
 float r=hit.x;
 float a=hit.y+yaw-.104*time+.72*log(max(1.,r));
 vec2 uv=vec2(log(max(r,1.)) * 14.+time*.43,a*12.73239545);
 vec2 delta=abs(fract(uv+.5)-.5);
 vec2 dx=dFdx(uv),dy=dFdy(uv);
 dx.y-=80.*round(dx.y/80.);
 dy.y-=80.*round(dy.y/80.);
 vec2 width=max(vec2(.001),sqrt(dx*dx+dy*dy));
 vec2 dist=delta/width;
 vec2 lanes=(1.-smoothstep(vec2(.26),vec2(.98),dist))*(1.-smoothstep(vec2(.36),vec2(1.13),width));
 float glow=exp(-1.22*min(dist.x,dist.y));
 // Each pulse keeps the ID of its co-rotating spiral. A constant
 // countdown in r^1.8 gives dr/dt proportional to -r^(-0.8).
 float lane=mod(floor(uv.y+.5),80.);
 float seed=fract(sin(lane*13.141+1.3)*4321.68);
 float period=6.4+seed*3.1;
 float travel=pow(max(r,.01),1.8)/10.;
 float lag=mod(travel+time+period*fract(lane*.381966+seed*.29)+.5*period,period)-.5*period;
 float activeLane=1.-step(1.,mod(lane,4.));
 float core=exp(-sq(lag/.057));
 float tail=exp(-max(0.,lag)*1.95)*smoothstep(-.043,.025,lag);
 float across=dist.y;
 float resolve=(1.-smoothstep(.31,.91,width.y))*(1.-smoothstep(.31,.5,delta.y));
 float spark=exp(-sq(across/1.82))*core;
 float haze=exp(-sq(across/4.2))*(.58*core+.29*tail);
 vec3 pulse=activeLane*resolve*(vec3(1.,.98,.85)*spark*2.2+
    vec3(.32,1.,.89)*tail*exp(-sq(across/1.35))*1.36+vec3(.09,.84,1.)*haze);

 float lines=max(lanes.x,lanes.y);
 float knots=lanes.x*lanes.y;
 vec3 tint=mix(vec3(.64,.36,1.),vec3(.09,.85,1.),smoothstep(2.4,6.,r));
 float opacity=smoothstep(1.82,2.52,r)*(1.-smoothstep(10.,19.,r));
 return opacity*gain*(tint*(lines*.57+glow*.18+.055)+vec3(.55,.93,1.)*knots*.43+pulse);
}
vec3 wire(vec3 base){
 vec2 first=vec2(0.),second=vec2(0.);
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

 if(n.y*nextN.y<=0.&&n.y!=nextN.y){
  float t=n.y/(n.y-nextN.y);
  float r=1./max(.001,mix(u,nextU,t));
  if(r>1.82&&r<19.){
   vec3 pos=normalize(mix(n,nextN,t));
   vec2 coord=vec2(r,atan(pos.z,pos.x)-twist-t*drag);
   if(hits==0)first=coord;else second=coord;
   hits++;if(hits==2)break;
  }
 }
 if(nextU<0.||nextU>1.189)break;
 prevN=n;n=nextN;prevU=u;u=nextU;twist+=drag;
 }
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

 vec3 mesh=net(first,1.)+net(second,.63);
 float d=abs(gap)/pixel;
 vec3 rim=vec3(.54,.91,1.)*(exp(-.67*d*d)+.38*exp(-d*.17)+.14*exp(-d*.036));
 vec3 dust=vec3(.14,.43,.65)*l(base)*.41+base.bgr*.075;
 return vec3(.005,.011,.036)+dust+mesh+rim;
}




uniform float contrast5,sat5,whole;
// Landscapes take on the light, pigment and line of a style. Its figures stay in the sky behind them.
vec2 slope(vec2 at,vec2 e){
 return vec2(l(src(at+vec2(e.x,0.)))-l(src(at-vec2(e.x,0.))),l(src(at+vec2(0.,e.y)))-l(src(at-vec2(0.,e.y))));
}
// A quarter-size copy: single pixels would make strokes and contours flicker.
uniform sampler2D g0;
vec3 calm(vec2 p){return texture2D(g0,clamp(p,.001,.999)).rgb;}
vec3 painted(){
 vec2 p=(st-.5)*res/res.y,pixel=res.y/res*.016;
 float v=l(calm(st));
 vec3 c=mix(calm(st),pigment(v,v),.6);
 float relief=0.;
 for(int layer=0;layer<2;layer++){
  float s=layer==0?52.:74.,turn=(time+float(layer)*2.)/4.,age=4.*fract(turn);
  float weight=smoothstep(0.,1.4,age)*(1.-smoothstep(2.6,4.,age));
  vec2 shift=vec2(31.,17.)*mod(floor(turn),64.)+float(layer)*37.;
  vec2 grid=p*s,cell=floor(grid);
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
   vec2 id=cell+vec2(i,j);
   float seed=n(id+shift),load=n(id+shift+67.);
   vec2 center=id+.5+.6*(vec2(seed,load)-.5),at=.5+center/s*res.y/res;
   // Follow the contours of the ground.
   vec3 tone=calm(at);float light=l(tone);
   vec2 g=vec2(l(calm(at+vec2(pixel.x,0.))),l(calm(at+vec2(0.,pixel.y))))-light;
   vec2 axis=rot(.3*(load-.5))*normalize(vec2(-g.y,g.x)*sign(g.x+.0001)+vec2(.05,.06*sin(at.x*9.+at.y*7.)));
   vec2 d=grid-center,b=vec2(dot(d,axis),dot(d,vec2(-axis.y,axis.x)));
   b.y+=b.x*b.x*(seed-.5)*.4;b/=vec2(1.15+.35*seed,.2+.17*load);
   float bristle=n(vec2(b.x*1.6+seed*91.,b.y*5.+load*81.));
   float edge=1.-dot(b,b)+.38*(bristle-.5);
   vec3 stroke=mix(tone,pigment(light*1.2+.05+.16*(load-.5),light+.11*(seed-.5)),.66)*(.84+.32*bristle);
   float opacity=weight*smoothstep(-.075,.23,edge)*(.8+.19*seed);
   c=mix(c,stroke,opacity);relief=mix(relief,.42*edge+.41*bristle,opacity);
  }
 }
 return c*(1.+.46*clamp((dFdy(relief)-dFdx(relief))*res.y/630.,-.35,.35));
}
vec3 land(vec3 base,vec2 p,float r,vec2 unit){
 float v=l(base);
 vec2 g=slope(st,1.25/res);
 float line=smoothstep(.05,.34,length(g));
 vec3 c=base*styles[0];
 if(styles[1]>.0001)c+=painted()*styles[1];
 if(styles[2]>.0001)c+=(base*vec3(.62,.74,.95)+vec3(.07,.2,.27)*(.25+v)*exp(-r*1.1))*styles[2];
 if(styles[3]>.0001)c+=(base*vec3(.72,.4,.86)+mix(vec3(.54,.16,1.),vec3(1.,.48,.21),smoothstep(.1,.6,v))*line*.6)*styles[3];
 if(styles[4]>.0001)c+=ink(p,unit)*(.7+.3*smoothstep(.02,.4,v))*styles[4];
 if(styles[5]>.0001){
  float h=sin(9.*v+1.2*f(p*3.+time*.05)-1.9);
  vec3 metal=mix(vec3(.023,.037,.06),vec3(.69,.8,.91),smoothstep(-.35,.97,h))*(.35+.95*v);
  c+=(metal+pow(1.-abs(h),6.)*vec3(.98,.89,.73)*.45*v+base.bgr*.15)*styles[5];
 }
 if(styles[6]>.0001)c+=(mix(vec3(v),base,.4)*vec3(1.12,.8,.46)+vec3(1.,.66,.24)*line*(.35+.65*v))*styles[6];
 if(styles[7]>.0001){
  float net=1.-abs(f(p*6.+vec2(time*.16,time*.11))+f(p*7.-vec2(time*.12,-time*.17)+31.)-1.);
  c+=(mix(vec3(.004,.045,.112),vec3(.05,.62,.68),v)+base*.35+vec3(.33,.77,.94)*pow(net,16.)*(.05+.42*v))*styles[7];
 }
 if(styles[8]>.0001){
  float level=l(calm(st))*9.,contour=1.-smoothstep(.4,1.4,abs(fract(level+.5)-.5)/max(.02,fwidth(level)));
  c+=(vec3(.005,.011,.036)+vec3(.14,.43,.65)*v*.35+mix(vec3(.64,.36,1.),vec3(.09,.85,1.),smoothstep(.05,.5,v))*(.85*line+.3*contour))*styles[8];
 }
 return c;
}
void main(){
 vec3 base=src(st);
 float ground=whole*min(1.,texture2D(plate,st).a/.9);
 float scale=min(res.y,res.x*1.12);
 float size=.36*clamp(pow(zoom,.54),.63,1.48);
 vec2 unit=scale*size/res;
 vec2 p=rot(-bank*.54)*((st-.5)*res/scale-.54*vec2(pan,lift))/size;
 float r=length(p),a=atan(p.y,p.x);
 vec3 c=base*styles[0];
 if(ground<.999){
 if(styles[1]>.0001)c+=night(p,r,a,unit)*styles[1];
 if(styles[2]>.0001)c+=watcher(base)*styles[2];
 if(styles[3]>.0001)c+=bloom(p,r,a,base)*styles[3];
 if(styles[4]>.0001)c+=ink(p,unit)*styles[4];
 if(styles[5]>.0001)c+=chrome(p,r,a,base)*styles[5];
 if(styles[6]>.0001)c+=angel(p,r,base)*styles[6];
 if(styles[7]>.0001)c+=ocean(p,r,base,unit)*styles[7];
 if(styles[8]>.0001)c+=wire(base)*styles[8];
 }
 if(ground>.001)c=mix(c,land(base,p,r,unit),ground);
 c=mix(base,clamp(c,0.,1.),amount);
 float v=l(c);
 vec3 toned=mix(lowTone,midTone,smoothstep(.0,.54,v));
 toned=mix(toned,highTone,smoothstep(.5,.91,v));
 toned=mix(toned,vec3(1.),smoothstep(.87,1.,v));
 if(gold8>.001){
  vec3 molten=mix(vec3(3.,2.,4.),vec3(36.,16.,12.),smoothstep(0.,.21,v));
  molten=mix(molten,vec3(163.,66.,24.),smoothstep(.17,.53,v));
  molten=mix(molten,vec3(255.,157.,53.),smoothstep(.46,.69,v));
  molten=mix(molten,vec3(255.,229.,168.),smoothstep(.66,.88,v));
  molten=mix(molten,vec3(255.,249.,232.),smoothstep(.84,1.,v));
  toned=mix(toned,molten/255.,gold8);
 }
 c=mix(c,toned,colorMix);c=mix(vec3(l(c)),c,sat5);gl_FragColor=vec4((c-.35)*contrast5+.35,1.);
}
