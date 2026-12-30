// Phenomena in open space, drawn with the building blocks of the solar system: black sky, warm
// light from one side, displaced surfaces and dust in fine threads. One program per EVENT.
varying vec2 st;
uniform vec2 res;
uniform float eclipseTrack,share,time,yaw,zoom,pan,tilt,quietMode,ages[8],worlds[7];
uniform vec4 giantView;
uniform sampler2D noise;
uniform highp sampler3D turbulence;
uniform int tier;
//SPACE
//LIGHT
// Turns a field of noise away from the axes, or its cells would line up with the picture.
const mat3 ASKEW=mat3(.36,.48,-.80,-.80,.60,0.,.48,.64,.60);
const vec3 SUNLIGHT=vec3(1.55,1.20,.88);
vec3 space(vec2 p){
 vec2 q=p*1.15+vec2(.12*sin(yaw),0.);
 return heavens(q,q-vec2(.62,.30),1.15/res.y);
}
// A tilted disc is squeezed only along one of its axes.
float flat_(vec2 e,float k){return mix(1.,k,abs(e.y)/max(.001,length(e)));}
float loud(){return mix(1.,.35,quietMode);}
// Surface of a rocky body. frost 0 is rust, 1 is grey ice; molten opens glowing cracks.
vec3 rocky(vec3 N,vec3 q,vec3 L,vec3 l,float frost,float w,float molten,vec3 wound){
 float broad=fb(q*2.3+frost*9.,w*2.3),fine=fb(q*10.+broad*2.,w*10.);
 vec4 a=wrapped(2.,q,.95,w),b=wrapped(0.,q.zxy,.60,w)*.55;
 float grown=raised(q,a.yzw+b.yzw,l,.050);
 vec3 rust=mix(vec3(.30,.050,.0070),vec3(.62,.21,.055),smoothstep(.32,.68,fine));
 rust=mix(rust,vec3(.085,.020,.006),.80*smoothstep(.50,.62,broad+.16*(fine-.5)));
 vec3 ice=mix(vec3(.085,.105,.125),vec3(.46,.44,.41),smoothstep(.30,.68,.5*broad+.5*fine));
 ice=mix(ice,vec3(.16,.085,.045),.75*smoothstep(.52,.66,n(q*3.1+5.)+.2*(fine-.5)));
 vec3 c=mix(rust,ice,frost);
 float nl=dot(N,L),day=smoothstep(-.10,.40,nl)*(.20+.90*nl);
 c*=grown*SUNLIGHT*day+vec3(.004,.003,.003);
 if(molten>.001){
  vec4 crust=wrapped(7.,q.yzx,.85,w);
  float near=exp(-1.5*max(0.,1.-dot(N,wound))),gap=1.-smoothstep(.03,.05+.42*sat(molten*(.25+1.1*near)),crust.x);
  float sea=smoothstep(.62,1.25,molten*(.35+1.3*near)+.7*(fine-.5));
  float boil=.55+1.1*fine;
  c=mix(c,vec3(.50,.045,.003)*boil*boil,sat(.92*sea));
  c+=(vec3(2.6,.52,.035)*gap*(.5+boil)+vec3(3.2,1.05,.13)*pow(sat(sea*(boil-.30)),4.))*sat(molten*2.);
 }
 return c;
}
// A stone drifting in the light. k tells one from the other.
vec4 stone(vec2 u,float k,vec3 L,float px,float hot){
 float d=length(u);
 if(d>1.05)return vec4(0.);
 vec2 way=u/max(d,.001);
 float edge=.60+.40*n(vec3(way*1.4+k*3.1,k*7.3))+.10*(n(vec3(way*4.+k,k*2.))-.5);
 float a=smoothstep(0.,-px*1.5,d-edge);
 if(a<=0.)return vec4(0.);
 vec2 v=u/edge;vec3 N=vec3(v,sqrt(max(0.,1.-dot(v,v))));
 vec4 m=relief(4.,u*.17+k*.37,px*.17);
 N=normalize(N-vec3(m.yz*.16,0.));
 float light=sat(dot(N,L)),grit=n(vec3(u*7.,k*5.));
 vec3 c=mix(vec3(.17,.095,.052),vec3(.40,.27,.17),grit)*(SUNLIGHT*1.15*light*mix(.5,1.,m.w)+vec3(.022,.014,.010));
 c+=hot*vec3(3.,.62,.05)*(1.-smoothstep(.10,.55,m.x))*(.4+N.z);
 return vec4(c,a);
}
#if EVENT==3||EVENT==6
// The sun with its flames. Its edge lies at r, x and gap count in radii.
vec3 burning(vec2 p,float r,float px,vec3 behind){
 float t=time,d=length(p),x=d/r,mu=sqrt(max(0.,1.-x*x));vec2 u=p/max(d,.00001);
 vec3 N=vec3(p/r,mu);
 float edge=smoothstep(r+.7*px,r-.7*px,d);
 vec3 c=vec3(0.);
 if(edge>0.){vec3 q=normalize(N);q.yz=rot(.25)*q.yz;c=photosphere(q,mu,min(.5,px/r/max(.12,mu)),2.5*t)*edge;}
 if(edge>=1.)return c;
 float gap=max(0.,x-1.),high=gap*4.;
 // Everything outside is drawn on the circle, so no seam shows where the angle wraps.
 float lick=.6*n(vec3(u*12.,.10*t))+.4*n(vec3(u*31.,.21*t+7.)),ray=.6*n(vec3(u*5.+4.,.02*t))+.4*n(vec3(u*21.,.03*t+3.));
 vec3 glow=vec3(5.5,2.3,.40)*exp(-high*(7.-5.*lick))*(.35+lick);
 glow+=vec3(1.5,.32,.020)*exp(-high*1.9)*(.35+.6*ray)+vec3(1.,.20,.016)*.13*exp(-high*.55)*(.5+.6*ray);
 // Streamers follow the field out into space.
 float comb=pow(sat(1.35*(.5*n(vec3(u*7.,x*.35-.03*t))+.5*n(vec3(rot(.16*(n(vec3(u*3.,x*.9))-.5))*u*21.,x*.6-.05*t)))),7.);
 glow+=vec3(1.7,.62,.12)*comb*exp(-gap*3.6)*3.*smoothstep(0.,.25,gap)*smoothstep(.30,.75,n(vec3(u*2.2+3.,.01*t)));
 if(gap<1.6){
  // Tongues of fire bend and curl more the higher they rise.
  float turn=.42*min(gap,.9)*(n(vec3(u*4.+9.,gap*2.-.10*t))-.5)*2.+.20*min(gap,.9)*(n(vec3(u*11.+31.,gap*6.-.18*t))-.5)*2.;
  vec2 v=rot(turn)*u;
  float where=n(vec3(v*2.3+17.,.014*t)),reach=.05+.16*n(vec3(v*5.,.05*t))+1.15*pow(smoothstep(.50,.80,where),1.5);
  vec2 curl=vec2(n(vec3(v*13.,high*1.3-.25*t)),n(vec3(v*13.+43.,high*1.3-.25*t)))-.5;
  vec3 k=vec3(v*7.,high*.55-.16*t)+.9*vec3(curl,curl.x);
  float a1=ridge(k),a2=ridge(k*2.1+15.),a3=ridge(k*4.3+25.);
  float strands=.62*pow(a1,9.)+.66*pow(a2,7.)*(.25+a1)+.46*pow(a3,5.)*(.15+a1*a2);
  float body=smoothstep(.40,.72,n(k*.8+33.)),fall=sat(1.-gap/reach),fire=(strands*(.22+1.05*body)+.05*body)*fall;
  glow+=mix(vec3(1.3,.11,.002),vec3(4.2,1.35,.10),sat(1.7*fire*fall))*fire*2.6;
  // Arches of plasma that fall back to the surface.
  for(int j=0;j<4;j++){
   float b=float(j),at=1.1+1.63*b+.05*sin(.11*t+b),swell=.5+.5*sin(.09*t+2.4*b);
   vec2 f=rot(at)*p/r-vec2(.97,0.);float wide=.16+.07*sin(b*5.),tall=wide*(.9+.9*swell);
   f.x/=tall/wide;f+=.030*(vec2(n(vec3(f*21.,.2*t+b)),n(vec3(f*21.+9.,.2*t+b)))-.5);
   float arc=length(f)-wide,flow=n(vec3(rot(.5*t)*normalize(f+.0001)*4.,b*9.+arc*22.));
   float hair=exp(-abs(arc)*70.)+.7*exp(-abs(arc+.026)*95.)+.5*exp(-abs(arc-.022)*95.);
   glow+=vec3(3.6,1.05,.09)*hair*(.12+2.*flow*flow)*(.35+.65*swell);
  }
 }
 return mix(behind+glow,c,edge);
}
#endif
#if EVENT==5
#if defined(COARSE)||defined(WEB_PASS)
// The gas between the galaxies: its light in rgb, in a how many galaxies it holds. It is soft and
// costly, so it is worked out ahead at half resolution, with WEB_PASS.
vec4 webGas(vec2 p){
 // The largest structure there is. Threads run where two folded sheets of gas cross.
 vec3 ray=normalize(vec3(p,1.05)),sum=vec3(0.);
 ray.xz=rot(.25*sin(yaw)+.05*sin(time*.02))*ray.xz;
 int steps=tier==0?22:tier==1?32:44;
 float bright=0.;
 for(int i=0;i<44;i++){
  if(i>=steps)break;
  float s=(float(i)+.5)/float(steps),far=1.2+8.*s;
  vec3 v=ASKEW*(ray*far+vec3(3.,7.,time*.030));
  vec3 w=v+.45*(vec3(n(v*.8),n(v*.8+17.),n(v*.8+41.))-.5),z=ASKEW*w;
  float a=.66*n(w*1.05),b=.66*n(z*1.05+31.);
  // Most of space is empty: far from both sheets the finer layers cannot bring a thread back.
  if(abs(a-.33)+.85*abs(b-.33)>.34)continue;
  a+=.24*n(z*2.3+5.)+.10*n(w*5.3+9.);b+=.24*n(w*2.3+57.)+.10*n(z*5.3+71.);
  float gap=abs(a-.5)+.85*abs(b-.5);
  float thread=exp(-gap*70.),gas=exp(-gap*15.),crowd=smoothstep(.50,.72,n(w*.7+80.));
  float node=pow(thread,1.5)*crowd;
  vec3 tint=mix(vec3(.95,.36,.10),vec3(.42,.36,.78),smoothstep(.45,.66,n(w*.55+13.)));
  float fade=exp(-far*.17)*smoothstep(1.2,2.4,far)*30./float(steps);
  sum+=fade*(tint*(.010*gas*gas+.40*thread*(.38+1.0*crowd))+vec3(2.6,1.45,.62)*node*.42);
  bright+=fade*(gas*.10+thread*.5);
 }
 return vec4(sum,bright);
}
#endif
#ifdef COARSE
vec4 webAt(vec2 p){return webGas(p);}
#elif !defined(WEB_PASS)
//RESAMPLE
uniform sampler2D webFrame;
vec4 webAt(vec2 p){return resample(webFrame,st);}
#endif
#endif
#ifndef WEB_PASS
vec3 event9(vec2 p,vec3 sky,float t,float px){
 float d=length(p),cycle=mod(t,60.);
#if EVENT==0
 // Two holes in one plane of dust. Every ray is bent by both of them.
 float after=cycle-43.,S=7.6*pow(sat(1.-cycle/43.),.36),phase=.13*cycle+.0062*min(cycle,43.)*min(cycle,43.)+.3;
 vec3 one=vec3(S*cos(phase),0.,S*sin(phase)),two=-one;
 float raise=.26+.18*sin(tilt)+.03*sin(.05*time);
 // The merger shakes space itself for a moment.
 float quake=after>0.?exp(-.55*after)*loud():0.;
 p*=1.+.030*quake*sin(d*60.-after*17.)*exp(-sq((d-.16*after)*4.));
 vec2 w=rot(.17)*p*31.;
 vec3 F=vec3(0.,-sin(raise),cos(raise)),Up=vec3(0.,cos(raise),sin(raise));
 vec3 v=normalize(F*46.+vec3(1.,0.,0.)*w.x+Up*w.y),o=-F*46.+v*18.;
 vec3 col=vec3(0.);float tr=1.,taken=0.;int steps=tier==0?64:tier==1?92:124;
 for(int i=0;i<124;i++){
  if(i>=steps)break;
  vec3 a=o-one,b=o-two;float ra=length(a),rb=length(b),close=min(ra,rb);
  if(close<1.03){taken=1.;break;}
  if(o.z>30.&&v.z>0.)break;
  float h=clamp(.16*(close-.6),.05,3.);
  if(abs(o.y)<2.&&abs(v.y)>.0001)h=min(h,max(.10,abs(o.y/v.y)*1.02+.01));
  vec3 ka=cross(a,v),kb=cross(b,v);
  vec3 pull=-1.5*(dot(ka,ka)*a/(ra*ra*ra*ra*ra)+dot(kb,kb)*b/(rb*rb*rb*rb*rb));
  v=normalize(v+pull*h);vec3 next=o+v*h;
  if(o.y*next.y<0.){
   vec3 at=mix(o,next,o.y/(o.y-next.y));float foot=px*31.*mix(1.,1./max(.12,abs(v.y)),abs(at.z)/max(.1,length(at.xz)));
   float x=length(at-one),y=length(at-two),R=length(at.xz);
   vec4 s=vec4(0.);
   // Small hot discs around each hole, cut off where the other one takes over.
   float limit=max(3.2,S*.92);bool first=x<y;vec3 c=first?one:two;float q=min(x,y);
   if(q<limit*1.6&&S>1.){
    s=orbiting((at-c).xz,1.75,limit*1.5,time*1.15,foot);
    vec3 way=normalize(cross(vec3(0.,1.,0.),at-c));
    s.rgb*=2.4*pow(1.+.42*dot(way,v),3.)*(first?vec3(1.):vec3(1.,.90,.80));
   }
   // The wide disc they have cleared, with arms that feed them.
   float inner=max(2.0,S*1.45);
   if(R>inner*.8){
    vec4 g=orbiting(at.xz,inner,34.,time*.32,foot);
    float ang=atan(at.z,at.x)-phase,arm=pow(.5+.5*cos(2.*ang+5.*log(R/inner)),5.)*exp(-(R-inner)/9.);
    vec3 way=normalize(cross(vec3(0.,1.,0.),at));
    g.rgb*=(.42+2.8*arm)*(1.+.5*dot(way,v))*(after>0.?1.+4.*exp(-sq((R-9.*after)/2.4))*exp(-.12*after):1.);
    s=mix(s,g,smoothstep(inner*.8,inner*1.25,R));
   }
   col+=tr*s.rgb;tr*=1.-sat(s.a);
  }
  o=next;
 }
 vec3 far=vec3(0.);
 if(taken<.5){vec2 bent=vec2(v.x,dot(v,Up))/max(.2,dot(v,F))*46./31.;far=space(rot(-.17)*bent);}
 col+=tr*far;
 float torn=.35+1.3*n(vec3(p/max(d,.001)*5.,3.));
 col+=vec3(4.,1.9,.70)*quake*(.035/(.02+d)*exp(-7.*d)+.22*torn*exp(-sq((d-.16*after-.012*(torn-1.))/.007))+.05*torn*exp(-sq((d-.15*after)/.03)));
 return mix(sky,col,smoothstep(0.,1.6,cycle)*(1.-smoothstep(57.,60.,cycle)));
#elif EVENT==1
 // A star the size of a city. Threads of plasma show the lines of its field.
 const float R=.040;
 float beat=.70+.30*cos(t*2.7),quake=pow(.5+.5*sin(t*.37),24.)*loud();
 vec2 q=rot(t*.21+.6)*p;
 vec2 e=rot(-.24)*p;e.y*=3.3;
 vec4 g=orbiting(e,.17,1.25,.5*t,px*flat_(e,3.3));
 // The disc glows cold where the star shines on it.
 g.rgb=mix(g.rgb,dot(g.rgb,vec3(.4,.5,.1))*vec3(.62,.85,1.35),.75*exp(-3.2*max(0.,length(e)-.17)))*(1.+1.2*quake);
 vec3 c=sky*(1.-g.a)+g.rgb*1.3;
 vec3 field=vec3(0.);
 for(int k=0;k<6;k++){
  float b=float(k),lean=cos(b*.52+.26*sin(t*.11)+.12);
  vec2 f=vec2(q.x/(abs(lean)+.05),q.y);float r=length(f),s=sat(f.x*f.x/max(1e-6,r*r)),L=r/max(.004,s);
  float l=log(L/R)*4.2;
  float theta=asin(sqrt(s))*sign(q.y+1e-5);
  float flow=n(vec3(l*2.2,theta*3.-.9*t,b*11.)),hair=ridge(vec3(l*1.6,b*13.+q.x*.01,.06*t)),fine=ridge(vec3(l*4.6+3.,b*5.,.05*t));
  float line=pow(hair,14.)+.55*pow(fine,12.);
  float open=smoothstep(R,R*1.35,d)*exp(-d*5.6)*smoothstep(26.,4.,l*1.6);
  vec3 tint=mix(vec3(.50,.80,1.),vec3(.74,.40,1.),smoothstep(3.,8.,l));tint=mix(tint,vec3(1.,.52,.18),smoothstep(7.,11.,l));
  field+=tint*line*open*(.15+1.9*flow*flow)*(.6+.4*abs(lean));
 }
 c+=field*(1.05+.5*beat+2.*quake);
 // Two beams along the axis, frayed at their sides.
 float away=abs(q.y),wide=.0045+.045*away,x=q.x/wide;
 float grain=.35+1.5*pow(n(vec3(x*1.2,away*13.-t*2.2,3.+sign(q.y))),2.);
 c+=vec3(.55,.80,1.)*(exp(-x*x)+.25*exp(-abs(x)*.9))*grain*exp(-away*3.8)*smoothstep(R*.5,R*2.,away)*1.5*beat;
 float disc=smoothstep(R+px,R-px,d);
 if(disc>0.){
  float mu=sqrt(max(0.,1.-sq(d/R)));vec3 N=vec3(p/R,mu);N.xz=rot(t*.43)*N.xz;
  vec3 s=photosphere(N,mu,px/R/max(.2,mu),6.*t);float heat=dot(s,vec3(.3,.55,.15));
  c=mix(c,vec3(.50,.76,1.25)*(.7+1.6*heat)*(1.+1.5*quake),disc);
 }
 // Dust passing in front of the star.
 if(e.y<0.)c=c*(1.-.45*g.a)+g.rgb*.5;
 float gap=max(0.,d-R);
 return c+vec3(.42,.70,1.)*(1.5*exp(-gap*62.)+.20*exp(-gap*13.))*(beat+2.*quake)+vec3(.8,.9,1.)*quake*.05/(.01+d)*exp(-4.*d);
#elif EVENT==2
 // Two worlds fall towards each other, touch, and grow into one.
 float hit=cycle-19.,blend_=smoothstep(0.,2.,cycle)*(1.-smoothstep(56.5,60.,cycle));
 float A=.168,B=.118,reach=hit<0.?A+B-.012-.0145*hit+.0010*hit*hit*step(hit,0.)*.35:max(.075,A+B-.012-.030*hit);
 vec2 along=rot(-.34)*vec2(1.,.0),a=-along*reach*.36+vec2(0.,.006*sin(.4*t)),b=along*reach*.64;
 vec3 L=normalize(vec3(-.62,.50,.55));vec2 mid=mix(a,b,A/(A+B));
 float heat=hit>0.?(1.-exp(-hit*.55)):.0,cool=hit>0.?exp(-hit*.045):1.,tide=smoothstep(-9.,0.,hit)*.35;
 float age=max(0.,hit);
 vec3 c=sky;
 // Dust and glowing stones settle into a disc around the wound.
 vec2 e=rot(.34-.25)*(p-mix(mid,a,smoothstep(4.,22.,hit)));e.y*=3.1;
 vec4 g=vec4(0.);float grown=smoothstep(3.,24.,hit);
 if(grown>0.){g=orbiting(e,.215,.24+.62*grown,.9*t,px*flat_(e,3.1))*grown;g.rgb*=1.5*cool+.45;}
 bool front=e.y<0.;
 if(!front)c=c*(1.-g.a)+g.rgb;
 vec2 split=p-mid;float s=length(split),flash=hit>0.?exp(-hit*.42)*smoothstep(0.,.55,hit)*loud():0.;
 if(hit>0.){
  // The splash: a curtain of melt thrown out across the line of the fall.
  vec2 f=rot(.34)*split;float ang=atan(f.y,f.x);vec2 u=f/max(.001,s);
  float front_=.05+.42*(1.-exp(-hit*.16)),k=s/front_;
  u=rot(.9*(n(vec3(u*3.+5.,k*1.7))-.5)*k)*u;
  float jag=n(vec3(u*5.,3.)),arm=ridge(vec3(u*6.+.6*k,k*2.4-.22*hit)),hair=ridge(vec3(u*17.,k*4.1-.34*hit+9.)),lump=n(vec3(u*13.,k*6.-.3*hit));
  float curtain=smoothstep(1.1,.45,k+1.1*(jag-.5))*(.10+.90*sq(u.y))*smoothstep(.40,.66,n(vec3(u*2.6+11.,k*.9)))*smoothstep(.2,.55,lump+.2);
  float strands=pow(arm,8.)*.9+pow(hair,9.)*.8*(.25+arm);
  c+=mix(vec3(1.1,.12,.006),vec3(4.4,1.7,.26),sat(1.2-k+.4*strands))*curtain*(strands+.10*lump)*3.*exp(-hit*.11);
 }
 float ea=smoothstep(A+px,A-px,length(p-a)),eb=smoothstep(B+px,B-px,length(p-b)),melt=1.-smoothstep(5.,16.,hit);
 float turnA=.05*t,turnB=-.07*t+1.;
 vec3 wound=normalize(vec3(along*.92,.40)),wb=normalize(vec3(-along*.92,.40));
 if(eb>0.&&melt>0.){
  vec2 u=(p-b)/B;vec3 N=vec3(u,sqrt(max(0.,1.-dot(u,u)))),q=N,l=L;q.xz=rot(turnB)*q.xz;l.xz=rot(turnB)*l.xz;
  vec3 k=rocky(N,q,L,l,0.,px/B/max(.15,N.z),tide+1.25*heat*cool,wb);
  k+=vec3(.80,.40,.22)*pow(1.-N.z,3.)*.35*smoothstep(-.1,.7,dot(N,L));c=mix(c,k,eb*melt);
 }
 if(ea>0.){
  vec2 u=(p-a)/A;vec3 N=vec3(u,sqrt(max(0.,1.-dot(u,u)))),q=N,l=L;q.xz=rot(turnA)*q.xz;l.xz=rot(turnA)*l.xz;
  // The smaller world throws its shadow on the larger one.
  vec3 k=rocky(N,q,L,l,1.,px/A/max(.15,N.z),.55*tide+1.15*heat*cool,wound);
  k+=vec3(.42,.62,.85)*pow(1.-N.z,3.)*.32*smoothstep(-.1,.7,dot(N,L));
  float over=eb*melt*step(length(p-a)/A,1.)*smoothstep(-.01,.01,dot(p-mid,along));
  c=mix(c,k,ea*(1.-over));
 }
 float gapA=max(0.,length(p-a)-A);
 c+=vec3(.30,.44,.62)*.22*exp(-gapA*120.)*smoothstep(-.3,.8,dot(normalize(p-a),L.xy))*(1.-ea)*(1.-eb);
 if(front)c=c*(1.-g.a)+g.rgb;
 // Fragments keep glowing for a while.
 if(hit>-.2){
  int many=tier==0?14:30;
  for(int i=0;i<30;i++){
   if(i>=many)break;
   float k=float(i);vec4 h=dice(ivec2(i*7+3,i*13+5));float dir=6.2832*h.x,far=(.10+.50*h.y)*(1.-exp(-age*(.10+.10*h.z)));
   vec2 at=mid+rot(-.34)*vec2(cos(dir)*.75,sin(dir))*far;float r=.0035+.017*pow(h.w,3.);
   vec2 u=rot(k+t*(.2+.5*h.z))*(p-at)/r;
   if(dot(u,u)<1.1){vec3 l=L;l.xy=rot(k+t*(.2+.5*h.z))*l.xy;vec4 m=stone(u,k,l,px/r,exp(-age*.12)*(.4+h.y));c=mix(c,m.rgb,m.a*smoothstep(0.,.6,hit));}
  }
  vec2 q=split/(.35+.9*(1.-exp(-age*.10)));
  c+=(starfield(q*1.3+4.,46.,.20,1.1,px*2.2)+starfield(rot(.6)*q+2.,96.,.22,.6,px*2.))*vec3(1.3,.55,.16)*exp(-sq(length(q)*2.6))*exp(-age*.09)*smoothstep(0.,.8,hit)*2.;
 }
 c+=vec3(3.4,1.5,.45)*(flash*(.030/(.010+s)*exp(-3.*s))+.12*heat*cool*exp(-9.*s));
 return mix(sky,c,blend_);
#elif EVENT==3
 float r=mix(.140,.255,worlds[0]);
 return burning(p,r,px,sky*.8);
#elif EVENT==6
 float r=.121;t=ages[6];
 vec3 c=burning(p,r,px,sky*.8);
 float dx=eclipseTrack>=0.?mix(-.44,.44,smoothstep(0.,120.,eclipseTrack)):.26*sin(.069*t);
 if(eclipseTrack>=0.)dx-=(1.-smoothstep(0.,22.,eclipseTrack))*(res.x/res.y+.2);
 vec2 u=(p-vec2(dx,.004))/.123;float m=length(u),edge=smoothstep(1.+px/.123,1.-px/.123,m);
 if(edge>0.){
  // The night side in the light of the earth. Low sun touches the mountains at its edge.
  vec3 N=vec3(u,sqrt(max(0.,1.-dot(u,u))));float w=px/.123/max(.12,N.z);
  vec4 a=wrapped(2.,N,.80,w),b=wrapped(2.,N.zxy,.31,w)*.5;
  vec2 to=-(p-vec2(0.))/max(.02,d);vec3 L=normalize(vec3(-vec2(dx,.004)/max(.02,length(vec2(dx,.004)))*.9,-.55));
  float broad=fb(N*2.6,w*2.6);
  vec3 moon=mix(vec3(.030,.021,.016),vec3(.075,.056,.044),broad)*raised(N,a.yzw+b.yzw,normalize(vec3(.4,.6,.5)),.06)*(.10+.50*N.z);
  moon+=vec3(1.6,.62,.16)*pow(sat(dot(N,L)+.42),3.)*raised(N,a.yzw+b.yzw,L,.05)*.35;
  c=mix(c,moon,edge);
 }
 // Pearls of light in the valleys of the limb, while the two edges meet.
 float rim=exp(-abs(m-1.)*150.)*exp(-abs(d-r)*45.),pearl=pow(n(vec3(normalize(u+.0001)*17.,4.)),4.)*5.;
 return c+vec3(3.4,1.9,.8)*rim*pearl*.6;
#elif EVENT==4
 // A dying star drills two jets through its own shell.
 vec2 q=rot(.58+.06*sin(.21*t))*p;
 float burst=.17+.83*smoothstep(8.,12.,cycle)*(1.-smoothstep(20.,38.,cycle));burst*=mix(1.,.5,quietMode);
 vec3 c=sky;
 // Shell of thrown off gas in glowing threads.
 float lump=n(vec3(q*4.,2.)),shell=exp(-sq((d*(1.+.35*sq(q.y/max(.001,d)))-.30-.16*(lump-.5))/.085));
 vec3 k=vec3(q*7.,.05*t)+1.3*lump;float f=fb(k,px*7.),g=fb(k*1.6+9.+f,px*11.);
 float web=exp(-(abs(f-.5)+.7*abs(g-.5))*30.)*2.2+exp(-abs(f-.5)*34.)*.22;
 c+=mix(vec3(1.,.20,.035),vec3(1.,.55,.17),smoothstep(.40,.62,g))*web*shell*(.16+.55*burst);
 vec2 e=q;e.y*=3.6;
 vec4 h=orbiting(e,.030,.52,3.*t,px*flat_(e,3.6));
 c=c*(1.-h.a)+h.rgb*(1.+1.4*burst);
 float away=abs(q.y),wide=.0035+.075*pow(away,.86),x=q.x/wide,side=sign(q.y);
 float speed=away*7.-t*1.9,swirl=.7*sin(away*19.-t*2.4+side);
 float strand=ridge(vec3(x*.85+.35*swirl,speed*.55,side*5.)),hair=ridge(vec3(x*2.1-.5*swirl,speed,side*9.+3.));
 float knot=pow(n(vec3(x*.3,speed*1.3,side*3.)),2.);
 float beam=exp(-x*x*.75),sheath=exp(-sq((abs(x)-1.25)/.42));
 vec3 jet=vec3(.62,.82,1.15)*beam*(.10+1.5*knot+.9*pow(strand,7.)+.7*pow(hair,8.));
 jet+=vec3(1.25,.50,.14)*sheath*(.06+.7*pow(hair,6.)+.5*knot)+vec3(.30,.44,.90)*.10*exp(-abs(x)*.8);
 c+=jet*burst*2.3*exp(-1.9*away)*smoothstep(.004,.03,away);
 c+=vec3(.95,.93,1.)*burst*(.0009/(d*d+.00022)*exp(-6.*d)+.10*exp(-9.*d));
 return c;
#elif EVENT==5
 vec4 web=webAt(p);vec3 sum=web.rgb;float bright=web.a;
 vec2 q=p*1.15+.02*time*vec2(.05,0.);float pixel=1.15/res.y;
 // Every thread is made of galaxies.
 vec3 swarm=starfield(q,60.,.30*sat(bright),.9,pixel)+starfield(rot(.7)*q+3.,150.,.55*sat(bright),.45,pixel);
 if(tier>0)swarm+=starfield(rot(1.9)*q+7.,320.,.7*sat(bright),.26,pixel);
 return sky*.12+sum+swarm*vec3(1.25,.92,.62)*(.35+bright);
#else
 // A world without a sun. Its own warmth glows through the crust.
 float R=mix(.178,.225,worlds[0]);
 vec2 at=vec2(sin(t*.048)*.30,.050*cos(t*.048)),v=p-at;float r=length(v);
 vec3 L=normalize(vec3(-.80,.42,-.10)),c=sky;
 vec2 e=rot(-.30)*v;e.y*=4.1;
 vec4 g=orbiting(e,R*1.42,R*3.4,.20*t,px*flat_(e,4.1));
 // The planet hides the light of the band from part of its ring.
 vec2 lit2=rot(-.30)*(L.xy);lit2.y*=4.1;lit2=normalize(lit2);
 float along=dot(e,-lit2),off=length(e+lit2*along),dark=along>0.?mix(.10,1.,smoothstep(R*.8,R*1.15,off)):1.;
 g.rgb*=1.15*dark;
 if(e.y>0.)c=c*(1.-g.a)+g.rgb;
 float edge=smoothstep(R+px,R-px,r);
 if(edge>0.){
  vec2 u=v/R;vec3 N=vec3(u,sqrt(max(0.,1.-dot(u,u)))),q=N,l=L;q.xz=rot(.045*t)*q.xz;l.xz=rot(.045*t)*l.xz;
  float w=px/R/max(.12,N.z),nl=dot(N,L);
  vec3 k=rocky(N,q,L,l,.80,w,0.,N)*.75;
  // Weak light of the stars from the front, enough to read the relief.
  vec4 a=wrapped(2.,q,.95,w);vec3 soft=normalize(vec3(.35,.45,.80));vec3 sl=soft;sl.xz=rot(.045*t)*sl.xz;
  k+=vec3(.014,.0105,.0090)*raised(q,a.yzw,sl,.05)*(.3+.7*sat(dot(N,soft)));
  vec4 crust=wrapped(7.,q.zxy,1.25,w);float warm=smoothstep(.46,.66,n(q*2.1+3.)),gap=1.-smoothstep(.02,.16,crust.x);
  k+=(vec3(2.2,.46,.035)*gap+vec3(.20,.022,.001)*(1.-smoothstep(.0,.5,crust.x)))*warm*(.55+.45*sin(.4*t+9.*n(q*5.)))*smoothstep(.35,-.15,nl);
  k+=vec3(.62,.46,.34)*pow(1.-N.z,3.)*smoothstep(-.35,.7,nl)*.55;
  c=mix(c,k,edge);
 }
 float gap=max(0.,r-R);
 c+=vec3(.62,.46,.34)*(1.-edge)*smoothstep(-.2,.9,dot(v/max(r,.001),L.xy))*(.30*exp(-gap*130.)+.05*exp(-gap*26.));
 if(e.y<=0.)c=c*(1.-g.a)+g.rgb;
 // Loose stones travel with it.
 int many=tier==0?8:18;
 for(int i=0;i<18;i++){
  if(i>=many)break;
  float k=float(i);vec4 h=dice(ivec2(i*5+90,i*11+41));
  float a=6.2832*h.x+.05*t/(.6+h.y),far=R*(1.6+1.6*h.y);vec2 f=vec2(cos(a),sin(a)/4.1)*far;
  bool behind=sin(a)>0.;f=rot(.30)*f+at+vec2(0.,.012*(h.z-.5));float size=(.0028+.0125*pow(h.w,3.))*(1.-.25*sin(a));
  vec2 u=rot(k+.2*t)*(p-f)/size;
  if(dot(u,u)<1.1&&!(behind&&r<R)){vec3 l=L;l.z=.35;l.xy=rot(k+.2*t)*l.xy;vec4 m=stone(u,k+40.,normalize(l),px/size,0.);c=mix(c,m.rgb*.8,m.a);}
 }
 return c;
#endif
}
#endif
void main(){
 vec2 uv=(st-.5)*res/res.y;float size=clamp(zoom,.56,1.44);
 vec2 p=(uv-vec2(.07*sin(yaw)+pan,.166*(1.-worlds[0])+.04*(tilt-.3)))/size;
 if(eclipseTrack>=0.){
  float leave=smoothstep(109.,129.,eclipseTrack);
  p=mix(p,(uv-giantView.zw)/size,leave)/(1.-.89*leave);size*=1.-.89*leave;
 }
#ifdef WEB_PASS
 gl_FragColor=min(webGas(p),26.);
#else
 vec3 c=max(event9(p,space(uv),ages[EVENT],1./(res.y*size)),vec3(0.));
 // Faint light sinks towards black, as in the solar system.
 float l=dot(c,vec3(.3,.6,.1));
 gl_FragColor=vec4(min(c*l/(l+.0015),26.),share);
#endif
}
