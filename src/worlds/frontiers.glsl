// Additional landscapes in the same HDR space as shore and frozen.
uniform float cosmos[8];
uniform float quietMode;
#if SCAPE
// Bodies in the sky stand far away, so they are seen in parallel projection: x right, y up,
// z away from the camera. q is the place in the picture in units of their radius.
const vec3 SIDE=vec3(.70,.42,-.57);
vec3 ringed(vec2 q,vec3 bg,vec3 light,vec3 mean){
 vec3 axis=normalize(vec3(.27,.86,-.33));
 vec3 c=bg;float d=length(q),wide=1.6/(res.y*.2),z=1e3;
 float disc=1.-smoothstep(1.-wide,1.+wide,d);
 #define RING(r) (smoothstep(1.22,1.30,r)*(1.-smoothstep(2.24,2.30,r))*(1.-.86*smoothstep(.035,.02,abs(r-1.94)))*(.32+.68*smoothstep(1.46,1.56,r)))
 if(disc>0.){
  z=-sqrt(max(0.,1.-d*d));
  vec3 N=vec3(q,z);
  float lat=dot(N,axis),swirl=clouds(N*3.+vec3(.02*time,0.,0.));
  float bands=fb(vec2(3.+.5*N.x,31.*lat+1.8*swirl))*.62+.38*fb(vec2(9.,87.*lat+3.*swirl));
  vec3 gas=mix(vec3(.30,.155,.052),vec3(.78,.58,.33),smoothstep(.28,.62,bands));
  gas=mix(gas,vec3(.40,.36,.27),smoothstep(.66,.95,abs(lat)));
  float s=-lat/dot(SIDE,axis),shadow=1.;
  if(s>0.){float r=length(N+s*SIDE);shadow=1.-.80*RING(r)*(.55+.45*n(vec2(r*97.,5.)));}
  float day=dot(N,SIDE),face=-z;
  gas*=light*.80*smoothstep(-.10,.95,day)*shadow+.05*mean+.010;
  gas+=vec3(.95,.55,.24)*light*.16*pow(1.-face,3.)*sat(day+.25);
  c=mix(c,grade(shown(gas)),disc);
 }
 float along=-dot(q,axis.xy)/axis.z,r=length(vec3(q,along));
 if(along<z||disc<.5){
  float foot=wide*2.6,a=RING(r);
  float grain=.42*mix(.5,n(vec2(r*61.,3.)),1.-smoothstep(.3,1.,foot*61.))+.33*mix(.5,n(vec2(r*167.,7.)),1.-smoothstep(.3,1.,foot*167.))+.25*n(vec2(r*19.,11.));
  a*=.30+1.05*smoothstep(.25,.72,grain);
  vec3 P=vec3(q,along);float toward=dot(P,SIDE);
  float open=toward<0.?smoothstep(.93,1.03,length(P-toward*SIDE)):1.;
  vec3 dust=mix(vec3(.36,.24,.13),vec3(.86,.70,.48),grain)*(light*.60*open+.04*mean+.006);
  c=mix(c,grade(shown(dust)),sat(a)*.94);
 }
 return c;
}
// Broken stone with displaced surface. bite is a sphere that has been torn out of it.
float boulder(vec3 q,float seed,vec4 bite,float pixel){
 float r=max(.05,length(q));
 if(bite.w<=0.){
  // Splinters: a rough core cut by a few planes, worn by a finer map.
  float d=r-.98-.10*wrapped(4.,q/r+seed,2.6,pixel).x;
  for(int i=0;i<7;i++){
   float k=float(i)+seed*31.;
   vec3 m=normalize(vec3(n(vec2(k,3.)),n(vec2(k,17.)),n(vec2(k,29.)))-.5);
   d=max(d,dot(q,m)-.34-.42*n(vec2(k,41.)));
  }
  return d+.10*(.5-wrapped(3.,q+seed,2.1,pixel).x);
 }
 float d=r-.90-.15*wrapped(2.,q/r+seed,2.3,pixel).x,edge=bite.w-length(q-bite.xyz);
 if(edge>-.35)edge+=.30*(wrapped(4.,q+7.,1.7,pixel).x-.4);
 return max(d,edge);
}
vec4 stone9(vec2 q,float pixel,mat3 turn,float seed,vec4 bite,vec3 rock,vec3 light,vec3 mean){
 float d=length(q);
 if(d>1.06)return vec4(0.);
 float z=-sqrt(max(0.,1.12-d*d)),gap=0.,least=1.;bool hit=false;
 for(int i=0;i<44;i++){
  gap=boulder(vec3(q,z)*turn,seed,bite,pixel);
  least=min(least,gap);
  if(gap<.006){hit=true;break;}
  z+=max(.008,gap*.55);
  if(z>1.05)break;
 }
 if(!hit)return vec4(0.);
 vec3 P=vec3(q,z),o=P*turn;vec2 e=vec2(max(.012,pixel*1.5),0.);
 vec3 N=normalize(vec3(boulder(o+e.xyy,seed,bite,pixel),boulder(o+e.yxy,seed,bite,pixel),boulder(o+e.yyx,seed,bite,pixel))-boulder(o,seed,bite,pixel));
 vec4 grit=bite.w>0.?wrapped(2.,o+seed,1.1,pixel):wrapped(4.,o+seed,1.3,pixel);
 N=normalize(N-.050*(grit.yzw-dot(grit.yzw,N)*N));
 N=turn*N;
 // The part that faces the lamp must not lie behind the stone itself.
 float open=1.;
 for(int i=1;i<6;i++)open=min(open,.5+7.*boulder((P+SIDE*.085*float(i))*turn,seed,bite,pixel*4.)/float(i));
 vec3 albedo=rock*(.55+.9*grit.x),V=vec3(0.,0.,-1.);
 vec3 c=surrounded(N,V,albedo,.92,.04,.8,mean+.02,.4*mean+.004,mean)+mix(light,vec3(dot(light,vec3(.33))),.55)*1.1*sat(open)*lit(N,V,SIDE,albedo,.92,.04);
 if(bite.w>0.){
  // Inside the wound the body is still molten.
  float inner=smoothstep(.14,.04,length(o-bite.xyz)-bite.w)*smoothstep(1.,.62,length(o));
  float crack=smoothstep(.50,.18,grit.x)+.6*smoothstep(.62,.32,length(o));
  c+=vec3(4.2,.62,.055)*inner*crack*crack*(.8+.2*sin(time*.7+6.*o.y));
 }
 return vec4(grade(shown(c)),1.);
}
// Crystals: six-sided prisms with a pointed end, in clusters on a grid. The view ray visits
// the cells in order and is cut against the planes of each prism.
struct Gem{float enter,leave;vec3 face,back;float seed,up;};
void prism(vec3 o,vec3 d,vec2 id,float k,inout Gem best){
 float s=n(id+k*17.),h=(.30+2.9*pow(n(id+k*31.+5.),2.6))*(k<.5?1.:.55);
 float r=.075+.085*h;
 vec2 foot=(id+.5+.52*(vec2(n(id+k*11.+3.),n(id+k*13.+9.))-.5))*1.55;
 float side=beside(foot,.7).x;
 if(side<1.15+1.6*r)return;
 vec2 away=o.xz+d.xz*dot(foot-o.xz,d.xz)/dot(d.xz,d.xz)-foot;
 if(dot(away,away)>sq(r+.52*h))return;
 vec3 axis=normalize(vec3(n(id+k*7.+21.)-.5,1.05,n(id+k*5.+33.)-.5));
 vec3 u=normalize(cross(axis,vec3(0.,0.,1.))),w=cross(u,axis);
 vec3 p=o-vec3(foot.x,land(8,foot,.3).x-.12,foot.y);
 float enter=-1e4,leave=1e4,turn=s*6.28;vec3 face=vec3(0.),back=vec3(0.);
 for(int i=0;i<12;i++){
  float a=turn+1.0472*float(i%6),wide=r*(.74+.40*n(id+k+float(i%6)*3.7));
  vec3 m=u*cos(a)+w*sin(a);
  float dist=wide;
  // The tip leans to one side, as every face grows at its own pace.
  if(i>5){float steep=.50+.22*n(id+float(i)*5.1+k);m=normalize(m+axis*steep);dist=dot(m,axis*h);}
  float dn=dot(d,m),t=(dist-dot(p,m))/dn;
  if(dn<0.){if(t>enter){enter=t;face=m;}}else if(t<leave){leave=t;back=m;}
  if(enter>leave)return;
 }
 if(enter>.02&&enter<best.enter){best=Gem(enter,leave,face,back,s,dot(p+d*enter,axis)/h);}
}
vec4 crystals(vec3 o,vec3 ray,float limit,vec3 mean,vec3 air,vec3 ground){
 Gem best=Gem(limit,limit,vec3(0.,1.,0.),vec3(0.),0.,0.);
 vec2 cell=floor(o.xz/1.55),dir=sign(ray.xz),per=1.55/max(abs(ray.xz),vec2(1e-4));
 vec2 next=((cell+max(dir,0.))*1.55-o.xz)/(ray.xz+vec2(1e-5));
 int steps=tier==0?11:tier==1?16:22;
 for(int i=0;i<22;i++){
  if(i>=steps)break;
  prism(o,ray,cell,0.,best);prism(o,ray,cell,1.,best);
  float edge=min(next.x,next.y);
  if(best.enter<edge||edge>limit)break;
  if(next.x<next.y){next.x+=per.x;cell.x+=dir.x;}else{next.y+=per.y;cell.y+=dir.y;}
 }
 if(best.enter>=limit)return vec4(0.);
 float t=best.enter,pixel=1.1*t/res.y;
 vec3 v=o+ray*t,d=normalize(ray),V=-d,color,L=lampFor(8,color);
 // Growth lines run around the faces, chips break their edges.
 vec4 grown=wrapped(6.,v+best.seed*9.,2.3,pixel);
 vec3 N=normalize(best.face-.016*(grown.yzw-dot(grown.yzw,best.face)*best.face));
 if(dot(N,V)<.02)N=normalize(best.face);
 // Light enters, crosses the body and leaves through the back face.
 vec3 inside=refract(d,N,.64),out_=refract(inside,-normalize(best.back-.03*grown.yzw),1.5);
 bool caught=dot(out_,out_)<.1;
 if(caught)out_=reflect(inside,-best.back);
 float thick=(best.leave-best.enter)*length(ray);
 vec3 behind=out_.y<-.02?mix(ground,air,.5):heaven(out_,mean);
 if(caught)behind=mix(behind,mean*vec3(.35,.8,1.),.5);
 behind=mix(behind,dot(behind,vec3(.33))*vec3(.55,.95,1.25),.55);
 vec3 body=exp(-thick*vec3(2.3,.62,.30)*1.5);
 float veil=clouds(v*5.+inside*thick*2.2+best.seed*40.),milk=smoothstep(.46,.66,veil)*(1.-.75*sat(best.up));
 vec3 c=behind*body*.92;
 vec3 above=mean*1.1+air*.6;
 c=mix(c,vec3(.10,.44,.72)*(above+.30*color*(.25+.75*sat(dot(-L,-d)*.5+.5))),.62*milk);
 float spine=exp(-34.*abs(dot(cross(best.face,best.back),v)*.0+veil-.5));
 c+=vec3(.10,.42,.52)*spine*.12*(above+color*.4);
 float open=shade(8,v,L,t);
 c+=color*open*min(lit(N,V,L,vec3(.015,.04,.05),.20,.045),vec3(.55));
 c+=1.5*novaLight*lit(N,V,normalize(vec3(eventPos.x*1.4,.62,.8)),vec3(.02,.05,.06),.18,.045);
 float fresnel=.045+.955*five(1.-sat(dot(N,V)));
 vec3 mirror=reflect(d,N);
 c=mix(c,mirror.y<-.05?mix(ground,air,.4):heaven(mirror,mean),fresnel);
 // A faint light of their own rises from the root.
 c+=vec3(.008,.30,.52)*(.95*exp(-3.4*sat(best.up))+.10*spine)*(.7+.3*sin(time*.5+best.seed*30.));
 return vec4(mix(c,air,1.-exp(-density(8)*t-.0012*t*t)),t);
}
// Storm on Neptune: a funnel in a deck of clouds, displaced by maps laid around its axis.
// The flow slides inward along a logarithmic spiral, so it never winds up and has no seam.
float funnel(float d){return -.46*exp(-d*d*3.6)-.26*exp(-d*1.2);}
vec2 storm(vec2 v,float pixel){
 float d=max(.02,length(v)),a=atan(v.y,v.x)/6.283185,l=log(d),near=pixel/d;
 float broad=relief(1.,vec2(2.*l+5.*a+.020*time,a*2.+l*.4+.050*time),near*.9).x;
 float mid=relief(0.,vec2(1.1*l+3.*a+.035*time,a*4.+.090*time),near*.9).x;
 float torn=relief(3.,vec2(3.1*l+7.*a+.05*time,a*7.+.12*time),near*1.6).x;
 float rough=smoothstep(.05,.55,d);
 // The eye itself is calm.
 float mass=mix(.42,.60*broad+.40*mid+.14*torn,smoothstep(.10,.42,d));
 return vec2(funnel(d)+(.06+.22*rough)*min(1.,.5+d*.35)*mass,mass);
}
#endif
vec3 front9(int i,vec2 p,vec3 bg){
 float t0=time,drift=.035*t0+.56*yaw;
 vec2 view=groundView(i+7,p);
 p.x+=.12*sin(yaw)+pan;
 p.y+=.08*(tilt-.25);
 vec3 light=vec3(1.)+min(novaLight,vec3(4.));
#if !SCAPE
 if(i==7){
  // Integrate a moving volume along the sight line.
  // Dark dust in front of glowing gas. Young stars light their surroundings from within.
  vec3 ray=normalize(vec3(p,.86)),sum=vec3(0.);
  // The middle stays open for whatever appears in the sky.
  float trans=1.,away=dot(p-vec2(.05,.10),p-vec2(.05,.10)),clear=.190*exp(-2.1*away),calm=1.-.985*exp(-7.*away*away-1.2*away);
  int steps=tier==0?12:tier==1?20:28;
  for(int j=0;j<32;j++){
   if(j>=steps||trans<.02)break;
   float far=2.2+(float(j)+.5)*15./float(steps);
   vec3 at=ray*far,q=at*.66+vec3(1.3*yaw,.4,time*.04);
   vec3 bend=vec3(soft(q*1.1),soft(q*1.1+17.),soft(q*1.1+38.))-.5;q+=1.3*bend;
   float big=soft(q*.8+5.),mid=soft(q*1.9),small=soft(q*4.1+9.),fine=.6*soft(q*8.7+3.)+.4*soft(q*18.1+7.);
   float g=.47*big+.28*mid+.16*small+.09*fine-clear,body=smoothstep(.486,.560+.0045*far,g)*calm;
   float a=1.-exp(-body*46./float(steps));
   if(a<.004)continue;
   // Three clusters of young stars in the depth of the cloud. The side facing them glows.
   vec3 to1=vec3(-2.6,1.5,9.)-at,to2=vec3(4.6,2.4,12.)-at,to3=vec3(1.2,-2.6,7.)-at;
   float d1=length(to1),d2=length(to2),d3=length(to3);
   float g1=2.4*exp(-d1*.42),g2=2.6*exp(-d2*.36),g3=1.5*exp(-d3*.60);
   vec3 to=normalize(g1*to1/d1+g2*to2/d2+g3*to3/d3+.0001);
   float ahead=.47*soft((q+.34*to)*.8+5.)+.28*soft((q+.34*to)*1.9)+.16*small+.09*fine-clear;
   float open=sat(.42+9.*(g-ahead)),edge=1.-smoothstep(.49,.585,g),fold=exp(-(abs(mid-.5)+.8*abs(small-.5))*16.);
   vec3 tint=mix(vec3(.92,.66,.40),vec3(.62,.38,.22),smoothstep(.42,.62,soft(q*.8+40.)));
   tint=mix(tint,vec3(.34,.52,.55),.70*smoothstep(.56,.72,soft(q*.7+63.)));
   vec3 shine=(g1+g2+g3)*vec3(1.10,.80,.50)*open*(.45+1.1*fine)*(.16+.9*edge+.7*fold);
   sum+=trans*a*(tint*(.012+.10*edge*open+.16*fold*open)+tint*shine*1.35+shine*.10);
   trans*=1.-a;
  }
  // Around each cluster its smaller stars, half hidden by the dust.
  vec2 g0=p*34.,id=floor(g0),w0=fract(g0)-.5-.6*(vec2(n(id+3.),n(id+31.))-.5);
  float crowd=exp(-9.*length(p-vec2(-2.6,1.5)/9.*.86))+exp(-8.*length(p-vec2(4.6,2.4)/12.*.86))+.8*exp(-10.*length(p-vec2(1.2,-2.6)/7.*.86));
  float size0=n(id+61.);
  sum+=mix(vec3(1.,.66,.36),vec3(.92,.94,1.),n(id+17.))*step(1.-.75*crowd,n(id))*(.25+1.6*pow(size0,6.))*exp(-dot(w0,w0)*mix(620.,240.,size0))*(.25+.75*trans);
  // The brightest of the young stars.
  vec2 suns[3];suns[0]=vec2(-2.6,1.5)/9.*.86;suns[1]=vec2(4.6,2.4)/12.*.86;suns[2]=vec2(1.2,-2.6)/7.*.86;
  for(int j=0;j<3;j++){
   float d=length(p-suns[j]),k=j==2?.6:1.;
   sum+=k*vec3(1.,.80,.56)*(.000016/(d*d+.0000030)+.10*exp(-d*26.))*(.45+.55*trans);
  }
  cover=.35*(1.-trans);return bg*(.12+1.05*trans)+sum*sqrt(light);
 }
 if(i==6){
  float d=length(p-vec2(.21,.08));
  cover=0.;return .52*bg+vec3(1.,.65,.35)*(.06*exp(-42.*d)+exp(-1200.*d));
 }
#endif
#if SCAPE==11
  vec3 mean=meanSky(),ray=vec3(p.x,p.y-.22,1.);
  vec2 eye=vec2(.05,2.25);
  vec3 blue=vec3(.020,.15,.42),air=blue*(.28+1.2*dot(mean,vec3(.33)))+.35*novaLight*vec3(.2,.5,.9);
  vec3 col=bg+grade(shown(air)*exp(-abs(ray.y)*16.));
  if(ray.y<-.002){
   float t=.55/-ray.y;bool hit=false;
   float pixel=4.*t/res.y*min(6.,.5+.15/-ray.y);
   int steps=tier==0?24:tier==1?40:60;float before=t;
   for(int j=0;j<60;j++){
    if(j>=steps)break;
    float y=1.+ray.y*t;
    float gap=y-storm(ray.xz*t-eye,pixel).x;
    if(gap<.004){hit=true;break;}
    before=t;t+=max(.005*t,gap/(-ray.y+.9)*.62);
   }
   for(int j=0;j<5;j++){
    float mid=(before+t)*.5;
    if(1.+ray.y*mid<storm(ray.xz*mid-eye,pixel).x+.004)t=mid;else before=mid;
   }
   vec2 at=ray.xz*t-eye;float d=length(at),e=max(.012,pixel*1.4);
   vec2 h=storm(at,pixel);
   vec3 N=normalize(vec3(h.x-storm(at+vec2(e,0.),pixel).x,e,h.x-storm(at+vec2(0.,e),pixel).x)),V=-normalize(ray),color;
   vec3 L=lampFor(11,color);
   float low=sat(-funnel(d)/.68),open=exp(-2.3*low*low)*(.45+.75*h.y);
   // Clouds let light through at their edges, so the shading wraps around.
   float wrap=sat((dot(N,L)+.6)/1.6);
   vec3 deck=mix(vec3(.010,.075,.26),vec3(.12,.42,.74),smoothstep(.35,.85,h.y));
   deck=mix(deck,vec3(.72,.86,.95),smoothstep(.80,1.02,h.y)*.85);
   float reach=smoothstep(.05,.75,d);
   vec3 c=deck*(color*vec3(.75,.85,1.)*wrap*wrap*.72*open*reach+(mean+blue*.55+.03)*(.30+.70*N.y)*open);
   c+=color*.10*pow(sat(dot(-V,L)),6.)*h.y*open;
   c+=1.3*novaLight*deck*(.2+sat(dot(N,normalize(vec3(eventPos.x*1.4,.62,.8)))))*open;
   // Lightning deep inside the funnel lights the walls from below.
   float flash=pow(max(0.,sin(1.7*t0+2.*sin(t0*.31))),26.)*(1.-quietMode);
   vec2 spot=vec2(.32*sin(t0*.7),.30*cos(t0*.53));
   c+=vec3(.42,.66,1.)*flash*(1.1*exp(-5.5*length(at-spot))+.16*exp(-1.4*d))*(.25+h.y);
   c+=vec3(.75,.88,1.)*flash*4.*exp(-70.*abs(h.y-.52-.12*sin(d*31.)))*smoothstep(.62,.15,d);
   c=mix(c,air,1.-exp(-.055*t-.0016*t*t));
   cover=1.;
   col=mix(grade(shown(c)),col,smoothstep(-.020,-.002,ray.y));
  }
  return col;
#elif SCAPE==12
  vec3 c=shore(12,p,bg);
  if(p.y<-.08&&cover<1.){
   vec2 q=vec2(p.x*3.,1.)/max(.05,-p.y)*3.;
   float bloom=fb(q+vec2(.11*t0,.18*t0));
   c+=vec3(.01,.84,.69)*smoothstep(.51,.8,bloom)*(.5+.5*sin(32.*bloom+t0))*smoothstep(.08,.27,-p.y);
  }
  return c;
#elif SCAPE
 // Everything else stands on solid ground.
 const int id=SCAPE;
 vec3 eye=groundEye(id),ray=groundRay(id,view),mean=meanSky(),air=airlight(id,view,mean),color,L=lampFor(id,color);
 vec3 c=bg+grade(shown(air)*exp(-abs(view.y)*(i==3?22.:7.)))*(i==3?.4:.8);
#if SCAPE==7
 c=ringed((p-vec2(-.34,.19))/.155,c,color,mean);
#elif SCAPE==9
  for(int j=0;j<2;j++){
   float k=float(j),d=length(p-vec2(.33+.092*k,.13+.055*k)),size=.020-.008*k;
   vec3 sun=mix(vec3(1.,.72,.44),vec3(1.,.52,.27),k)*(1.-k*cosmos[3]);
   c+=grade(sun*(2.6*(1.-smoothstep(size-.0015,size+.0015,d))+.42*exp(-21.*d)+.16*exp(-6.*d)));
  }
#elif SCAPE==10
  // A moon that was torn apart. Its pieces drift away from the wound.
  vec2 q=(p-vec2(-.42,.205))/.185;
  c+=grade(shown(vec3(.9,.16,.02)*.35*exp(-5.*length(q-vec2(.62,-.08)))));
  if(dot(q,q)<1.15){
   mat3 turn=mat3(1.);turn[0].xz=turned(.10*sin(time*.05))[0];turn[2].xz=turned(.10*sin(time*.05))[1];
   vec4 m=stone9(q,1.3/(res.y*.185),turn,.31,vec4(.80,-.12,-.42,.62),vec3(.20,.19,.185),color+.35,mean);
   c=mix(c,m.rgb,m.a);
  }
  for(int j=0;j<15;j++){
   float k=float(j),far=n(vec2(k,47.)),out_=pow(n(vec2(k,36.)),1.4);
   vec2 at=vec2(-.30+.95*out_,.185-.10*out_+(.05+.24*out_)*(n(vec2(k,61.))-.5)*2.);
   at+=.010*vec2(sin(time*.05+k*2.),cos(time*.043+k*3.));
   float r=(.010+.050*pow(n(vec2(k,83.)),3.))*(.7+.9*out_);
   vec2 w=(p-at)/r;
   if(dot(w,w)<1.1){
    float a=k*1.9+time*(.05+.10*far),b=k*.7+time*.04;
    mat3 turn=mat3(cos(a),0.,-sin(a),0.,1.,0.,sin(a),0.,cos(a))*mat3(1.,0.,0.,0.,cos(b),sin(b),0.,-sin(b),cos(b));
    vec4 m=stone9(w,1.3/(res.y*r),turn,k*.37,vec4(0.),vec3(.21,.19,.18),color+.35,mean);
    c=mix(c,m.rgb,m.a);
   }
  }
#endif
 cover=0.;
 float t,water=i==0&&ray.y<0.?eye.y/-ray.y:1e5;
 bool hit=strike(id,eye,ray,water,t);
 vec3 soil=vec3(0.);
 if(hit){cover=1.;soil=landColor(id,eye+t*ray,t,ray,mean,air);}
 else if(ray.y<0.&&i!=0){cover=1.;t=44.;soil=air;}
 float far=smoothstep(-.016,.0,ray.y);
#if SCAPE==8
  vec3 dark=vec3(.02,.05,.065)*(mean+air);
  vec4 gem=crystals(eye,ray,hit||ray.y<0.?t:30.,mean,air,dark);
  if(gem.a>0.){cover=1.;return grade(shown(gem.rgb));}
#endif
 // Far away the ground dissolves in the air in front of the sky.
 if(cover>0.){
  if(t>43.){cover=1.-far;return mix(grade(shown(soil)),c,far);}
  return grade(shown(soil));
 }
#if SCAPE==7
 if(ray.y<0.){
  // A lake of methane: thin, slow ripples over a dark bed.
  cover=.9;t=water;
  vec3 v=eye+t*ray,V=-normalize(ray);
  float pixel=1.1*t/res.y,foot=1.5*t*t/res.y;
  vec4 a=laid(5.,v.xz+vec2(.05,.03)*t0,3.3,.5,.010,foot),b=laid(1.,v.xz-vec2(.02,.05)*t0,2.1,1.9,.018,foot);
  vec3 N=normalize(vec3(-a.y-b.y,1.,-a.z-b.z)),mirror=reflect(-V,N);
  float f=.028+.972*five(1.-sat(dot(N,V)));
  vec2 seen=vec2(mirror.x,mirror.y)/max(.05,mirror.z);
  // The planet and the hills are mirrored, too.
  vec3 above=raw(ringed((seen+vec2(p.x-view.x,p.y-view.y)-vec2(-.34,.19))/.155,shown(heaven(mirror,mean)),color,mean));
  float high=crest(7,.10*N.x),hills=smoothstep(.007,-.007,seen.y/length(vec2(seen.x,1.))-high);
  above=mix(above,mix(vec3(.10,.050,.018)*(mean+.3*color),air,.6),hills);
  float shallow=smoothstep(-.12,0.,land(7,v.xz,pixel).x);
  vec3 bed=mix(vec3(.010,.0055,.0025),vec3(.085,.045,.018),shallow)*(color*.8+mean+air);
  vec3 lake=mix(bed,above,f)+color*lit(N,V,L,vec3(0.),.13,.028)*shade(7,v,L,t);
  return grade(shown(mix(lake,air,1.-exp(-density(7)*t-.0012*t*t))));
 }
#endif
 return c;
#endif
 return bg;
}
