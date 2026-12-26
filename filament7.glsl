uniform float time,streamClock,streamWidth,branching,flowNoise,glowPower,powerScale,yaw,skyHeight,fx[12],travelSign;
uniform float zoom,tilt,bank,pan,lift,galaxyTilt,worlds[6];
//ORBIT
uniform vec2 res,beacon;
uniform vec4 ascent;
uniform int effect;
attribute vec4 seeds;
varying vec3 radiance;
varying float along;
float hash(float n){return fract(sin(n*43.53+6.84)*4375.21);}
float sq(float a){return a*a;}
vec2 forkPath(float u,float id){
 float r=max(0.,(u-.26)*1.36);
 float node=0.;
 vec2 tree=vec2(0.);
 for(int j=0;j<6;j++){
  float i=float(j);
  node=2.*node+mod(floor(id/exp2(5.-i)),2.);
  float start=.112*i;
  float theta=6.28318*hash(node+i*193.);
  vec2 dir=vec2(cos(theta),sin(theta));
  if(j==0)dir.x=node<.5?-1.:1.;
  tree+=dir*max(0.,r-start)*(.215-.024*i);
 }
 return tree;
}
// A point on the galactic disc, relative to its core. Tilt, size and winding match galaxy7.glsl.
vec2 armPoint(float r,float rim,float exit){
 float a=exit-2.55*log((r+.14)/(rim+.14));
 float tip=galaxyTilt*.017453+.19*bank+.055*sin(yaw);
 float incline=mix(.245+.12*abs(sin(tilt)),.82,ascent.z);
 vec2 p=vec2(cos(a),sin(a)*incline)*r*(.47+.086*zoom)*(1.+ascent.x*1.1-.27*ascent.z);
 return vec2(cos(tip)*p.x-sin(tip)*p.y,sin(tip)*p.x+cos(tip)*p.y);
}
// Celestial Falls leaves the core along a spiral arm, reaches the rim and drops from there.
// Without a landscape to land on, the stream falls out of the picture.
vec3 fallPath(float u,float space,float sway){
 float id=seeds.x,hue=seeds.z,channel=floor(id*7.)-3.;
 float near=max(.05,1.-ascent.x),base=mix(-.128,-.8,space),lip=mix(.6,.72,space);
 float rim=.43+.09*(hue-.5)*streamWidth;
 float exit=-1.+.115*channel*branching+.15*(seeds.y-.5)*streamWidth;
 if(u>lip){
  float g=(u-lip)/(1.-lip);
  return vec3(beacon+near*armPoint(mix(rim,.02,g),rim,exit),0.);
 }
 float s=1.-u/lip,s2=s*s,s3=s2*s;
 vec2 start=armPoint(rim,rim,exit);
 vec2 leave=(start-armPoint(rim-.01,rim,exit))*100.*(rim-.02)*lip/(1.-lip);
 start=beacon+near*start;leave*=near;
 // A long drop needs a wide bend at the rim.
 leave*=max(1.,.6*(start.y-base)/max(length(leave),1e-4));
 vec2 end=vec2(beacon.x+(.034+.02*space)*channel*branching,base);
 vec2 arrive=vec2(-.2,-1.15*(start.y-base));
 vec2 p=(2.*s3-3.*s2+1.)*start+(s3-2.*s2+s)*leave+(3.*s2-2.*s3)*end+(s3-s2)*arrive;
 float angle=id*6.283+time*.068+yaw*.22;
 vec2 spread=.048*sqrt(hue)*streamWidth*(.48*smoothstep(0.,.5,s)+.77*s3)*vec2(cos(angle),sin(angle));
 // The camera dollies through the middle of the falls.
 p.x+=spread.x+sway*(1.+space)*smoothstep(0.,.4,s)+(.24*(1.-near)-.06*channel*branching)*s*(1.-s);
 return vec3(p,spread.y);
}
// Star Eater: strands leave the star, spread along the orbit and settle into the disc.
vec3 tidalPath(float u){
 float swing=seeds.x*6.283+7.*u+streamClock*.35;
 float spread=sqrt(seeds.z)*streamWidth*(.07+1.75*(1.-u)*smoothstep(0.,.3,1.-u))*(.55+.45*u+.3*branching*(1.-u));
 return orbitPoint(u,spread*vec2(cos(swing),.42*sin(swing))+flowNoise*.05*vec2(sin(u*31.+time),cos(u*23.-time)*.5)*(1.-u));
}
void main(){
 float id=seeds.x,phase=seeds.y,hue=seeds.z,group=seeds.w;
 float t=streamClock;
 float speed=.20+.105*hue;
 #ifdef MOTES
 float u=fract(phase-t*speed*travelSign);
 #else
 float u=position.y;
 #endif
 float pulse=fract(u+t*(.22+.017*floor(group*5.))*travelSign+.23*group);
 float flutter=sin(6.*u+time*.37+id*6.28);
 float sway=flowNoise*(.011*sin(time*.45+7.*u)+.007*flutter+.004*sin(18.*u-1.4*t+group*6.28));
 float s=sin(3.14159*u);
 float radius=sqrt(hue)*streamWidth;
 float angle=id*6.283+time*.068+yaw*.22;
 vec2 dir=vec2(cos(angle),sin(angle));
 vec2 offset=vec2(0.);
 vec3 col=vec3(1.,.48+.38*hue,.24+.35*phase);
 float base=-.128;
 float top=beacon.y;
 float x=beacon.x;
 float signal=1.;
 float space=smoothstep(.35,1.,worlds[0]+worlds[2]+worlds[5]);
 if(effect==1){
  col=mix(vec3(1.,.28,.19),vec3(1.,.87,.59),phase);
 }else if(effect==2){
  float a=angle+u*u*5.8+t*.56;
  if(phase>.27){
   a=floor(id*4.)*1.571+.24*id+9.4*u*u-t*.75;
   a+=.34*(fract(id*613.)-.5);
   radius=streamWidth*(.50+.44*hue);
  }
  // Strands on the near side of the spiral shine, those behind fall back.
  signal=2.9*(.28+1.05*sq(.5-.5*sin(a)));
  float r=(.026+.33*pow(1.-u,1.8))*radius;
  offset=r*vec2(cos(a),sin(a))+sway*vec2(1.,.36);
  offset.x+=branching*.048*s*sin(floor(id*4.)+5.*u+t*.6);
  col=mix(vec3(1.,.17,.036),vec3(1.,.81,.32),u);
 }else if(effect==3){
  float channel=floor(id*5.)-2.;
  offset=dir*.038*radius*(.54+.7*u);
  offset.x+=channel*.115*branching*(1.-.64*u)+.04*s+sway*.8;
  col=mix(vec3(.033,.58,1.),vec3(.35,1.,.83),phase);
 }else if(effect==4){
  float ribbon=floor(hue*3.);
  float a=id*9.+time*.22+1.9*ribbon;
  offset.x=(id-.5)*1.55*streamWidth+.065*sin(a+u*1.95)+.025*flowNoise*sin(2.4*a+u*4.);
  offset.y=.21*cos(a)+.11*ribbon;
  base+=.086+.043*sin(a*1.7)+.032*sin(a*3.1)*branching;
  top+=.24+.09*sin(a);
  col=mix(vec3(.012,1.,.64),vec3(.38,.115,1.),smoothstep(.08,.88,u+.29*sin(a)));
  signal=(.42+.5*sq(sin(3.8*a)))*1.1;
 }else if(effect==7){
  col=mix(vec3(1.,.40,.10),vec3(.12,.44,1.),smoothstep(.12,.66,u+.4*(phase-.5)));
  signal=tide.z*(.05+1.9*pow(hash(id*7.+hue),9.))*(1.+1.1*(1.-u));
 }else{
  float a=angle+u*12.+.31*time;
  offset=vec2(cos(a),sin(a))*(.005+.006*hue)*streamWidth;
  offset+=forkPath((u-.24)*1.316,floor(group*64.))*branching*streamWidth*vec2(1.34,.42);
  offset+=forkPath(1.-u*2.22,floor(group*64.))*.86*branching;
  offset.x+=.38*sway+.009*sin(9.*u);
  signal=.37+1.38*pow(.5+.5*sin(u*22.+t*3.*travelSign),9.);
  base=-.158;
  col=mix(vec3(1.,.46,.096),vec3(.35,1.,.68),smoothstep(.32,.93,u+phase*.21));
 }
 float z=offset.y;
 float y=mix(base,top,u);
 if(effect==1){
  vec3 at=fallPath(u,space,sway);
  offset.x=at.x-x;y=at.y;z=at.z;
 }
 #ifdef MOTES
 float drift=sin(phase*512.+t*.73);
 offset.x+=(effect==2?.09:.042)*drift*(.4+phase)*flowNoise;
 z+=.084*sin(id*77.+t*.32);
 y+=.016*flutter;
 #endif
 // Perspective dolly through the strands, then a vertical tracking shot.
 float depth=1.+z-ascent.x;
 vec2 dolly=vec2(ascent.x*(x+.076*fx[1]+.018*sin(time*.15)),ascent.y);
 vec2 p=(vec2(x+offset.x,y)-dolly)/max(.018,depth);
 vec2 ndc=2.*p*vec2(res.y/res.x,1.);
 float visible=fx[effect]*smoothstep(.014,.081,depth)*(1.-ascent.z);
 float envelope=smoothstep(.0,.08,u)*(1.-smoothstep(.78,1.,u));
 // The core's own glow covers the start of the falls.
 if(effect==1)envelope=smoothstep(.0,.08,u)*(1.-smoothstep(.86,1.,u))*mix(1.,.6,smoothstep(.5,.85,u));
 if(effect==7)envelope=smoothstep(1.-tide.x,1.08-tide.x,u)*(1.-smoothstep(tide.y-.12,tide.y,u))*smoothstep(0.,.16,u)*(.45+.55*u);
 if(effect==5)envelope=smoothstep(0.,.04,u)*(1.-smoothstep(.9,1.,u));
 if(effect==4)envelope=smoothstep(.0,.09,u)*(1.-smoothstep(.1,1.,u));
 vec2 heading=vec2(0.);
 if(effect==7){
  float step=u<.99?.006:-.006,scale=viewScale(res);
  vec2 here=holeView(tidalPath(u));
  heading=(holeView(tidalPath(u+step))-here)*sign(step);
  ndc=2.*here*scale/res;depth=1.;
  visible=fx[7]*(1.-smoothstep(0.,.04,invDistance));
  // Fades with the envelope: hidden vertices must stay in place, or they drag lines across the view.
  envelope*=unshadowed(tidalPath(u));
 }
 float wave=exp(-sq((pulse-.52)*10.));
 along=u;
 #ifdef MOTES
 gl_PointSize=clamp((.9+3.6*pow(hue,5.))*res.y/570./max(.09,depth),1.2,12.);
 radiance=col*visible*envelope*glowPower*(.16+1.84*pow(phase,6.))*(.3+wave)*powerScale;
 #else
 float thickness=(.55+.45*phase)*max(1.,res.y/860.);
 vec2 side=vec2(1.,0.);
 if(effect==7)side=vec2(heading.y,-heading.x)/max(length(heading),1e-6);
 if(effect==1){
  // These strands also run sideways, so widen them across their own direction.
  float step=u<.99?.006:-.006;
  vec3 next=fallPath(u+step,space,sway);
  heading=((next.xy-dolly)/max(.018,1.+next.z-ascent.x)-p)*sign(step);
  side=vec2(heading.y,-heading.x)/max(length(heading),1e-6);
 }
 ndc+=side*position.x*thickness/res/max(depth,.18);
 radiance=col*visible*envelope*glowPower*signal*powerScale*(.28+wave*1.73+.3*sq(sin(id*413.)))*(.57+.43*flutter*flutter);
 #endif
 gl_Position=vec4(ndc,0.,1.);
 if(visible<.00001)gl_Position=vec4(3.,3.,1.,1.);
}
