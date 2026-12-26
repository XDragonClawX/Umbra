// Comet: a glowing head, a straight blue tail of gas and a fan of golden dust that streams away from it.
varying vec2 st;
uniform vec2 res;
uniform sampler2D sky;
uniform highp sampler3D turbulence;
uniform float time,yaw,fx[12],glowPower,cloudMass,flowNoise,streamClock;
// comet: head on screen, direction of the tail, size.
uniform vec4 comet;
uniform int tier;
mat2 turn(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float soft(vec3 p){vec3 f=fract(p);p=floor(p)+f*f*f*(f*(f*6.-15.)+10.);return textureLod(turbulence,(p+.5)/96.,0.).r;}
vec3 backdrop(vec2 p){
 vec3 ray=normalize(vec3(p,1.));ray.xz=turn(.21*yaw)*ray.xz;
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
void main(){
 vec2 screen=(st-.5)*res/res.y;
 float scale=comet.w,px=1./(res.y*scale),flow=streamClock*.11;
 vec2 q=turn(1.5707963-comet.z)*(screen-comet.xy)/scale;
 float a=q.y,d=length(q);
 vec3 ember=vec3(1.,.40,.10),gold=vec3(1.,.47,.14),pale=vec3(1.,.86,.66),blue=vec3(.10,.30,.88);
 // Night with a hint of teal below and a few warm stars.
 vec3 col=backdrop(screen)*vec3(.48,.52,.60)+vec3(.0012,.006,.010)*(1.-st.y)*(1.2-st.x);
 for(int i=0;i<2;i++){
  vec2 grid=(screen+vec2(.05*yaw,0.))*(5.+4.*float(i)),id=floor(grid),w=(fract(grid)-.5-.7*(vec2(hash(id+7.),hash(id+53.))-.5))/(5.+4.*float(i));
  float luck=hash(id+91.*float(i+1)),r2=dot(w,w);
  if(luck<.13)col+=vec3(1.,.72,.44)*(.3+luck*4.)*(.0000011/(r2+.0000013)+.012*exp(-sqrt(r2)*230.));
 }
 // Gas and dust near the head sway together.
 float sway=.012*flowNoise*(soft(vec3(a*3.2-flow*2.,4.,time*.05))-.5)*smoothstep(.05,.6,a);
 vec2 e=fan(a);
 float width=max(.0005,e.y-e.x),u=(q.x+sway-e.x)/width;
 if(a>-.004){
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
  float grain=grains(q,u,38.,.030,size*1.25,crowd*.45)*1.5+grains(q,u,83.,.034,size*.9,crowd*.85);
  if(tier>0)grain+=.9*grains(q,u,141.,.038,size*.8,crowd)+.8*grains(q,u,217.,.041,size*.75,crowd);
  col+=glowPower*mix(gold,ember,.30)*grain*3.6*exp(-a*1.25);
  // Now and then a splinter drifts up between gas and dust.
  for(int i=0;i<2;i++){
   float n=float(i),t=fract(streamClock/23.+n*.5),way=.06+.75*t,row=.20+.11*n;
   vec2 f=fan(way),g=q-vec2(f.x+row*(f.y-f.x),way);
   g=turn(.10+.24*row)*g;
   col+=glowPower*gold*1.5*exp(-sq(g.x/.0021)-sq(g.y/(.016+.022*t)))*smoothstep(0.,.12,t)*(1.-smoothstep(.55,1.,t));
  }
 }
 // The head.
 vec2 core=q-vec2(.004,.005);
 float c2=dot(core*vec2(1.,.72),core*vec2(1.,.72)),flick=1.+.05*sin(time*9.)+.04*sin(time*13.7);
 col+=glowPower*flick*(pale*(.00015/(c2+.00008))+ember*(.30*exp(-d*30.)+.020*exp(-d*9.)));
 float angle=atan(q.y,q.x),rays=pow(.5+.5*cos(angle*7.+1.),30.)+.7*pow(.5+.5*cos(angle*5.+2.6),40.);
 col+=glowPower*ember*rays*.10*exp(-d*34.);
 gl_FragColor=vec4(min(col*fx[11],26.),1.);
}
