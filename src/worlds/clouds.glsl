// Sea of Clouds: a planet close below the camera, covered with towering clouds. The black hole, or
// whatever stands in the sky instead, is the only lamp. Used three times: to bake the cloud shapes
// once, to march the clouds at reduced size, and as part of the landscapes for the edge of the planet.
//BAKE
varying vec2 st;
uniform float slice;
vec3 hash3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);}
// Rounded cells. Everything repeats after a whole number of them.
float puffs(vec3 p,float cells){
 p*=cells;vec3 id=floor(p),f=fract(p);float near=1.;
 for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){
  vec3 o=vec3(x,y,z),d=o+hash3(mod(id+o,cells)+cells)-f;near=min(near,dot(d,d));
 }
 return 1.-sqrt(near);
}
float swell(vec3 p,float cells){
 p*=cells;vec3 id=floor(p),f=fract(p),u=f*f*f*(f*(f*6.-15.)+10.);float sum=0.;
 for(int i=0;i<8;i++){vec3 o=vec3(i&1,(i>>1)&1,i>>2),g=hash3(mod(id+o,cells)+7.*cells)*2.-1.,w=mix(1.-u,u,o);sum+=w.x*w.y*w.z*dot(g,f-o);}
 return .5+.75*sum;
}
void main(){
 vec3 p=vec3(st,slice);
 float body=.62*puffs(p,4.)+.25*puffs(p,9.)+.13*puffs(p,18.);
 float broad=.55*swell(p,3.)+.28*swell(p,6.)+.17*swell(p,12.);
 float fine=.55*puffs(p,7.)+.29*puffs(p,15.)+.16*puffs(p,30.);
 gl_FragColor=vec4(body,broad,fine,1.);
}
//SHARED
// cloudEye: place above the planet, cloudView: pivot on screen, roll, drop of the edge below the pivot.
uniform vec3 cloudEye;
uniform vec4 cloudView;
const float planetSize=150.,cloudTop=1.25;
// Looks along st. x: how far the view passes above the edge of the planet, in the plane of the screen.
vec3 cloudRay(vec2 q){
 float dip=sqrt(2.*(cloudEye.y-.25)/planetSize),c=cos(dip),s=sin(dip);
 vec3 d=normalize(vec3(q.x,q.y+cloudView.w,1.18));
 return vec3(d.x,c*d.y-s*d.z,s*d.y+c*d.z);
}
float aboveEdge(vec3 d){return d.y+sqrt(2.*(cloudEye.y-.25)/planetSize)*.9915;}
vec2 cloudScreen(vec2 st,vec2 res){
 vec2 p=(st-.5)*res/res.y-cloudView.xy;float a=cloudView.z;
 return mat2(cos(a),-sin(a),sin(a),cos(a))*p;
}
//PASS
varying vec2 st;
// Each frame samples slightly different places, the next pass gathers them.
uniform vec4 cloudJitter;
uniform highp sampler3D cloudShape;
uniform vec2 res;
uniform vec3 cloudSun,cloudLight,cloudGlow;
uniform float time;
uniform int tier;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
// Broad banks with gaps between them. Far away the towers sink into an even deck.
float bank(vec2 q,float far){
 float b=textureLod(cloudShape,vec3(q*.031,.21),0.).g*.62+textureLod(cloudShape,vec3(q.yx*.083+.3,.64),0.).g*.38;
 return smoothstep(.385,.565,b)*(1.-.82*smoothstep(6.,17.,far));
}
float altitude(vec3 p){return p.y+dot(p.xz-cloudEye.xz,p.xz-cloudEye.xz)/(2.*planetSize);}
// How deep a place lies inside a cloud, below zero outside.
float depthIn(vec3 p,float tall,float h){
 float top=mix(.13,1.,tall)+.24*tall*tall*smoothstep(.43,.64,textureLod(cloudShape,vec3(p.xz*.19,.39),0.).g),v=h/top;
 float body=textureLod(cloudShape,p*vec3(.36,.42,.36)+vec3(0.,.0,time*.0012),0.).r;
 // Little crumbs beside the banks are left out.
 return body-.40-.50*v*v+.27*tall-.10*(1.-smoothstep(0.,.12,h))-.10*smoothstep(.0,.25,tall)*(1.-smoothstep(.25,.6,tall));
}
float carve(vec3 p,float d,float far){
 float fine=textureLod(cloudShape,p*1.13+vec3(time*.002,.3,0.),0.).b;
 d-=mix(.30*sq(1.-fine)+.05*(1.-fine),.10,smoothstep(6.,16.,far));
 if(far<5.&&tier>0)d-=.075*(1.-textureLod(cloudShape,p*3.7+.4,0.).b)*(1.-smoothstep(2.,5.,far));
 return d;
}
float shade(vec3 p,vec3 L,float far){
 // Every tier looks equally far towards the lamp, only in finer steps.
 float sum=0.,s=tier==0?.129:tier==1?.06:.0433,grow=tier==2?1.5:2.;
 int count=tier==0?3:tier==1?4:6;
 for(int i=0;i<6;i++){
  if(i>=count)break;
  vec3 q=p+L*s*1.4;float h=altitude(q)/cloudTop;
  if(h>1.)break;
  float d=depthIn(q,bank(q.xz,far),h);
  // The nearest folds cast their own small shadows.
  if(i<2&&d>0.)d=carve(q,d,far)+.02;
  sum+=s*sat(8.*d);s*=grow;
 }
 return sum;
}
void main(){
 vec2 q=cloudScreen(st+cloudJitter.xy,res);
 vec3 ray=cloudRay(q);
 // Just above the edge the deck continues, so that enlarging the picture finds no gap there.
 float over=aboveEdge(ray);
 if(over>.02){gl_FragColor=vec4(0.,0.,0.,.25);return;}
 ray.y-=max(0.,over+.0006);ray=normalize(ray);
 vec3 L=normalize(vec3(cloudRay(cloudSun.xy)));L.y=max(L.y,0.)+cloudSun.z;L=normalize(L);
 float toward=dot(ray,L);
 // The shell between the tops and the ground.
 float flat_=dot(ray.xz,ray.xz)/(2.*planetSize),b=ray.y;
 float dt=b*b-4.*flat_*(cloudEye.y-cloudTop),dg=b*b-4.*flat_*cloudEye.y;
 float t=(-b-sqrt(max(dt,0.)))/(2.*flat_),end=dg>0.?(-b-sqrt(dg))/(2.*flat_):-b/(2.*flat_);
 float ground=end;
 vec3 eye=cloudEye,col=vec3(0.);float through=1.,reach=0.;
 float grain=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.005837)))+cloudJitter.z);
 float quality=tier==0?2.:tier==1?1.35:.9;
 int most=tier==0?48:tier==1?84:128;
 float phase=.34+.60*pow(sat(.5+.5*toward),4.)+1.7*pow(sat(toward),16.);
 vec3 haze=cloudGlow;
 bool inside=false;
 float stride=.045*t*quality;t+=stride*grain;
 for(int i=0;i<128;i++){
  if(i>=most||t>end||through<.02)break;
  stride=max(.03,.030*t)*quality;
  vec3 p=eye+ray*t;float h=altitude(p)/cloudTop;
  float tall=bank(p.xz,t),d=depthIn(p,tall,h);
  if(d<=0.){t+=stride*(inside?1.:1.+3.*sat(-d*2.5));inside=false;continue;}
  if(!inside){
   // Close in on the surface, or the steps would show as contour lines.
   inside=true;float a=t-stride,b=t;
   for(int j=0;j<4;j++){float m=.5*(a+b);vec3 c=eye+ray*m;if(depthIn(c,tall,altitude(c)/cloudTop)>0.)b=m;else a=m;}
   t=b;p=eye+ray*t;h=altitude(p)/cloudTop;d=depthIn(p,tall,h);
  }
  stride*=.33;
  d=carve(p,d,t);
  if(d>0.){
   float thick=sat(d*9.),a=1.-exp(-thick*stride*48.);
   float dark=shade(p,L,t);
   // Light that is scattered on its way reaches deeper and turns redder.
   vec3 direct=1.25*exp(-dark*vec3(13.,16.,21.))+.060*exp(-dark*vec3(2.4,3.6,5.8));
   float edge=.45+.55*(1.-exp(-thick*4.));
   vec3 lit=cloudLight*direct*phase*edge;
   // Starlight from above models the shaded sides.
   float roof=sat(depthIn(p+vec3(0.,.13,0.),tall,h+.13/cloudTop)*4.+.12),sky=(1.-.82*roof)*(.35+.65*sat(h*1.3));
   vec3 ambient=mix(vec3(.0012,.0020,.0042),vec3(.015,.027,.052),sky);
   float air=1.-exp(-t*.010-t*t*.0011);
   vec3 c=mix(lit+ambient,haze,air);
   col+=through*a*c;reach+=through*a*t;through*=1.-a;
  }
  t+=stride;
 }
 // Low streaks of cloud over a dark sea.
 vec3 p=eye+ray*ground;
 float far=ground,s1=textureLod(cloudShape,vec3(p.x*.045+p.z*.02,.4,p.z*.16),0.).g,s2=textureLod(cloudShape,vec3(p.x*.13-.05*p.z,.7,p.z*.47),0.).g;
 // Close by the streaks break up into fine ripples.
 float close=1.-smoothstep(3.,12.,far),s3=textureLod(cloudShape,vec3(p.x*.31-.09*p.z,.25,p.z*.92),0.).b,s4=textureLod(cloudShape,vec3(p.x*1.1,.8,p.z*2.3-.4*p.x),0.).b;
 float streak=smoothstep(.44,.66,.6*s1+.4*s2+close*(.34*(s3-.5)+.16*(s4-.5)-.05));
 vec3 floor_=mix(vec3(.0010,.0022,.0052),vec3(.0045,.0105,.0245)+cloudLight*.012*(.4+phase),streak);
 floor_=mix(floor_,haze,1.-exp(-far*.045));
 col+=through*floor_;
 gl_FragColor=vec4(pow(max(col,vec3(0.)),vec3(.476)),1./(1.+.1*(reach+through*ground)));
}
//GATHER
// Joins the new frame with the previous ones, moved along with the flight of the camera.
// The alpha channel holds the distance t as 1/(1+t/10), so that it also fits into eight bits.
varying vec2 st;
uniform sampler2D cloudFresh,cloudPast;
uniform vec2 res;
uniform vec3 cloudEyeWas;
uniform vec4 cloudViewWas,cloudJitter;
void main(){
 vec2 px=1./vec2(textureSize(cloudFresh,0));
 vec3 mean=vec3(0.),square=vec3(0.);float close=0.;vec4 now=texture2D(cloudFresh,st);
 for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){vec4 c=texture2D(cloudFresh,st+px*vec2(x,y));mean+=c.rgb;square+=c.rgb*c.rgb;close=max(close,c.a);}
 float near=10./max(close,.004)-10.;mean/=9.;vec3 spread=sqrt(max(square/9.-mean*mean,vec3(0.)));
 // Where was this place in the last frame?
 vec3 p=cloudEye+cloudRay(cloudScreen(st,res))*near;
 vec2 a=p.xz-cloudEye.xz,b=p.xz-cloudEyeWas.xz;
 p.y+=(dot(a,a)-dot(b,b))/(2.*planetSize);
 vec3 v=p-cloudEyeWas;
 float dip=sqrt(2.*(cloudEyeWas.y-.25)/planetSize),c=cos(dip),s=sin(dip);
 vec2 q=vec2(v.x,c*v.y+s*v.z)/(c*v.z-s*v.y)*1.18-vec2(0.,cloudViewWas.w);
 float r=cloudViewWas.z;
 vec2 was=(mat2(cos(r),sin(r),-sin(r),cos(r))*q+cloudViewWas.xy)*res.y/res+.5;
 float keep=cloudJitter.w;
 if(any(lessThan(was,vec2(0.)))||any(greaterThan(was,vec2(1.))))keep=0.;
 vec3 past=clamp(texture2D(cloudPast,was).rgb,mean-1.3*spread,mean+1.3*spread);
 gl_FragColor=vec4(mix(now.rgb,past,keep),1.);
}
//SCENE
uniform sampler2D cloudLayer;
uniform vec3 cloudSun,cloudLight;
vec3 cloudSea(vec2 p,vec3 bg){
 vec2 q=cloudScreen(st,res);
 float over=aboveEdge(cloudRay(q)),x=q.x-cloudSun.x;
 // Air: a bright rim that warms up below the lamp.
 float lamp=exp(-sq(x*1.5)),strength=dot(cloudLight,vec3(.27,.59,.14));
 vec3 rim=vec3(.10,.34,.86)*(.35+.65*lamp);
 vec3 halo=rim*(.62*exp(-abs(over)*70.)+.20*exp(-abs(over)*15.));
 halo+=mix(vec3(.62,.82,1.),vec3(1.,.93,.84),lamp)*exp(-abs(over)*330.)*(.30+.62*lamp);
 halo*=.45+.55*sat(strength*1.6);
 float edge=fwidth(over);
 cover=smoothstep(edge,-edge,over);
 // Enlarge with a sharp cubic filter, five samples stand in for sixteen.
 vec2 size=vec2(textureSize(cloudLayer,0)),at=st*size,c1=floor(at-.5)+.5,f=at-c1;
 vec2 w0=f*(-.5+f*(1.-.5*f)),w1=1.+f*f*(1.5*f-2.5),w2=f*(.5+f*(2.-1.5*f)),w3=f*f*(.5*f-.5),w12=w1+w2;
 vec2 t0=(c1-1.)/size,t3=(c1+2.)/size,t12=(c1+w2/w12)/size;
 vec4 sum=vec4(texture2D(cloudLayer,vec2(t12.x,t0.y)).rgb,1.)*w12.x*w0.y+vec4(texture2D(cloudLayer,vec2(t0.x,t12.y)).rgb,1.)*w0.x*w12.y
  +vec4(texture2D(cloudLayer,t12).rgb,1.)*w12.x*w12.y+vec4(texture2D(cloudLayer,vec2(t3.x,t12.y)).rgb,1.)*w3.x*w12.y+vec4(texture2D(cloudLayer,vec2(t12.x,t3.y)).rgb,1.)*w12.x*w3.y;
 float angle=atan(x,max(.01,cloudSun.y-q.y));
 float streak=pow(sat(n(vec2(31.*angle+time*.027,7.))),3.);
 halo+=cloudLight*.046*streak*exp(-abs(over)*7.)*lamp;
 vec3 deck=max(sum.rgb/sum.a,vec3(0.));
 return mix(bg+grade(halo),grade(deck+halo*vec3(.85,.9,1.)),cover);
}
