varying vec2 st;
uniform vec2 res;
uniform float eventSky,eclipseTrack;
uniform vec4 giantView;
uniform float time,yaw,zoom,pan,tilt,quietMode,cosmos[8],ages[8],worlds[7];
uniform sampler2D noise;
float rand9(vec2 q){return textureLod(noise,(q+.5)/512.,0.).r;}
float fractal(vec2 p){
 float s=0.,w=.52;
 for(int k=0;k<5;k++){s+=rand9(p)*w;p=mat2(1.63,-1.23,1.23,1.63)*p+13.;w*=.51;}
 return s;
}
mat2 rotation(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 orb(vec2 p,float r,vec3 tint,float axis){
 float d=length(p)/r;
 vec3 normal=vec3(p/r,sqrt(max(0.,1.-d*d)));
 return tint*(.036+max(0.,dot(normal,normalize(vec3(axis,.65,.25)))))*(.41+fractal(normal.xy*8.+normal.z));
}
vec3 field9(vec2 p){
 vec3 stars=vec3(.001,.002,.006);
 for(int j=0;j<3;j++){
  float a=float(j);vec2 q=p*(65.+81.*a)+vec2(yaw*4.,time*.034)*(1.+a);
  float seed=rand9(floor(q));
  vec2 u=fract(q)-.5-.54*(vec2(rand9(floor(q)+19.),rand9(floor(q)+29.))-.5);
  // Convolve the point with the pixel footprint. Preserve energy as it gets smaller.
  float pitch=(65.+81.*a)/res.y;
  float variance=.0016+.0011*a+.16*pitch*pitch;
  float lum=pow(smoothstep(.949,1.,seed),3.)*(.22+.78*rand9(floor(q)+11.));
  float core=.0038/variance*exp(-dot(u,u)/variance);
  stars+=mix(vec3(.43,.71,1.),vec3(1.,.69,.41),rand9(floor(q)+71.))*lum*(core+.024*exp(-dot(u,u)*25.));
 }
 return stars;
}
vec3 horizon9(vec2 q,float r,float t){
 vec2 p=q/r;float d=length(p),a=atan(p.y,p.x);
 vec2 warped=p*(1.-.86/max(.1,d*d));
 float h=length(warped*vec2(.55,3.8));
 float disc=exp(-abs(h-1.)*3.)*(.25+fractal(warped*9.+t));
 return vec3(1.,.39,.12)*smoothstep(.92,.98,d)*(disc*(1.4+.68*sin(a+t))+.94*exp(-abs(d-1.)*39.));
}
vec3 event9(int i,vec2 p,vec3 stars,float t){
 float d=length(p),a=atan(p.y,p.x),cycle=mod(t,60.);
 vec3 gold=vec3(1.,.37,.071),blue=vec3(.25,.62,1.);
 if(i==0){
  float sep=.23*(1.-smoothstep(3.,43.,cycle)+smoothstep(52.,60.,cycle));
  vec2 q=rotation(.12*cycle+.006*cycle*cycle)*vec2(sep,0.);
  float r=.101-.15*sep;
  vec2 u=p-q,v=p+q;
  u-=.003*v/max(.012,dot(v,v));v-=.003*u/max(.012,dot(u,u));
  return stars*smoothstep(r,r+.005,min(length(u),length(v)))+horizon9(u,r,t)+horizon9(v,r,-t)*vec3(.41,.73,1.);
 }
 if(i==1){
  vec2 q=rotation(t*.43)*p;
  float ring=abs(d-.18*abs(sin(atan(q.y,q.x)))-.033);
  float pulse=.68+.32*cos(t*2.7);
  return stars+blue*(exp(-d*19.)*2.+exp(-ring*173.)*pulse+exp(-abs(q.x)*201.-abs(q.y)*5.)*pulse);
 }
 if(i==2){
  float k=smoothstep(3.,29.,cycle)*(1.-smoothstep(49.,60.,cycle));
  vec2 q=rotation(-.34)*p;vec2 u=q+vec2(.27-.23*k,0.),v=q-vec2(.27-.22*k,0.);
  vec3 c=stars;
  if(length(u)<.149)c=orb(u,.149,blue,1.);
  if(length(v)<.111)c=orb(v,.111,gold,-1.);
  float impact=smoothstep(.57,.84,k);
  c+=gold*impact*(2.5*exp(-10.*d)+exp(-46.*abs(length(q*vec2(1.,3.))-.33))*fractal(q*110.+t));
  return c;
 }
 if(i==3||i==6){
  t=time;
  float r=.121,x=d/r,mu=sqrt(max(0.,1.-x*x));
  vec2 surface=vec2(atan(p.x/r,max(.001,mu)),asin(clamp(p.y/r,-1.,1.)));
  surface.x+=.018*t*(1.-.16*surface.y*surface.y);
  float grain=fractal(surface*9.+.025*t);
  float spots=fractal(surface*5.+.12*grain);
  float convection=.55+1.35*grain+.62*spots;
  float limb=.42+.58*mu;
  vec3 disc=mix(vec3(1.,.17,.022),vec3(1.,.56,.16),smoothstep(.22,.86,grain))*convection*limb;
  disc*=.34+.66*smoothstep(.14,.31,spots);
  // Streamers follow radial magnetic structures. Wrap angle on the unit circle.
  vec2 dir=p/max(.00001,d);
  float stream=fractal(dir*7.+vec2(.09*t,-.04*t)+.8*x);
  float outer=max(0.,x-1.);
  vec3 corona=gold*(.11+.83*stream*stream)*exp(-outer*(4.4-1.6*stream));
  corona+=vec3(1.,.6,.24)*.46*exp(-outer*39.);
  for(int j=0;j<3;j++){
   float b=float(j);
   vec2 arc=rotation(.74+2.18*b+.04*sin(.13*t+b))*p;
   float wobble=fractal(arc*128.+t*.08)-.5;
   float gap=abs(length((arc-vec2(r*.89,0.))*vec2(.81,1.3))-(.032+.014*sin(t*.09+3.*b))+.005*wobble);
   corona+=gold*exp(-gap*480.)*(.22+stream)*(.5+.5*sin(t*.12+b*2.7));
  }
  float aa=1.2/res.y;
  vec3 sun=mix(disc,stars+corona,smoothstep(r-aa,r+aa,d));
  if(i==6){
   float dx=eclipseTrack>=0.?mix(-.44,.44,smoothstep(0.,120.,eclipseTrack)):.26*sin(.069*ages[6]);
   if(eclipseTrack>=0.)dx-=(1.-smoothstep(0.,22.,eclipseTrack))*(res.x/res.y+.2);
   float moon=length(p-vec2(dx,.004));
   float edge=exp(-abs(.123-moon)*185.);
   vec3 night=vec3(.001,.002,.005)+blue*.047*edge;
   sun=mix(night,sun,smoothstep(.123-aa,.123+aa,moon))+gold*.12*edge*exp(-abs(d-r)*45.);
  }
  return sun;
 }
 if(i==4){
  vec2 q=rotation(.58+.06*sin(.21*t))*p;
  float burst=.17+.83*smoothstep(8.,12.,cycle)*(1.-smoothstep(20.,38.,cycle));
  float jet=exp(-abs(q.x)/(.004+.073*abs(q.y))-2.3*d);
  return stars+blue*burst*(jet*(.57+fractal(q*92.-t)*3.)+3.*exp(-36.*d))+gold*exp(-64.*abs(q.y)-10.*d);
 }
 if(i==5){
  vec2 q=p*3.1+vec2(time*.013,yaw*.2);q+=.41*vec2(fractal(q*2.),fractal(q*2.+41.));
  float first=10.,second=10.;
  for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){
   vec2 id=floor(q)+vec2(float(j),float(k));
   float r=length(id+vec2(rand9(id),rand9(id+51.))-q);
   second=min(second,max(first,r));first=min(first,r);
  }
  float f=fractal(q*5.);f*=smoothstep(.18,.7,fractal(q*.92+11.));
  return stars+mix(blue,gold,f)*(.15*exp(-abs(second-first)*43.)+1.7*exp(-first*21.))*f;
 }
 vec2 q=p-vec2(sin(t*.048)*.39,.064*cos(t*.048));
 float r=length(q);
 return (r<.178?orb(q,.178,blue,-1.)*.095:stars)+blue*.27*exp(-abs(.178-r)*141.)*max(0.,-q.x*6.);
}
void main(){
 vec2 uv=(st-.5)*res/res.y;
 vec2 p=(uv-vec2(.07*sin(yaw)+pan,.166*(1.-worlds[0])+.04*(tilt-.3)))/clamp(zoom,.56,1.44);
 vec3 c=vec3(0.),stars=field9(uv);
 if(eclipseTrack>=0.){
  float leave=smoothstep(109.,129.,eclipseTrack);
  p=mix(p,(uv-giantView.zw)/clamp(zoom,.56,1.44),leave)/(1.-.89*leave);
 }
 if(eclipseTrack>=0.&&eclipseTrack<20.){
  // Keep the occulting body opaque, even while the two solar programs overlap.
  c=event9(6,p,stars,ages[6]);
 }else{
  for(int i=0;i<8;i++)if(cosmos[i]>.0001)c+=event9(i,p,stars,ages[i])*cosmos[i];
 }
 // The later event pass covers eventSky of this pixel. Normalize only the uncovered part.
 float total=0.;
 for(int i=0;i<8;i++)total+=cosmos[i];
 gl_FragColor=vec4(c/max(total,.00001),clamp(total/max(.00001,1.-eventSky),0.,1.));
}
