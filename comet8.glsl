// Comet: a glowing head, a straight blue tail of gas and a fan of golden dust that streams away from it.
varying vec2 st;
uniform vec2 res;
uniform sampler2D sky;
uniform highp sampler3D turbulence;
uniform float time,yaw,fx[12],glowPower,cloudMass,flowNoise,streamClock;
// Head, direction of the tail and of its breadth in space, seen from the camera in units of the comet's size.
// cometTail.w bends the tail along the path, cometSide.w is the brightness.
uniform vec3 cometHead;
uniform vec4 cometTail,cometSide;
// voyage: direction on screen in which the surroundings stream past, distance covered, strength.
uniform vec4 voyage;
// Share of the scenes in which the comet flies in front of the landscape.
uniform float cometNear;
uniform int tier;
mat2 turn(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float soft(vec3 p){vec3 f=fract(p);p=floor(p)+f*f*f*(f*(f*6.-15.)+10.);return textureLod(turbulence,(p+.5)/96.,0.).r;}
vec3 backdrop(vec2 p){
 vec3 ray=normalize(vec3(p,1.));ray.xz=turn(.21*yaw-.012*voyage.z)*ray.xz;
 return texture2D(sky,vec2(atan(ray.x,ray.z)*.159155+.5,asin(ray.y)*.31831+.5)).rgb;
}
// Both edges of the dust: a round front that opens into a fan.
vec2 fan(float a){a=max(a,0.);float round_=sqrt(.017*a);return vec2(-.55*round_+.050*a,round_+.43*a/(1.+.22*a));}
// Grains that ride along the fan. They keep their size on screen.
float grains(vec2 q,float u,float cells,float speed,float size,float amount){
 float l=log(q.y+.10),row=(l-speed*streamClock)*cells*.55,line=u*cells;
 vec2 id=floor(vec2(line,row)),w=fract(vec2(line,row))-.5;
 float luck=hash(id+13.7);
 if(luck>amount||id.x<0.||id.x>=cells)return 0.;
 w-=.55*(vec2(hash(id),hash(id+31.3))-.5);
 vec2 e=fan(q.y);
 vec2 g=vec2(w.x*(e.y-e.x)/cells,w.y*(q.y+.10)/(cells*.55));
 float shine=pow(hash(id+5.1),3.)*(.6+.4*sin(time*(1.5+3.*hash(id+2.2))+40.*luck));
 return shine*exp(-dot(g,g)/(size*size));
}
// Stars and dust at several distances stream past. The closer they are, the faster and longer their streaks.
vec3 rush(vec2 p){
 vec2 c=vec2(dot(p,vec2(voyage.y,-voyage.x)),dot(p,voyage.xy));vec3 sum=vec3(0.);
 int layers=tier==0?4:6;
 for(int i=0;i<6;i++){
  if(i>=layers)break;
  float n=float(i),near=.10*pow(1.95,n),lane=.022+.026*n,cell=.34+.30*n;
  float row=floor(c.x/lane),way=(c.y-near*.64*voyage.z)/cell+hash(vec2(row,n+3.))*19.;
  vec2 id=vec2(row,floor(way));float luck=hash(id+17.*n);
  if(luck>.34)continue;
  float x=c.x-(row+.5+.6*(hash(id+5.3)-.5))*lane,y=(fract(way)-.5)*cell,reach=.040*near+.0006;
  float thin=(.85+.22*n)/res.y,over=max(abs(y)-reach,0.);
  float glow=exp(-(x*x+over*over)/(thin*thin))*(.55+.45*y/reach);
  sum+=mix(vec3(.62,.80,1.),vec3(1.,.76,.48),hash(id+9.1))*glow*pow(hash(id+2.7),2.)*(1.5-.13*n);
 }
 // Thin veils of dust drift by between them.
 vec2 veil=vec2(c.x*3.6,c.y*1.1-voyage.z*.62);
 float mist=.5*soft(vec3(veil,83.))+.3*soft(vec3(veil*vec2(2.3,2.1)+vec2(9.,-voyage.z*.5),91.))+.2*soft(vec3(veil*vec2(6.1,4.3)+vec2(3.,-voyage.z*1.1),97.));
 return voyage.w*(sum+mix(vec3(.007,.012,.021),vec3(.020,.012,.007),smoothstep(.45,.75,mist))*sq(smoothstep(.34,.95,mist)));
}
void main(){
 vec2 screen=(st-.5)*res/res.y;
 // The tail is a flat sheet in space. Follow the line of sight to it for true perspective.
 vec3 ray=vec3(screen,1.),face=cross(cometTail.xyz,cometSide.xyz);
 float depth=dot(cometHead,face)/dot(ray,face);
 vec3 at=depth*ray-cometHead;
 vec2 q=vec2(dot(at,cometSide.xyz),dot(at,cometTail.xyz));
 q.x-=cometTail.w*q.y*q.y/(1.+.6*max(q.y,0.));
 bool seen=depth>0.&&depth<60.;
 float px=max(depth,0.)/res.y,flow=streamClock*.26,a=q.y;
 // The head is round from every side.
 vec2 along=normalize(cometTail.xy*cometHead.z-cometHead.xy*cometTail.z),ball=screen*cometHead.z-cometHead.xy;
 ball=vec2(dot(ball,vec2(along.y,-along.x)),dot(ball,along));
 float d=length(ball);
 vec3 ember=vec3(1.,.40,.10),gold=vec3(1.,.47,.14),pale=vec3(1.,.86,.66),blue=vec3(.10,.30,.88);
 // Night with a hint of teal below and a few warm stars.
#ifdef FRONT
 vec3 night=vec3(0.);
#else
 vec3 night=backdrop(screen)*vec3(.48,.52,.60)+vec3(.0012,.006,.010)*(1.-st.y)*(1.2-st.x);
 if(voyage.w>.001)night+=rush(screen);
#endif
 vec3 col=vec3(0.);
 for(int i=0;i<2;i++){
  vec2 grid=(screen+vec2(.05*yaw,0.)-voyage.xy*voyage.z*(.012+.010*float(i)))*(5.+4.*float(i)),id=floor(grid),w=(fract(grid)-.5-.7*(vec2(hash(id+7.),hash(id+53.))-.5))/(5.+4.*float(i));
  float luck=hash(id+91.*float(i+1)),r2=dot(w,w);
  if(luck<.13)night+=vec3(1.,.72,.44)*(.3+luck*4.)*(.0000011/(r2+.0000013)+.012*exp(-sqrt(r2)*230.));
 }
 // Gas and dust near the head sway together.
 float sway=.012*flowNoise*(soft(vec3(a*3.2-flow*2.,4.,time*.05))-.5)*smoothstep(.05,.6,a);
 vec2 e=fan(a);
 float width=max(.0005,e.y-e.x),u=(q.x+sway-e.x)/width;
 if(seen&&a>-.004){
  float young=exp(-a*5.5),reach=exp(-a*2.1)*(1.-smoothstep(1.3,2.,a));
  float inside=smoothstep(-.02,.05,u)*(1.-smoothstep(.72,1.04,u+.42*(soft(vec3(u*9.,a*4.-flow*4.,2.))-.5)));
  float front=smoothstep(.0,.006,a);
  // Threads follow the stream lines, larger knots travel outward between them.
  float ln=log(max(a,0.)+.07);
  float t1=soft(vec3(u*17.,ln*2.2-flow*2.2,11.)),t2=soft(vec3(u*44.,ln*2.6-flow*2.8,23.)),t3=soft(vec3(u*105.,ln*3.-flow*3.4,37.));
  float knots=soft(vec3(u*4.5,ln*4.-flow*4.,51.))*.6+soft(vec3(u*11.,ln*9.-flow*7.,71.))*.4;
  float threads=.42*t1+.34*t2+.24*t3;
  float streaks=smoothstep(.36,.78,threads);streaks=.14+.80*streaks+1.7*sq(streaks)*t2;
  float clumps=mix(1.,(.30+1.15*smoothstep(.26,.70,knots)),smoothstep(.06,.35,a));
  // The hollow behind the head glows like embers.
  float hollow=exp(-sq((u-.34)/.20))*exp(-sq((a-.085)/.075));
  // Swirled and turned from layer to layer, or the cells of the noise would show as squares.
  vec2 coal=q*vec2(210.,60.)-vec2(0.,flow*19.);
  coal=turn(.35)*coal+.8*(vec2(soft(vec3(coal*.7,3.)),soft(vec3(coal*.7,29.)))-.5);
  float crust=.36*soft(vec3(coal,7.))+.34*soft(vec3(turn(.4)*coal*2.3,17.))+.30*soft(vec3(turn(-.3)*coal*4.7,43.));
  vec3 dust=mix(mix(ember*vec3(.72,.62,.5),gold,.35+.5*t1),pale,young*.60);
  float side=.35+.65*smoothstep(.0,.55,u);
  col+=glowPower*cloudMass*dust*inside*front*streaks*clumps*side*(.15*reach+.85*young)*(1.-.80*hollow);
  col+=glowPower*ember*inside*front*hollow*(.10+1.25*sq(smoothstep(.40,.74,crust)));
  // Hot rims of the round front.
  float left=exp(-sq((u-.035)/(.035+.05*sat(a*3.)))),right=exp(-sq((u-.88+.12*(t1-.5))/.06));
  col+=glowPower*front*pale*left*2.6*exp(-a*12.)*(.7+.6*t2);
  col+=glowPower*front*gold*right*(1.0*exp(-a*11.)*(.4+t2)+.10*exp(-a*2.6)*streaks);
  // Tail of gas: a few twisted ribbons inside a soft glow.
  float at=q.x-e.x-.004-.052*a,spread=.0065+.050*a;
  float gas=smoothstep(.055,.24,a)*exp(-a*1.05)*(1.-smoothstep(1.4,2.2,a));
  float ribbons=0.;
  for(int i=0;i<6;i++){
   float n=float(i),off=.62*sin(n*2.4+1.)+.85*flowNoise*(soft(vec3(a*(4.2+n*.5)-flow*(4.+n*.4),n*7.,time*.03))-.5);
   float thin=.10+.12*hash(vec2(n,3.));
   ribbons+=(.35+.65*hash(vec2(n,8.)))*exp(-sq((at/spread-off)/thin))*(.45+1.1*soft(vec3(a*7.-flow*8.,n*5.,9.)));
  }
  float veil=exp(-sq(at/spread*.95));
  float fine=.75+.5*soft(vec3(at/spread*13.,a*3.-flow*4.,61.));
  col+=glowPower*mix(blue,vec3(.32,.60,1.),.25*exp(-a*3.))*gas*fine*(.15*veil+.34*ribbons);
  col+=glowPower*blue*.028*gas*smoothstep(-.05,.1,u)*(1.-smoothstep(.1,1.1,u));
  // Golden grains, denser in the knots and dominant far from the head.
  float size=max(.00085,.95*px),crowd=inside*sat(.08+.95*smoothstep(.36,.64,knots)*(.4+.8*t1))*smoothstep(.03,.22,a);
  float grain=grains(q,u,38.,.070,size*1.25,crowd*.45)*1.5+grains(q,u,83.,.080,size*.9,crowd*.85);
  if(tier>0)grain+=.9*grains(q,u,141.,.090,size*.8,crowd)+.8*grains(q,u,217.,.098,size*.75,crowd);
  col+=glowPower*mix(gold,ember,.30)*grain*3.6*exp(-a*1.25);
  // Now and then a splinter drifts up between gas and dust.
  for(int i=0;i<5;i++){
   float n=float(i),t=fract(streamClock/9.+n*.38),way=.05+1.05*t,row=.16+.62*fract(n*.618);
   vec2 f=fan(way),g=q-vec2(f.x+row*(f.y-f.x),way);
   g=turn(.10+.24*row)*g;
   col+=glowPower*gold*1.5*exp(-sq(g.x/.0021)-sq(g.y/(.016+.022*t)))*smoothstep(0.,.12,t)*(1.-smoothstep(.55,1.,t));
  }
 }
 // The head.
 vec2 core=ball-vec2(.004,.005);
 float c2=dot(core*vec2(1.,.72),core*vec2(1.,.72)),flick=1.+.05*sin(time*9.)+.04*sin(time*13.7);
 col+=glowPower*flick*(pale*(.00015/(c2+.00008))+ember*(.30*exp(-d*30.)+.020*exp(-d*9.)));
 float angle=atan(ball.y,ball.x),rays=pow(.5+.5*cos(angle*7.+1.),30.)+.7*pow(.5+.5*cos(angle*5.+2.6),40.);
 col+=glowPower*ember*rays*.10*exp(-d*34.);
 // Gas piles up in front of the head and is swept back around it.
 float bow=ball.y+.013-9.*ball.x*ball.x;
 col+=glowPower*vec3(.42,.66,1.)*.42*exp(-sq(bow/(.0026+.11*abs(ball.x))))*exp(-abs(ball.x)*62.);
 // Up close and far away it blends in softly.
#ifdef FRONT
 // The sky reaches the landscape developed, here the same lift has to happen on the spot.
 col=min(col*cometSide.w*fx[11],26.);
 float value=dot(col,vec3(.27,.59,.14));
 col=mix(vec3(value),col,.80)*2.3*pow(value+.004,-.22);
 col.g+=.16*max(0.,col.b-col.r);
 gl_FragColor=vec4(grade(col),.92*(1.-exp(-6.*value)))*cometNear;
#else
 gl_FragColor=vec4(min((night+col*cometSide.w*(1.-cometNear))*fx[11],26.),1.);
#endif
}
