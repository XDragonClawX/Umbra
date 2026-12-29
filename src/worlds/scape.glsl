// Light and materials of the grounds. Everything in here is linear light; shown() turns it
// into the display values of the landscapes.
uniform vec3 lampDir,lampColor;
uniform ivec2 traced;
vec3 raw(vec3 c){return pow(max(c,vec3(0.)),vec3(1./.47));}
// The sky without its stars, for everything that takes on its colour as a whole.
uniform sampler2D softSky;
vec3 veiled(vec2 uv){return raw(textureLod(softSky,clamp(uv,.01,.99),0.).rgb);}
#ifdef SKYLINE
uniform highp sampler2D skyline,skyline2;
#endif
vec3 shown(vec3 c){return pow(max(c,vec3(0.)),vec3(.47));}
// First hit of a ray with the ground.
bool strike(int id,vec3 ro,vec3 ray,float limit,out float t){
 float prev=.05;bool hit=false;t=.05;
#ifdef SKYLINE
 int slot=traced.x==id?0:traced.y==id?1:2;
 if(slot<2){
  // The steepest line of sight up to each depth only grows, so the first hit can be bisected.
  #define ROW(j) (slot==0?texelFetch(skyline,ivec2(column,j),0).r:texelFetch(skyline2,ivec2(column,j),0).r)
  ivec2 size=textureSize(skyline,0);
  int column=clamp(int(st.x*float(size.x)),0,size.x-1),low=-1,high=size.y-1;
  if(ROW(high)<ray.y)return false;
  for(int j=0;j<9;j++){
   if(high-low<2)break;
   int mid=(low+high)/2;
   if(ROW(mid)>=ray.y)high=mid;else low=mid;
  }
  t=groundDepth(float(high),float(size.y));prev=groundDepth(float(max(low,0)),float(size.y));
  hit=true;
 }else
#endif
 for(int i=0;i<96;i++){
  vec3 at=ro+ray*t;
  float gap=at.y-land(id,at.xz,t*.004).x;
  if(gap<.003){hit=true;break;}
  if(t>44.||t>limit||ray.y>0.&&at.y>6.)break;
  prev=t;t+=max(.025+t*.024,gap*.33);
 }
 if(!hit||prev>limit)return false;
 for(int j=0;j<7;j++){
  float mid=(prev+t)*.5;vec3 at=ro+mid*ray;
  if(at.y<land(id,at.xz,mid*.0015).x+.003)t=mid;else prev=mid;
 }
 return t<limit;
}
// Highest elevation of the ground seen in a direction, for reflections in water.
float crest(int id,float x){
#ifdef SKYLINE
 int slot=traced.x==id?0:traced.y==id?1:2;
 if(slot<2){
  ivec2 size=textureSize(skyline,0);
  ivec2 at=ivec2(clamp(int((st.x+x)*float(size.x)),0,size.x-1),size.y-1);
  return slot==0?texelFetch(skyline,at,0).r:texelFetch(skyline2,at,0).r;
 }
#endif
 return -1.;
}
// Soft shadow toward a light: the closest miss along the ray sets the penumbra.
float shade(int id,vec3 v,vec3 L,float t){
 float open=1.,s=.03+.012*t;
 int steps=tier==0?8:14;
 float grow=tier==0?1.75:1.42;
 for(int i=0;i<14;i++){
  if(i>=steps)break;
  vec3 q=v+L*s;
  float gap=q.y-land(id,q.xz,.012*s+.002*t).x;
  open=min(open,.10+11.*gap/s);
  if(open<0.||q.y>5.5)break;
  s*=grow;
 }
 return smoothstep(0.,1.,sat(open));
}
// The sky seen in a direction. Behind the camera it is only known on average.
vec3 heaven(vec3 d,vec3 mean){
 if(d.z<.08)return mean;
 vec2 uv=.5+vec2(d.x,d.y-.087)/d.z*vec2(res.y/res.x,1.);
 vec2 off=abs(uv-.5);
 return mix(raw(sky(uv)),mean,smoothstep(.40,.58,max(off.x,off.y)));
}
vec3 meanSky(){
 vec3 sum=vec3(0.);
 for(int i=0;i<6;i++)sum+=veiled(vec2(.12+.15*float(i),i%2==0?.88:.66));
 return sum/6.;
}
struct Matter{vec3 albedo;float rough,f0,wet;vec3 glow;};
Matter matter(int id,vec3 v,vec4 g,vec3 N,float t,float pixel){
 Matter m=Matter(vec3(.2),.85,.04,0.,vec3(0.));
 float flat_=N.y,patchy=fbFine(v.xz*1.7+4.,pixel*1.7),grain=fbFine(v.xz*23.,pixel*23.);
#if SCAPE==4
  float rock=sat(fx[1]+fx[5]);
  float snow=smoothstep(.60,.80,flat_+.22*(patchy-.5)+.10*(grain-.5));
  vec3 stone=mix(vec3(.030,.040,.055),vec3(.085,.10,.125),grain);
  vec3 blue=mix(vec3(.045,.17,.29),vec3(.16,.36,.50),patchy);
  float bare=smoothstep(.52,.36,flat_+.3*(patchy-.5));
  m.albedo=mix(mix(blue,stone,bare),vec3(.74,.82,.90),snow);
  m.rough=mix(mix(.30,.75,bare),.62,snow);
  vec3 cliff=mix(vec3(.055,.034,.027),vec3(.21,.13,.09),grain)*(.6+.8*patchy);
  m.albedo=mix(m.albedo,cliff,rock);m.rough=mix(m.rough,.82,rock);
#elif SCAPE==9
  float dark=smoothstep(.93,.70,flat_);
  vec3 sand=mix(vec3(.40,.115,.036),vec3(.62,.225,.080),patchy*.65+grain*.45);
  float stone=smoothstep(1.9,2.7,v.y)*smoothstep(.93,.72,flat_);
  sand*=.86+.28*sin(v.y*21.+3.*patchy)*stone;
  m.albedo=mix(sand,sand*vec3(.55,.42,.40),dark*.55);m.rough=.88;
  // Fresh sand slides down the lee side, brighter and smoother.
  m.albedo*=1.+.22*smoothstep(.0,.35,g.z);
#elif SCAPE==10
  m.albedo=mix(vec3(.085,.082,.088),vec3(.24,.225,.215),sat(.62*patchy+.6*grain))*(.75+.45*smoothstep(.5,.95,flat_));
  m.rough=.94;
  // Lava at the bottom of the fissures, and its light on the walls around.
  float deep=smoothstep(.24,.0,laid(7.,v.xz,27.,.5,1.,pixel).x),near=smoothstep(.42,.12,laid(7.,v.xz,27.,.5,1.,.55).x);
  float pulse=.75+.25*sin(time*.6+9.*patchy),crust=smoothstep(.30,.62,fbFine(v.xz*9.+vec2(.05*time,0.),pixel*9.));
  m.glow=vec3(4.4,.72,.06)*deep*pulse*(.25+2.4*crust)+vec3(1.,.17,.02)*near*pulse*m.albedo*1.6;
#elif SCAPE==8
  m.albedo=mix(vec3(.018,.040,.058),vec3(.075,.14,.17),grain)*(.6+.8*patchy);
  m.rough=mix(.28,.6,grain);m.f0=.05;
  m.glow=vec3(.006,.10,.14)*pow(patchy,3.)*1.3;
#elif SCAPE==7
  m.albedo=mix(vec3(.16,.080,.030),vec3(.42,.235,.095),sat(.6*patchy+.55*grain));
  m.albedo=mix(m.albedo,vec3(.62,.46,.27),.45*smoothstep(.95,.995,flat_)*patchy);
  m.rough=.86;m.wet=smoothstep(.10,.0,v.y);
#else
  float snow=smoothstep(1.15,1.9,v.y+1.3*(patchy-.5))*smoothstep(.62,.82,flat_);
  m.albedo=mix(mix(vec3(.050,.052,.055),vec3(.15,.14,.13),grain),vec3(.055,.070,.045),.6*smoothstep(.80,.93,flat_));
  m.albedo=mix(m.albedo,vec3(.70,.76,.82),snow);
  m.rough=.86;m.wet=smoothstep(.10,.0,v.y);
#endif
 // Wet ground is darker and shines.
 m.albedo*=mix(1.,.38,m.wet);m.rough=mix(m.rough,.22,m.wet);
 return m;
}
// Air between the ground and the camera: tinted, and lit by the sky just above the horizon.
vec3 airlight(int id,vec2 view,vec3 mean){
 vec3 tint=id==4?vec3(.085,.21,.42):id==7?vec3(.60,.25,.060):id==9?vec3(.55,.155,.045):id==8?vec3(.035,.115,.17):id==10?vec3(.030,.028,.034):vec3(.10,.15,.24);
 float night=1.-.52*fx[6]-.72*fx[8]-.35*fx[9]-.45*(fx[10]+fx[11]);
 vec3 near=vec3(0.);
 for(int i=-2;i<=2;i++)near+=veiled(vec2(st.x+.045*float(i),st.y-view.y+.05+.012*float(i&1)));
 return tint*((id==4?.42:.16)*night+.55*dot(mean,vec3(.33))+.30*novaLight)+min(near*.2,vec3(1.2))*(id==10?.10:id==4?.16:.34);
}
float density(int id){return id==4?.050:id==7?.085:id==9?.050:id==8?.060:id==10?.012:.036;}
vec3 lampFor(int id,out vec3 color){
 color=lampColor;
 // Titan and the dunes keep a sun of their own.
 if(id==9){color=vec3(5.2,2.75,1.35)*groundLight;return normalize(vec3(.50,.36,1.));}
 if(id==4)color*=mix(vec3(.40,.50,.66),vec3(1.),sat(fx[1]+fx[5]));
 if(id==10)color=mix(color,vec3(dot(color,vec3(.33))),.6);
 if(id==7){color=lampColor*.55+vec3(1.25,.72,.31);return normalize(vec3(.62,.50,.42));}
 return lampDir;
}
vec3 landColor(int id,vec3 v,float t,vec3 ray,vec3 mean,vec3 air){
 float pixel=1.1*t/res.y;
 vec4 g=land(id,v.xz,pixel);
 // Grain right in front of the camera comes from the same maps, laid out much finer.
 float close=1.-smoothstep(2.5,9.,t);
 if(close>0.){
  float layer=id==4?6.:id==9?5.:id==8?4.:id==10?2.:id==7?7.:4.;
  vec4 fine=laid(layer,v.xz,id==9?.55:.62,2.3,id==9?.0045:.016,pixel);
  g.yz+=close*fine.yz;g.w*=mix(1.,fine.w,close);
 }
 vec3 N=normalize(vec3(-g.y,1.,-g.z)),V=-normalize(ray),color;
 vec3 L=lampFor(id,color);
 Matter m=matter(id,v,g,N,t,pixel);
 vec3 above=mix(mean,vec3(dot(mean,vec3(.33))),.35)*1.15+air*.55+.012,below=m.albedo*above*.5;
 vec3 mirrored=heaven(reflect(-V,N),mean);
 vec3 c=surrounded(N,V,m.albedo,m.rough,m.f0,g.w,above,below,mix(mirrored,above,m.rough));
 if(dot(N,L)>0.)c+=color*shade(id,v,L,t)*mix(1.,g.w,.35)*lit(N,V,L,m.albedo,m.rough,m.f0);
 // Fine-grained ground scatters some light through its edges when it stands before the lamp.
 float thin=id==4?.16:id==9?.07:0.;
 c+=thin*color*m.albedo*pow(sat(dot(-V,L)),3.)*g.w;
 if(dot(novaLight,vec3(1.))>.004){
  vec3 to=normalize(vec3(eventPos.x*1.4,.62,.8));
  float open=tier==0?1.:shade(id,v,to,t);
  c+=1.5*novaLight*(open*lit(N,V,to,m.albedo,m.rough,m.f0)+.10*m.albedo*g.w);
 }
 if(fx[8]>.001){
  // Where the turning beam of the pulsar meets the ground.
  vec3 far=26.*vec3(eventPos.x,eventPos.y+.087,1.),aim=beam;
  if(id==4){mat2 r=turned(.10*sin(time*.1));far.xz=r*far.xz;aim.xz=r*aim.xz;}
  vec3 to=normalize(far-ray*t);
  float spot=exp(15.*(dot(to,aim)-1.))+exp(15.*(-dot(to,aim)-1.));
  vec3 up=normalize(to+vec3(0.,.45,0.));
  float open=tier==2&&spot>.02?shade(id,v,up,t):1.;
  c+=fx[8]*glowPower*groundLight*vec3(.42,.72,1.)*(.03*m.albedo*g.w+spot*4.2*open*lit(N,V,up,m.albedo,m.rough,m.f0));
  air+=fx[8]*vec3(.015,.035,.08)*spot;
 }
 c+=m.glow;
 return mix(c,air,1.-exp(-density(id)*t-.0012*t*t));
}
