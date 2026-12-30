// Foreground worlds. All projections use the same height-normalized view plane.
varying vec2 st;
uniform sampler2D universe,noise;
uniform highp sampler3D turbulence;
uniform float frontier[8],voyageHeight;
uniform float time,tilt,yaw,pan,lift,bank,worlds[7],journeyLift;
uniform vec2 res,beacon;
uniform vec4 ascent;
uniform vec3 novaLight,beam;
uniform vec2 eventPos;
uniform float fx[12],groundLight,glowPower,branching,streamClock;
uniform int tier;
//TONE
// Share of the pixel covered by the landscape: 1 for solid ground, at most .9 for
// water and ring dust, which keep their glints when edges are smoothed.
float cover;
float sq(float a){return a*a;}
float sat(float v){return clamp(v,0.,1.);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float n(vec2 p){return textureLod(noise,(p+.5)/512.,0.).r;}
float vol(vec3 p){return textureLod(turbulence,(p+.5)/96.,0.).r;}
float fb(vec2 p){
 float v=0.,w=.52;
 for(int i=0;i<6;i++){v+=w*n(p);p=mat2(1.63,1.22,-1.22,1.63)*p+4.7;w*=.49;}
 return v;
}
// The same noise for a pixel w wide: octaves finer than that fade into their mean.
float fbFine(vec2 p,float w){
 float v=0.,a=.52;
 for(int i=0;i<6;i++){v+=a*mix(n(p),.5,smoothstep(.35,1.1,w));p=mat2(1.63,1.22,-1.22,1.63)*p+4.7;w*=2.036;a*=.49;}
 return v;
}
float clouds(vec3 p){
 float v=0.,w=.5;
 for(int i=0;i<7;i++){v+=w*vol(p);p=p.yzx*2.08+7.;w*=.51;}
 return v;
}
// Without the corners that straight steps between the texels leave in threads and coasts.
float soft(vec3 p){p-=.5;vec3 f=fract(p);return textureLod(turbulence,(floor(p)+.5+f*f*(3.-2.*f))/96.,0.).r;}
// Octaves finer than a pixel w wide fade into their mean.
float fbSoft(vec3 p,float w){
 float v=0.,a=.52;
 for(int i=0;i<6;i++){v+=a*mix(soft(p),.5,smoothstep(.4,1.2,w));p=p.yzx*2.08+13.71;w*=2.08;a*=.5;}
 return v;
}
//LIGHT
//GROUND
vec3 sky(vec2 uv){return textureLod(universe,clamp(uv,.001,.999),0.).rgb;}
#if SCAPE
//SCAPE
#endif
// Carry a single apparent limb through ocean, cloud and orbital projections.
float cloudDistance;

vec3 horizon(vec2 p,vec3 bg){
 float radius=1.65+.27*cos(.045*time);
 vec2 center=vec2(-.21+.17*sin(yaw),-radius-.103-.18*journeyLift+.048*sin(.078*time));
 vec2 v=rot(-.11-.08*sin(yaw))*p-center;
 float height=length(v)-radius;
 float join=smoothstep(.0,.45,worlds[6]);
 if(join>0.){
  float target=max(.12,radius+cloudDistance);
  v=normalize(v)*mix(length(v),target,join);
  height=length(v)-radius;
 }
 float sun=exp(-sq((v.x-.32)*2.1));
 vec3 air=mix(vec3(.045,.16,.42),vec3(.16,.30,.46),sun);
 vec3 halo=air*(.55*exp(-abs(height)*70.)+.14*exp(-abs(height)*13.));
 halo+=vec3(1.,.93,.82)*exp(-abs(height)*231.)*(.16+.80*sun);
 halo+=vec3(1.25,.66,.23)*sun*(exp(-abs(height)*30.)*.55+.10*exp(-abs(height)*7.));
 if(height>0.)return bg+grade(halo);
 cover=1.;
 vec3 normal=vec3(v,sqrt(max(0.,radius*radius-dot(v,v))))/radius;
 vec3 q=normal; q.xz=rot(.018*time+yaw*.22)*q.xz;
 // The earth of the solar system from close by: clear coasts, torn cloud and a low, warm sun.
 float px=1.6/(res.y*radius*max(.12,normal.z));
 vec3 lamp=normalize(vec3(.62,.38,-.30));lamp.xz=rot(.018*time+yaw*.22)*lamp.xz;
 float broad=fbSoft(q*3.4+6.1,px*3.4),fine=fbSoft(q*27.+2.*broad,px*27.);
 float land=smoothstep(.492,.512,broad+.10*(fine-.5));
 vec4 peaks=wrapped(0.,q,.33,px),hills=wrapped(3.,q.zxy,.11,px);
 float ground=mix(1.,raised(q,peaks.yzw+.10*hills.yzw,lamp,.012),land);
 // Clouds drift in long streets and curl where they meet.
 vec3 wind=q*vec3(5.2,8.6,5.2)+vec3(.012*time,0.,.007*time);
 float curl=soft(wind*.7+9.);wind+=2.1*vec3(curl,soft(wind*.8+27.),curl)-1.;
 float veil=fbSoft(wind,px*9.),torn=fbSoft(wind*4.3+3.*veil,px*38.);
 float mass=veil+.30*(torn-.5),billow=smoothstep(.475,.665,mass);
 float relief=fbSoft(wind+.16*normalize(lamp)*vec3(1.,1.6,1.),px*9.)+.30*(torn-.5);
 vec4 tops=wrapped(3.,q,.21,px),puffs=wrapped(6.,q,.062,px);
 float deck=raised(q,tops.yzw+.35*puffs.yzw,lamp,.0032);
 float shadow=smoothstep(.50,.68,fbSoft(wind+vec3(.13,.24,-.09),px*9.)+.15*(torn-.5));
 float dusk=smoothstep(-.32,.55,normal.x-.62*normal.z+.24);
 float dry=smoothstep(.42,.62,soft(q*6.3+5.)+.30*(fine-.5)+.18*(peaks.x-.5));
 vec3 deep=mix(vec3(.0025,.018,.085),vec3(.008,.085,.17),smoothstep(.40,.50,broad));
 vec3 soil=mix(vec3(.034,.062,.018),vec3(.23,.140,.062),dry)*(.70+.6*fine);
 soil=mix(soil,vec3(.42,.38,.34),smoothstep(.62,.80,peaks.x)*.7);
 vec3 col=mix(deep,soil,land)*ground;
 // Open water mirrors the light, roughened by its waves.
 vec3 V=vec3(0.,0.,1.),halfway=normalize(normalize(vec3(.30,.55,-.12))+V);
 float glance=sat(dot(normal,halfway));
 col+=(1.-land)*(1.-billow)*vec3(1.,.62,.27)*(.22*pow(glance,90.)+.16*pow(glance,16.));
 col*=1.-.55*shadow;
 col=mix(col,vec3(.62,.60,.60)*max(.08,.62+2.4*(mass-relief)+.35*veil)*deck,.94*billow);
 col+=vec3(.022,.060,.13)*pow(1.-normal.z,4.);
 col*=mix(vec3(.030,.040,.062),vec3(1.36,1.12,.86),dusk);
 float towns=smoothstep(.52,.70,soft(q*31.))*pow(sat(1.5*mix(soft(q*610.),.5,smoothstep(.5,1.6,px*610.))-.32),5.)*1.5+.05*pow(sat(1.4*soft(q*74.)-.36),4.);
 col+=vec3(1.,.50,.14)*land*smoothstep(.42,.05,dusk)*towns*2.6*(1.-billow);
 float storm=pow(max(0.,sin(time*2.1+9.*soft(q*7.))),48.)*smoothstep(.60,.74,mass)*pow(sat(1.5*soft(q*23.+floor(time*.334+.25)*3.)-.25),3.);
 col+=vec3(.62,.72,1.)*storm*billow*.8;
 // A supernova behind the limb brings a second, sudden day.
 vec3 flash=mix(novaLight,vec3(dot(novaLight,vec3(.33))),.55);
 col+=.7*flash*(vec3(.05,.08,.12)+.5*mix(vec3(.05,.10,.17),vec3(.6,.7,.8),billow))*(exp(height*3.2)*1.1+.12);
 halo+=flash*vec3(.45,.65,.9)*exp(-abs(height)*22.)*.5*exp(-sq((p.x-eventPos.x)*1.6));
 return grade(col+halo+.12*air*exp(height*6.));
}
vec3 rings(vec2 p,vec3 bg){
 vec2 uv=rot(-.19-.072*sin(time*.057))*p;
 float aspect=res.x/res.y;
 vec2 center=vec2(-min(.66,aspect*.4),-.105);
 vec2 v=uv-center;
 float R=min(.39,.34*aspect+.095);
 float d=length(v)/R;
 float incline=.23+.115*sin(.068*time)+.05*sin(yaw);
 vec2 plane=vec2(v.x,v.y/incline);
 float radius=length(plane)/R,angle=atan(plane.y,plane.x),px=fwidth(radius);
 vec3 col=bg;
 if(d<1.){
  cover=1.;
  vec3 norm=vec3(v/R,sqrt(1.-d*d));
  vec3 q=norm;q.xz=rot(time*.036+yaw*.25)*q.xz;
  // Sand and amber, drawn into fine belts that rub against each other.
  float w=1.4/(res.y*R*max(.12,norm.z));
  float cloud=fbSoft(vec3(q.x*2.2,q.y*13.,q.z*2.2)+3.,w*13.);
  float eddy=fbSoft(vec3(q.x*6.,q.y*41.,q.z*6.)+3.*cloud,w*41.);
  float belt=q.y+.020*(cloud-.5)+.014*(eddy-.5);
  float zone=.10+.85*soft(vec3(3.,belt*9.+20.,1.))+.42*(soft(vec3(7.,belt*31.+20.,2.))-.5)+.20*(mix(soft(vec3(5.,belt*97.+20.,8.)),.5,smoothstep(.4,1.2,w*97.))-.5);
  vec3 gas=mix(vec3(.44,.235,.105),vec3(.95,.72,.47),sat(zone+.5*(eddy-.5)));
  gas=mix(gas,vec3(.30,.18,.085),smoothstep(.72,1.,abs(q.y)))*(.82+.36*eddy);
  // Cloud belts differ in height. Drawn out along the wind, they catch the low sun.
  vec4 band=belts(q,cloud,2./(res.y*R));
  vec3 sunward=normalize(vec3(.80,.36,.16));sunward.xz=rot(time*.036+yaw*.25)*sunward.xz;
  gas*=mix(1.,raised(q,band.yzw,sunward,.045),.8);
  float lighting=dot(norm,normalize(vec3(.80,.36,.16)));
  float shadow=smoothstep(.13,.25,abs(v.y/R)+.04*norm.z);
  gas*=.034+1.15*pow(sat((lighting+.16)/1.16),1.7)*(.41+.59*shadow)*vec3(1.18,1.04,.90)+novaLight*.55*sat(.35+dot(norm,normalize(vec3(eventPos-center,.05)))*.8);
  col=grade(gas);
 }
 col+=grade(vec3(.99,.62,.34)*pow(sat(.48+v.x/R),2.)*(.66*exp(-abs(d-1.)*95.)+.19*exp(-abs(d-1.)*18.)));
 if((v.y<0.||d>=1.)&&radius>1.17&&radius<5.7){
 float gap=(1.-.95*exp(-sq((radius-2.14)/max(.045,px))))*(1.-.75*exp(-sq((radius-2.84)/max(.028,px))));
  float f1=soft(vec3(radius*9.,2.,3.)),f2=mix(soft(vec3(radius*29.,5.,1.)),.5,smoothstep(.013,.042,px)),f3=mix(soft(vec3(radius*97.,9.,4.)),.5,smoothstep(.004,.013,px)),f4=mix(soft(vec3(radius*260.,3.,7.)),.5,smoothstep(.0015,.005,px));
  float arc=angle+.112*time/pow(radius,1.5);
  // Single grains only where they are wider than a pixel, or the ring flickers.
  float fine=1.-smoothstep(.45,1.5,px*134.);
  float grain=mix(.5,n(vec2(radius*134.,arc*320.)),fine);
  float alpha=gap*smoothstep(1.17,1.31,radius)*(1.-smoothstep(3.,5.7,radius));
  float dens=sat(1.45*(.08+.62*f1+.46*(f2-.5)+.36*(f3-.5)+.26*(f4-.5)));
  vec3 hue=mix(vec3(.135,.076,.040),vec3(.90,.60,.345),sat(.12+.95*f2*f1*1.6+.35*(f3-.5)));
  float flecks=mix(.08,pow(grain,9.)*1.52+pow(n(vec2(radius*94.,arc*124.)),14.)*1.2,fine);
  // The planet throws its shadow across the ring.
  vec2 ray=normalize(vec2(-.80,-.30));float along=dot(plane/R,ray),off=length(plane/R-along*ray);
  float open=along>0.?mix(.07,1.,smoothstep(.86,1.10,off)):1.;
  alpha*=smoothstep(.07,.46,dens);
  col=mix(col,grade(hue*(.16+dens*1.05+.30*(f3-.5)+grain*.14+flecks)*open*(1.+novaLight*.17)),alpha);
  cover=max(cover,.9*alpha);
 }
 // Drifting ice in successively nearer strata, with separate parallax.
 for(int i=0;i<3;i++){
  float z=float(i);
  vec2 g=(uv+vec2(time*(.016+.009*z),.22+.042*z))*vec2(119.,148.)/(1.+z*1.7);
  vec2 id=floor(g),w=fract(g)-.5;
  float seed=n(id+z*13.);
  float visible=smoothstep(.81,.985,seed)*exp(-sq((uv.y+.23+.04*z)/.093));
  float size=.135+.105*n(id+18.);
  // Lit by the glow behind the planet, dark on the side facing away.
  vec2 bend=w/size;
  w=rot(13.*seed+time*.13)*w;
  float rock=length(w*vec2(.79,1.14))-.16*size*(n(w*7.+seed*71.)+n(w*17.+seed*31.)-1.);
  float solid=visible*(1.-smoothstep(size*.72,size*.86,rock));
  float side=0.;
  if(solid>0.){
   vec4 rough=relief(4.,w/size*.21+seed*7.,.004);
   vec3 face=normalize(vec3(bend-rot(-13.*seed-time*.13)*rough.yz*.12,.25+sqrt(max(0.,1.-dot(bend,bend)))));
   side=(.10+1.05*sat(dot(face,normalize(vec3(.80,.54,.10)))))*mix(.6,1.,rough.w);
  }
  vec3 stone=mix(vec3(.030,.020,.014),mix(vec3(1.05,.66,.36),vec3(1.,.86,.70),n(id+71.)),smoothstep(.18,.95,side))*(.75+.4*n(w*31.+seed*51.));
  col=mix(col,stone,.94*solid)+visible*.05*exp(-9.*rock);
 }
 return col;
}
#if SCAPE==3||SCAPE==12
vec3 shore(int id,vec2 p,vec3 bg){
 float line=.094+.008*sin(time*.63);
 float y=mix(p.y+line,cloudDistance,smoothstep(.0,.42,worlds[6]));
 // Suppress tiny far-field glints below the pixel footprint.
 float haze=exp(-abs(y)*27.);
 float horizonGlow=exp(-abs(y)*18.);
 // Mountains on both sides of the bay. They stand in front of the sky and of the far water.
 vec3 eye=groundEye(id),level=groundRay(id,vec2(p.x,y)),mean=meanSky(),mist=airlight(id,vec2(p.x,y),mean);
 float t,water=y<0.?eye.y/-level.y:1e5;
 vec3 air=mix(vec3(.21,.32,.49),vec3(.86,.43,.19),sat(novaLight.r*1.45));
 vec3 veil=grade(air*horizonGlow*(.43+.58*fb(vec2(p.x*3.+time*.014,p.y*16.))));
 if(strike(id,eye,level,water,t)){
  cover=1.;
  return grade(shown(landColor(id,eye+t*level,t,level,mean,mist)))+veil*smoothstep(8.,40.,t);
 }
 if(y>=0.){cover=0.;return bg*(1.-.67*haze)+veil;}
 cover=.9;
 vec3 ray=normalize(vec3(p.x,y,1.));
 float dist=(.76+.06*sin(time*.73))/max(.001,-ray.y);
 vec2 pos=ray.xz*dist+vec2(sin(yaw)*1.3,time*.15);
 vec2 slope=vec2(0.);
 float elev=0.,k=1.72,amp=.047;
 vec2 dir=vec2(.34,.94);
 for(int j=0;j<10;j++){
  float phase=k*dot(pos,dir)-time*sqrt(9.81*k)+float(j)*7.4;
  float filterW=1.-smoothstep(.32,2.4,k*dist*dist/res.y);
  float wave=sin(phase);
  slope+=dir*amp*k*cos(phase)*filterW*(1.+.39*wave);
  elev+=amp*wave*filterW;
  dir=rot(2.39)*dir;k*=1.68;amp*=.54;
 }
 vec3 normal=normalize(vec3(-slope.x,1.,-slope.y));
 float rings=0.;
 if(fx[3]>.0001){
  for(int j=-2;j<=2;j++){
   vec2 dp=vec2(p.x-beacon.x-float(j)*.115*branching,(y+.026)*3.3);
   float r=length(dp)+.005*fb(pos*3.),wave=r*177.-streamClock*4.;
   float amp=fx[3]*exp(-r*8.)*groundLight*glowPower;
   normal.xz+=dp/max(.001,r)*amp*.074*cos(wave);
   rings+=amp*pow(.5+.5*sin(wave),6.);
  }
  normal=normalize(normal);
 }
 vec3 ref=reflect(ray,normal);
 vec2 mirror=vec2(ref.x,max(.008,ref.y))/max(.25,ref.z);
 vec3 reflected;
 // Schlick approximation with dielectric water reflectance at normal incidence.
 float fresnel=.0204+.9796*pow(1.-sat(dot(-ray,normal)),5.);
 float footprint=dist*dist/res.y;
 float unresolved=smoothstep(.35,5.,footprint);
 vec2 uv=.5+vec2(mirror.x,mirror.y-line-voyageHeight)*vec2(res.y/res.x,1.);
 vec2 spread=vec2(1.6*res.y/res.x,1.)*(.002+.016*unresolved);
 reflected=(2.*sky(uv)+sky(uv+spread)+sky(uv-spread)+sky(uv+vec2(-spread.x,spread.y))+sky(uv+vec2(spread.x,-spread.y)))/6.;
 // The mountains stand upside down in the water.
 float high=crest(id,.10*normal.x),inside=smoothstep(.006,-.006,mirror.y/length(vec2(mirror.x,1.))-high);
 reflected=mix(reflected,shown(mix(vec3(.012,.013,.016)+.05*mean,mist,.55)),inside);
 vec3 col=rings*vec3(.03,.34,.57)+reflected*(.22+.71*fresnel)*vec3(.94,.92,1.);
 float wake=fbFine(pos*2.+time*.13,.5*footprint);
 vec3 depthTint=mix(vec3(.003,.018,.034),vec3(.008,.088,.104),smoothstep(-.06,.08,elev));
 col+=depthTint*(1.-fresnel)*(.54+.46*wake)*(1.+novaLight);
 col=mix(col,vec3(.06,.091,.13)+.043*novaLight,.8*haze);
 float plankton=mix(.22,1.,frontier[5])*smoothstep(.55,.86,wake+elev*1.98)*smoothstep(.02,.25,-y);
 col+=vec3(.31,.44,.53)*smoothstep(.00,.08,elev)*smoothstep(.08,.27,length(slope))*smoothstep(.06,.38,-y)*smoothstep(.38,.67,fbFine(pos*12.+time*.27,footprint*4.));
 col+=grade(vec3(.007,.045,.086)+vec3(.0,.61,.89)*plankton*(.14+pow(n(pos*52.),4.)*2.)+vec3(.23,.18,.16)*horizonGlow*(1.-.6*(fx[6]+fx[8]+fx[10]+fx[11]))+novaLight*(vec3(.02,.06,.09)+.16*pow(sat(normal.z*-1.6+.32),2.)*exp(-sq((p.x-eventPos.x)*2.2))));
 return col;
}
#endif
#if SCAPE==4
vec3 frozen(vec2 p,vec3 bg){
 vec2 view=groundView(4,p);
 vec3 ro=groundEye(4),ray=groundRay(4,view),mean=meanSky(),air=airlight(4,view,mean);
 float rock=fx[1]+fx[5],t,ice=ray.y<0.?ro.y/-ray.y:1e5;
 vec3 col=bg+grade(shown(air)*.55*exp(-abs(view.y)*9.));
 if(strike(4,ro,ray,ice,t)){
  cover=1.;
  col=grade(shown(landColor(4,ro+t*ray,t,ray,mean,air)));
 }else if(ray.y<0.){
  // Frozen river: clear ice over dark water, with cracks and drifts of snow on top.
  cover=.9;t=ice;
  vec3 v=ro+t*ray,V=-normalize(ray),color,L=lampFor(4,color);
  float pixel=1.1*t/res.y;
  vec4 plate=laid(7.,v.xz,5.7,.3,.06,pixel),drift=laid(6.,v.xz,4.3,1.1,.07,pixel);
  float seam=smoothstep(.026,.004,plate.x),deep=smoothstep(.022,.002,laid(7.,v.xz+V.xz*.16,2.9,1.4,.06,pixel).x);
  float snow=smoothstep(.030,.052,drift.x+.03*(fbFine(v.xz*3.,pixel*3.)-.5));
  vec3 N=normalize(vec3(-.18*plate.y-snow*drift.y,1.,-.18*plate.z-snow*drift.z));
  vec3 mirror=reflect(-V,N);
  vec3 above=mix(mean,vec3(dot(mean,vec3(.33))),.35)*1.15+air*.55+.012;
  vec3 seen=mix(heaven(mirror,mean),above,.18);
  float high=crest(4,.12*N.x);
  seen=mix(seen,.35*air+.25*above*vec3(.25,.42,.58),smoothstep(.012,-.012,mirror.y/length(mirror.xz)-high));
  vec3 body=mix(vec3(.010,.050,.078),vec3(.20,.42,.52),.55*seam+.30*deep+.12*plate.w);
  vec3 albedo=mix(body,vec3(.74,.82,.90),snow);
  float rough=mix(.10,.62,snow),open=shade(4,v,L,t);
  vec3 c=surrounded(N,V,albedo,rough,.04,1.,above,above*.3,mix(seen,above,snow));
  c+=color*open*lit(N,V,L,albedo,max(rough,.16),.04);
  c+=1.5*novaLight*lit(N,V,normalize(vec3(eventPos.x*1.4,.62,.8)),albedo,max(rough,.2),.04);
  c=mix(c,air,1.-exp(-density(4)*t-.0012*t*t));
  col=grade(shown(c));
 }
 // Snow, or embers in the rock valley: offset within the cell, drawn out along the fall.
 for(int j=0;j<3;j++){
  float layer=float(j);
  vec2 fall=vec2(1.3+layer,1.75);
  vec2 grid=p*(38.+layer*47.)+time*fall;
  vec2 id=floor(grid),w=fract(grid)-.5-.5*(vec2(n(id+41.),n(id+87.))-.5);
  fall=normalize(fall);
  w=vec2(dot(w,fall),dot(w,vec2(-fall.y,fall.x)));
  float flake=smoothstep(.94,1.,n(id))*exp(-w.x*w.x*66.-w.y*w.y*mix(190.,460.,n(id+9.)));
  flake*=mix(1.,smoothstep(.40,-.10,p.y)*(.6+.4*sin(time*3.+90.*n(id+5.))),rock);
  col+=mix(vec3(.59,.82,.99),vec3(1.,.51,.17),rock)*flake*.8;
 }
 return col;
}
#endif
//GIANT
//CLOUDS
#if !SCAPE
#ifdef COARSE
//DUST
vec4 dustAt(vec2 p){return dustCloud(p);}
#else
//RESAMPLE
uniform sampler2D dustFrame;
vec4 dustAt(vec2 p){vec4 v=resample(dustFrame,st);return vec4(v.rgb,min(v.a,1.));}
#endif
#endif
//FRONTIERS
void main(){
 vec2 p=(st-.5)*res/res.y;
 vec3 bg=sky(st);p.y+=voyageHeight;
 cloudDistance=0.;
 if(worlds[6]>.0)cloudDistance=1.18*aboveEdge(cloudRay(cloudScreen(st,res)));
 float ground=0.,own=0.;
#if SCAPE
 // Transitions add the pictures of both worlds.
 cover=0.;
 #if SCAPE==3
 own=worlds[3];vec3 col=own*shore(3,p,bg);
 #elif SCAPE==4
 own=worlds[4];vec3 col=own*frozen(p,bg);
 #else
 own=frontier[SCAPE-7];vec3 col=own*front9(SCAPE-7,p,bg);
 #endif
 ground=own*cover;
#else
 vec3 col=worlds[0]*bg;
 if(worlds[1]>.0001){cover=0.;own+=worlds[1];col+=worlds[1]*horizon(p,bg);ground+=worlds[1]*cover;}
 if(worlds[2]>.0001){cover=0.;own+=worlds[2];col+=worlds[2]*rings(p,bg);ground+=worlds[2]*cover;}
 if(worlds[5]>.0001){cover=0.;col+=worlds[5]*iceGiant(p,bg);ground+=worlds[5]*cover;}
 if(worlds[6]>.0001){cover=0.;col+=worlds[6]*cloudSea(p,bg);ground+=worlds[6]*cover;}
 for(int i=6;i<8;i++)if(frontier[i]>.0001){
  cover=0.;own+=frontier[i];col+=frontier[i]*front9(i,p,bg);ground+=frontier[i]*cover;
 }
#endif
 float halo=length((p-vec2(beacon.x,-.094))*vec2(1.,2.8));
 vec3 tint=vec3(1.,.45,.17)*(fx[1]+fx[2]+fx[5])+vec3(.09,.65,1.)*(fx[3]+fx[4]);
 col+=tint*groundLight*glowPower*(.37+.08*sin(streamClock*3.))*exp(-halo*9.)*own;
 gl_FragColor=vec4(col,ground);
}
