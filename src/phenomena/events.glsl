// Skies with an event of their own: Supernova, Pulsar and the space around the Wormhole.
varying vec2 st;
uniform vec2 res;
uniform sampler2D noise;
uniform highp sampler3D turbulence;
uniform float time,yaw,fx[12],eventSky,glowPower,cloudMass,flowNoise,mirrored;
uniform vec2 eventPos;
// nova: seconds since the explosion, radius of the remnant, light of the star, light of the remnant.
uniform vec4 nova;
uniform vec3 beam;
uniform int tier;
mat2 turn(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
//SPACE
float field(vec3 p){return n(p+1.);}
float mist(vec3 p){
 float v=0.,w=.51;
 for(int i=0;i<5;i++){v+=field(p)*w;p=p.yzx*2.08+15.2;w*=.498;}
 return v;
}
// The sky of the solar system, with torn threads of warm gas in front of it.
vec3 stars(vec2 p){
 vec2 q=p*1.15+vec2(.12*sin(yaw),0.);
 return heavens(q,q-vec2(.62,.30),1.15/res.y);
}
vec3 threads(vec2 p,vec3 warm,vec3 cold){
 vec3 q=mat3(.36,.48,-.80,-.80,.60,0.,.48,.64,.60)*vec3(p*2.3+vec2(yaw*.4,0.),time*.010);float px=1./res.y;
 float a=fb(q+7.,px*2.3),b=fb(q*2.1+2.2*a+19.,px*5.);
 float where=smoothstep(.47,.70,.6*n(q*.9+3.)+.4*a);
 float line=exp(-(abs(a-.5)+.6*abs(b-.5))*26.),film=exp(-abs(b-.5)*30.);
 return mix(warm,cold,smoothstep(.45,.62,n(q*1.3+30.)))*where*(.62*line+.05*film+.015*a);
}
float coarse(vec3 p){return .55*field(p)+.29*field(p.yzx*2.1+7.)+.16*field(p.zxy*4.3+3.);}
// Emission of the remnant in coordinates that expand with it. Threads run where two folded
// sheets of gas cross, thin glowing skins mark the shock in front of them.
vec3 remnant(vec2 p,out float cover){
 cover=0.;
 float R=nova.y,age=nova.x;
 vec2 q=p/R;
 float b2=dot(q,q);
 if(b2>1.5)return vec3(0.);
 int steps=tier==0?24:(tier==1?46:64);
 float reach=sqrt(1.5-b2),ds=2.*reach/float(steps),tr=1.;
 vec3 sum=vec3(0.);
 float start=fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.00584)))+.618*mod(floor(time*24.),64.));
 // Just enough jitter to hide the slices, without leaving a pattern of dots.
 start=.5+.22*(start-.5);
 float young=exp(-age*.22),fine=mix(26.,60.,smoothstep(4.,26.,age));
 for(int i=0;i<64;i++){
  if(i>=steps)break;
  vec3 v=vec3(q,-reach+(float(i)+start)*ds);
  float r=length(v);
  if(r>1.2||r<.12)continue;
  vec3 n=v/r;n.xz=turn(.022*age+.4)*n.xz;
  float lumps=coarse(n*2.7+3.),edge=.80+.75*(lumps-.5);
  float x=r-edge;
  if(x>.2||x<-.62)continue;
  float patch_=smoothstep(.40,.60,coarse(n*1.9+17.));
  vec3 w=n*(3.4+3.2*r)+1.6*lumps;
  float f=coarse(w),g=coarse(w*1.7+f*1.6+20.);
  float thread=exp(-(abs(f-.5)+.7*abs(g-.5))*fine);
  float sheet=exp(-abs(f-.5)*fine*1.6);
  float shell=exp(-sq(x/.13)),inner=smoothstep(-.62,-.2,x)*(1.-smoothstep(-.2,0.,x));
  float skin=exp(-sq((x-.10)/.03));
  vec3 hydrogen=vec3(1.,.17,.045),sulfur=vec3(1.,.44,.085),oxygen=vec3(.05,.60,.78);
  vec3 tint=mix(hydrogen,sulfur,smoothstep(.44,.6,field(n*6.+4.)));
  vec3 glow=tint*(thread*7.4+sheet*.34)*shell*(.05+1.15*patch_);
  glow+=oxygen*(skin*(.05+.75*patch_*(.4+sheet))+sheet*inner*.30+shell*.035);
  glow+=vec3(.42,.24,.52)*thread*inner*1.1;
  float crack=exp(-abs(g-.49)*17.);
  glow+=mix(vec3(1.,.26,.07),vec3(1.,.80,.56),crack)*young*shell*(.05+2.9*crack*crack)*1.5;
  float dust=cloudMass*(shell*(.25+2.2*thread*patch_)+4.*young*shell);
  sum+=tr*glow*ds;tr*=exp(-dust*ds);
 }
 cover=1.-tr;
 return sum*1.25;
}
vec3 supernova(vec2 screen){
 vec2 p=screen-eventPos;
 float d=length(p),age=nova.x;
 vec3 col=stars(screen)+threads(screen,vec3(.30,.115,.035),vec3(.07,.075,.13));
 if(age>0.){
  float cover;
  vec3 gas=remnant(p,cover);
  col=col*(1.-cover)+gas*nova.w;
  // The first light races ahead of the gas and lights up the dust around it.
  float front=.05+.30*age,shine=exp(-age*.33);
  float lag=(front-d)/(.012+.022*age),echo=(lag>0.?exp(-lag):exp(-lag*lag*9.))*smoothstep(0.,.4,age);
  col+=vec3(.46,.62,1.)*echo*shine*(.02+1.5*pow(max(0.,mist(vec3(screen*8.,1.))-.30),1.7)*2.);
 }
 // The star itself, first a restless red giant, later a tiny hot core.
 float size=age>0.?.0022:.017*(1.+.05*sin(time*2.1)+.03*sin(time*5.3));
 vec3 tint=age>0.?mix(vec3(1.),vec3(.55,.74,1.),smoothstep(1.,8.,age)):mix(vec3(1.,.42,.17),vec3(1.,.8,.55),smoothstep(-2.5,-.2,age));
 if(age<=0.){
  size*=1.-.72*smoothstep(-1.6,-.05,age);
  float r=d/size;
  if(r<1.){
   vec3 n=vec3(p/size,sqrt(1.-r*r));
   float cells=mist(n*4.+vec3(time*.12));
   col=tint*(.5+n.z)*(1.1+7.*(cells-.42));
  }
 }
 float ray=pow(abs(cos(atan(p.y,p.x)*3.+.3)),24.)+.35*pow(abs(cos(atan(p.y,p.x)*4.+1.7*field(vec3(time*.2)))),14.);
 float light=nova.z;
 col+=tint*light*(size*size*2.4/(d*d+size*size*1.2)+.045*exp(-d*(age>0.?13.:20.))+.018*ray*exp(-d*9.));
 return col;
}
vec3 pulsar(vec2 screen){
 vec2 p=screen-eventPos;
 float d=length(p);
 vec3 col=stars(screen)+threads(screen,vec3(.17,.075,.030),vec3(.06,.07,.14));
 // Wind torus around the star, with ripples running outward.
 vec2 e=turn(-.32)*p;e.y*=2.7;
 float r=length(e),swirl=mist(vec3(normalize(e)*2.2,r*9.-time*.35));
 float rings=pow(.5+.5*sin(r*115.-time*2.6+5.*swirl),4.);
 float torus=exp(-sq((r-.115)/.062))+.35*exp(-r*7.);
 // Dust in fine threads, lit cold by the star and warm further out.
 vec4 disc=orbiting(e,.075,.85,.9*time,mix(1.,2.7,abs(e.y)/max(.001,r))/res.y);
 disc.rgb=mix(disc.rgb,dot(disc.rgb,vec3(.4,.5,.1))*vec3(.55,.85,1.45),.85*exp(-max(0.,r-.08)*7.))*(.75+.9*rings*exp(-r*5.));
 col=col*(1.-disc.a)+1.1*disc.rgb;
 col+=vec3(.16,.42,.95)*torus*(.05+.9*swirl*swirl+.45*rings*swirl)*.5;
 float wisps=exp(-abs(mist(vec3(p*13.,time*.05)+4.)-.5)*32.);
 col+=vec3(.42,.2,.86)*wisps*exp(-r*5.)*.38;
 // Two beams in space: for each view ray, its closest approach to the beam axis.
 vec3 eye=normalize(vec3(screen.x,screen.y+.087,1.)),from=26.*vec3(eventPos.x,eventPos.y+.087,1.);
 for(int i=0;i<2;i++){
  vec3 b=i==0?beam:-beam;
  float k=dot(eye,b),den=max(.0004,1.-k*k);
  float along=(k*dot(from,eye)-dot(from,b))/den;
  float reach=dot(from,eye)+along*k;
  if(along<0.||reach<0.){along=max(0.,along);reach=max(.01,dot(from+along*b,eye));}
  float miss=length(from+along*b-eye*reach),width=.13+.105*along;
  float grain=.62+.9*mist(vec3(along*.55-time*2.3,atan(p.y,p.x)*5.,float(i)*7.));
  float shaft=exp(-sq(miss/width))+.22*exp(-miss/width);
  col+=vec3(.42,.72,1.)*shaft*grain*2.3/(1.+.33*along)*min(3.2,inversesqrt(den))*smoothstep(0.,.45,along)*exp(-along*.028)*.62;
 }
 float facing=exp(9.*(dot(-normalize(from),-beam)-1.))+exp(9.*(dot(-normalize(from),beam)-1.));
 col+=vec3(.72,.87,1.)*(.000035/(d*d+.0000085)+.09*exp(-d*16.)+facing*(.55*exp(-d*5.)+vec3(.012,.022,.045)));
 return col;
}
vec3 crossing(vec2 screen){
 // Behind each passage waits the mirrored sky with red and blue exchanged.
 if(mirrored>.5)screen.x=-screen.x;
 vec3 col=1.25*stars(screen)+threads(screen,vec3(.62,.23,.065),vec3(.10,.10,.17));
 return mirrored>.5?col.bgr:col;
}
void main(){
 vec2 screen=(st-.5)*res/res.y;
 vec3 col=vec3(0.);
 if(fx[6]>.00001)col+=fx[6]*supernova(screen);
 if(fx[8]>.00001)col+=fx[8]*pulsar(screen);
 if(fx[9]>.00001)col+=fx[9]*crossing(screen);
 gl_FragColor=vec4(min(col*mix(1.,glowPower,.6)/max(.00001,eventSky),26.),eventSky);
}
