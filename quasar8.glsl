// Quasar: a wide golden disc seen from above, its wall of dust, the jet and the outburst of the core.
varying vec2 st;
uniform vec2 res;
uniform sampler2D sky;
uniform highp sampler3D turbulence;
uniform float time,yaw,fx[12],glowPower,cloudMass,flowNoise,streamClock;
// quasar: turn of the disc, height of the camera as an angle, outburst, small star that flares up.
// quasarView: centre on screen, focal length, roll.
uniform vec4 quasar,quasarView;
uniform int tier;
const float TAU=6.2831853,PITCH=.28,FAR=2.9;
mat2 turn(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float field(vec3 p){return textureLod(turbulence,(p+.5)/96.,0.).r;}
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
// Position along the spiral lines (x) and across them (y, a full turn is one period).
vec2 spiral(vec2 q){float l=log(max(.02,length(q)));return vec2(l,atan(q.y,q.x)+l/PITCH);}
float streak(vec2 s,float fine,float along){return field(vec3(cos(s.y)*fine,sin(s.y)*fine,s.x*along)+40.);}
// The wall follows one spiral line. x: height profile, y: signed distance across it.
vec2 wall(vec2 q){
 float r=length(q),psi=mod(.52-atan(q.y,q.x)+quasar.x,TAU);
 float d=log(max(.02,r)/.80)-PITCH*(psi-.45);
 float ends=smoothstep(.0,1.0,psi)*(1.-smoothstep(2.9,4.2,psi));
 return vec2(ends*exp(-sq(d/(d<0.?.24:.10))),d);
}
// Rounded puffs. The eased coordinates hide the grid of the noise texture.
float soft(vec3 p){vec3 f=fract(p);return field(floor(p)+f*f*f*(f*(f*6.-15.)+10.));}
float billow(vec3 p){return sqrt(sq(2.*soft(p)-1.)+.004);}
float height(vec2 q,int fine){
 vec2 w=wall(q);
 float h=0.;
 if(w.x>.004){
  vec2 c=turn(-.018*streamClock)*q;
  float a=soft(vec3(c*7.,2.)),b=billow(vec3(c*17.+2.*a,5.+.03*time));
  float puffs=.30+.85*a+.42*b;
  if(fine>0)puffs+=.20*billow(vec3(c*39.+2.*a,9.));
  if(fine>1)puffs+=.055*billow(vec3(c*88.+a,3.));
  h=.105*w.x*puffs*min(1.5,length(q))*mix(.55,1.,min(1.,cloudMass));
 }
 return h;
}
vec3 backdrop(vec2 p){
 vec3 ray=normalize(vec3(p,1.));ray.xz=turn(.21*yaw)*ray.xz;
 return texture2D(sky,vec2(atan(ray.x,ray.z)*.159155+.5,asin(ray.y)*.31831+.5)).rgb;
}
// Grains of gold on rings that turn at their own speed. s: spread of a grain on screen.
float glitter(vec2 q,float cells,vec3 rd,vec3 n,float s,float amount){
 float r=length(q),l=log(max(.02,r))*cells,ring=floor(l),count=floor(cells*TAU);
 float a=(atan(q.y,q.x)/TAU+.5)*count+streamClock*count*.0042/pow(max(.12,exp(ring/cells)),1.5);
 float id=mod(floor(a),count);
 vec2 key=vec2(id,ring+80.);
 float luck=hash(key+3.7);
 if(luck>amount)return 0.;
 vec2 w=vec2(fract(a)-.5,fract(l)-.5)-.5*(vec2(hash(key),hash(key+19.1))-.5);
 float cell=r/cells;
 // From ring coordinates to the ground and on to the screen, which shortens the depth.
 vec2 e=q/max(r,.001),g=cell*(w.y*e+w.x*vec2(-e.y,e.x));
 vec3 off=vec3(g.x,-dot(n.xz,g)/n.y,g.y);
 float d2=dot(off,off)-sq(dot(off,rd));
 float shine=pow(hash(key+7.3),3.)*(.45+.55*sin(time*(1.+3.*hash(key+2.))+TAU*luck*40.));
 return max(0.,shine)*exp(-max(0.,d2)/(s*s));
}
void main(){
 vec2 screen=(st-.5)*res/res.y,p=turn(-quasarView.w)*(screen-quasarView.xy);
 float focal=quasarView.z,el=quasar.y,burst=quasar.z,px=1./res.y;
 vec3 rd=normalize(vec3(p,focal));
 rd=vec3(rd.x,rd.y*cos(el)-rd.z*sin(el),rd.y*sin(el)+rd.z*cos(el));
 vec3 ro=FAR*vec3(0.,sin(el),-cos(el));
 vec3 gold=vec3(1.,.43,.085),pale=vec3(1.,.69,.31),slate=vec3(.085,.125,.175),umber=vec3(.20,.075,.028);
 float power=glowPower*(1.+1.5*burst);
 // Night sky with a bluish veil above the far edge of the disc.
 vec3 col=backdrop(screen)*vec3(.50,.55,.66);
 float rise=max(0.,rd.y+.20);
 col+=slate*(.13*exp(-rise*9.)+.003)+vec3(.022,.015,.006)*burst*glowPower;
 float cover=0.;
 if(rd.y<-.001){
  const float TOP=.27;
  float t0=(TOP-ro.y)/rd.y,t1=-ro.y/rd.y,t=t1;
  if(t0<14.){
   int steps=tier==0?22:(tier==1?38:64);
   float dt=(t1-t0)/float(steps),prev=t0;
   for(int i=1;i<=64;i++){
    if(i>steps)break;
    float s=t0+dt*float(i);vec3 v=ro+rd*s;
    if(v.y<height(v.xz,0)){
     float lo=prev,hi=s;
     for(int j=0;j<5;j++){float m=.5*(lo+hi);vec3 u=ro+rd*m;if(u.y<height(u.xz,1))hi=m;else lo=m;}
     t=hi;break;
    }
    prev=s;
   }
   vec3 v=ro+rd*t;
   vec2 q=v.xz;
   float r=length(q);
   cover=1.-smoothstep(1.7,2.9,r);
   if(cover>.001){
    vec2 s=spiral(q),w=wall(q);
    float grain=px*t/focal,e=max(.004,1.5*grain);
    float h=height(q,2);
    vec3 normal=normalize(vec3(h-height(q+vec2(e,0.),2),e,h-height(q+vec2(0.,e),2)));
    float flow=.05*streamClock;
    vec2 s1=s+vec2(0.,flow),s2=s+vec2(0.,flow*1.7);
    s1.y+=.10*flowNoise*(field(vec3(q*3.,1.))-.5);s2.y+=.07*flowNoise*(field(vec3(q*5.,7.))-.5);
    // Fade threads that are finer than a pixel.
    float blurred=1./(1.+sq(26.*grain/(r*abs(rd.y)+.02)));
    float broad=streak(s1,5.,5.),mid=streak(s1,15.,4.),thin=mix(.5,streak(s2,46.,5.),blurred);
    float lines=.40*broad+.33*mid+.27*thin;
    float ridge=smoothstep(.47,.70,.55*mid+.45*thin);
    // Light of the core, blocked by the wall in front of a point.
    vec3 lamp=vec3(0.,.16+.10*burst,0.)-vec3(q.x,h,q.y);
    float dist=length(lamp);lamp/=dist;
    float open=1.;
    if(w.x>.01){
     float now=v.y;
     for(int i=1;i<=6;i++){
      float k=.022*float(i)*(1.+.25*float(i));
      open=min(open,sat(1.+(now+lamp.y*k+.010-height(q+lamp.xz*k,1))*15.));
     }
    }
    float lit=power*(.16/(dist*dist+.10)+.10);
    float outside=sat(smoothstep(-.02,.22,w.y)*smoothstep(.02,.4,1.-w.x)+smoothstep(1.5,2.6,r));
    vec3 body=mix(mix(vec3(.38,.27,.16),umber,smoothstep(.30,1.15,r)),slate,max(outside,.55*smoothstep(.4,.7,broad)));
    float shape=smoothstep(.25,.75,lines);
    col=mix(col,body*(.025+.50*shape*shape+.20*ridge)*(.36+.75*power*exp(-r*1.5)),cover);
    // Golden threads, close to the core and in a few arcs further out.
    float arcs=smoothstep(.55,.70,streak(s1,3.1,1.6));
    float inner=exp(-sq((r-.46)/.30));
    float thread=smoothstep(.52,.80,.45*mid+.55*thin)*(1.15*inner+.55*arcs*exp(-.45*r)*(1.-.8*w.x));
    col+=cover*power*mix(gold,pale,inner*.5)*thread*.62;
    col+=cover*power*gold*(.50*exp(-r*5.6)+.035*exp(-r*1.5))*(.35+1.3*shape);
    // The wall itself: bright cauliflower tops towards the core, deep brown behind.
    if(w.x>.004){
     float face=sat(dot(normal,normalize(lamp+vec3(0.,.45,0.))));
     float hollow=smoothstep(.02,.16,h/(.6+.4*r));
     vec3 rock=mix(umber*.55,vec3(.78,.47,.20),smoothstep(.15,.95,face)*(.35+.65*hollow));
     rock=rock*(.05+3.1*lit*face*(.22+.78*open))+umber*.055;
     col=mix(col,rock,smoothstep(.03,.30,w.x));
    }
    // Glitter gathers on the wall and along the threads.
    float size=max(.0009*t,.95*grain);
    float crowd=sat(.02+.75*w.x*smoothstep(-.30,.0,w.y)*(1.-.75*smoothstep(.06,.2,w.y))*smoothstep(.40,.62,soft(vec3(q*9.,20.)))+.30*arcs*exp(-.3*r)+.25*inner*ridge);
    vec3 slope=vec3(0.,1.,0.);
    if(w.x>.01){float o=.02,b=height(q,0);slope=normalize(vec3(b-height(q+vec2(o,0.),0),o,b-height(q+vec2(0.,o),0)));slope.y=max(.25,slope.y);}
    float spark=glitter(q,34.,rd,slope,size*1.15,crowd*.6)*1.3+glitter(q,71.,rd,slope,size,crowd*.8);
    if(tier>0)spark+=.9*glitter(q,113.,rd,slope,size*.8,crowd)+.7*glitter(q,171.,rd,slope,size*.7,crowd);
    col+=cover*mix(gold,pale,.55)*spark*(1.6+6.*lit)*(.45+.55*open)*2.1;
   }
  }
 }
 // Crescent moon and stars stay behind the disc.
 float free=1.-cover;
 vec2 m=screen-quasarView.xy-focal*vec2(.062,.343);
 float moon=smoothstep(.0225,.0225-1.5*px,length(m))*smoothstep(.0225-1.*px,.0225+1.5*px,length(m+vec2(.0085,-.0015)));
 col+=free*vec3(1.,.90,.68)*moon*1.1;
 vec2 k=screen-quasarView.xy-focal*vec2(-.29,.33);
 float kd=dot(k,k);
 col+=free*vec3(.92,.95,1.)*quasar.w*(.000022/(kd+.0000075)+.10*exp(-sqrt(kd)*42.));
 // Core, the light it throws into the haze, and the jet above it.
 float d=length(p*vec2(1.,1.35));
 float haze=.5+field(vec3(p*7.,time*.05))*.9;
 col+=glowPower*pale*(.0006/(d*d+.0003)+.40*exp(-d*21.));
 col+=glowPower*gold*(.085*exp(-d*7.5)*haze+burst*(.13*exp(-d*3.4)+.018));
 float along=p.y+.006,tilt=p.x+.02*sin(along*5.+.4*time)*along;
 float width=.0065+.085*along;
 if(along>0.){
  float shaft=exp(-sq(tilt/width))+.35*exp(-sq(tilt/(width*2.4)));
  float smoke=.45+1.1*field(vec3(tilt/width*1.2,along*16.-time*1.1,3.));
  col+=glowPower*mix(pale,gold,sat(along*5.))*shaft*smoke*exp(-along*7.5)*(.62+.5*burst)*smoothstep(0.,.03,along);
 }
 // The outburst dazzles the lens: uneven rays, a level streak and a few reflections.
 if(burst>.002){
  vec2 f=screen-quasarView.xy;
  float fd=length(f),a=atan(f.y,f.x),rays=0.;
  for(int i=0;i<12;i++){
   float n=float(i),aim=.35+n*.5236+.5*hash(vec2(n,4.)),reach=.055+.055*hash(vec2(n,9.))*(.85+.15*sin(time*.7+n*2.));
   float off=abs(sin(.5*(a-aim)))*2.*fd;
   if(cos(a-aim)>0.)rays+=exp(-off*off/sq(.0016+.012*fd))*exp(-fd/reach);
  }
  col+=burst*glowPower*pale*(.0065/(fd*fd+.0011)+2.6*rays);
  col+=burst*glowPower*pale*exp(-abs(f.y)*330.)*exp(-abs(f.x)*6.5)*.9;
  for(int i=0;i<6;i++){
   float n=float(i),b=n*1.13+2.5+.4*hash(vec2(n,1.)),far=.085+.026*n;
   vec2 c=far*vec2(cos(b),.75*sin(b)),g=turn(-b)*(f-c);
   float spot=exp(-sq(g.x/(.012+.002*n))-sq(g.y/.0042));
   col+=burst*glowPower*mix(gold,vec3(.72,.95,.55),.45*hash(vec2(n,6.)))*spot*(.25+.5*hash(vec2(n,2.)));
  }
 }
 gl_FragColor=vec4(min(col*fx[10],26.),1.);
}
