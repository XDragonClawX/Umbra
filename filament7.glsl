uniform float time,streamClock,streamWidth,branching,flowNoise,glowPower,powerScale,yaw,skyHeight,fx[6],travelSign;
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
 if(effect==1){
  float channel=floor(id*7.)-3.;
  offset=.048*radius*dir*(1.25-.77*s);
  offset.x+=.036*channel*branching*(1.-.6*s)+.084*s+sway;
  col=mix(vec3(1.,.28,.19),vec3(1.,.87,.59),phase);
 }else if(effect==2){
  float a=angle+u*u*5.8+t*.56;
  if(phase>.27){
   a=floor(id*4.)*1.571+.24*id+9.4*u*u-t*.75;
   radius=streamWidth*(.68+.19*hue);
  }
  signal=2.65;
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
  signal=(.42+.5*sq(sin(3.8*a)))*2.1;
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
 #ifdef MOTES
 float drift=sin(phase*512.+t*.73);
 offset.x+=(effect==2?.09:.042)*drift*(.4+phase)*flowNoise;
 z+=.084*sin(id*77.+t*.32);
 y+=.016*flutter;
 #endif
 // Perspective dolly through the strands, then a vertical tracking shot.
 float depth=1.+z-ascent.x;
 vec2 p=vec2(x+offset.x-ascent.x*(x+.076*fx[1]+.018*sin(time*.15)),y-ascent.y);
 p/=max(.018,depth);
 vec2 ndc=2.*p*vec2(res.y/res.x,1.);
 float visible=fx[effect]*smoothstep(.014,.081,depth)*(1.-ascent.z);
 float envelope=smoothstep(.0,.08,u)*(1.-smoothstep(.78,1.,u));
 if(effect==5)envelope=smoothstep(0.,.04,u)*(1.-smoothstep(.9,1.,u));
 if(effect==4)envelope=smoothstep(.0,.09,u)*(1.-smoothstep(.1,1.,u));
 float wave=exp(-sq((pulse-.52)*10.));
 along=u;
 #ifdef MOTES
 gl_PointSize=clamp((.9+3.6*pow(hue,5.))*res.y/570./max(.09,depth),1.2,12.);
 radiance=col*visible*envelope*glowPower*(.16+1.84*pow(phase,6.))*(.3+wave)*powerScale;
 #else
 float thickness=(.55+.45*phase)*max(1.,res.y/860.);
 ndc.x+=position.x*thickness/res.x/max(depth,.18);
 radiance=col*visible*envelope*glowPower*signal*powerScale*(.28+wave*1.73+.3*sq(sin(id*413.)))*(.57+.43*flutter*flutter);
 #endif
 gl_Position=vec4(ndc,0.,1.);
 if(visible<.00001)gl_Position=vec4(3.,3.,1.,1.);
}
