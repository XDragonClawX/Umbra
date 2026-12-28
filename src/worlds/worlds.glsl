// Foreground worlds. All projections use the same height-normalized view plane.
varying vec2 st;
uniform sampler2D universe,noise;
uniform highp sampler3D turbulence;
uniform float frontier[8],voyageHeight;
uniform float time,tilt,yaw,pan,lift,bank,worlds[7],journeyLift;
uniform vec2 res,beacon;
uniform vec4 ascent;
uniform vec3 novaLight,beam;
#ifdef SKYLINE
uniform highp sampler2D skyline;
#endif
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
vec3 sky(vec2 uv){return texture2D(universe,clamp(uv,.001,.999)).rgb;}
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
 vec3 air=vec3(.07,.39,.98)*(.75+.25*sun);
 vec3 halo=air*(.67*exp(-abs(height)*64.)+.22*exp(-abs(height)*12.));
 halo+=vec3(.85,.96,1.)*exp(-abs(height)*231.)*(.46+.47*sun);
 halo+=vec3(1.,.51,.19)*sun*exp(-abs(height)*26.)*.48;
 if(height>0.)return bg+grade(halo);
 cover=1.;
 vec3 normal=vec3(v,sqrt(max(0.,radius*radius-dot(v,v))))/radius;
 vec3 q=normal; q.xz=rot(.018*time+yaw*.22)*q.xz;
 vec3 wind=q*11.+vec3(.024*time,0.,.012*time);
 float warp=clouds(wind);
 vec3 mass=wind*3.+vec3(warp,clouds(wind+27.),warp)*3.3;
 float veil=clouds(mass);
 float billow=smoothstep(.405,.65,veil+.26*(warp-.5));
 float relief=clouds(mass+vec3(.16,.18,-.12));
 float shadow=clouds(mass+vec3(.43,.37,-.31));
 float land=smoothstep(.51,.57,clouds(q*6.+8.));
 float dusk=smoothstep(-.4,.51,normal.x-.65*normal.z+.3);
 float sparkle=pow(sat(dot(normal,normalize(vec3(.24,.91,.36)))),90.);
 vec3 col=mix(vec3(.009,.042,.105),vec3(.041,.085,.098),land);
 col+=vec3(.97,.53,.19)*sparkle*.68;
 col*=1.-.47*smoothstep(.43,.62,shadow);
 col=mix(col,vec3(.54,.72,.92)*max(.12,.48+1.6*(veil-relief)+.4*veil),billow);
 col+=vec3(.026,.078,.18)*pow(1.-normal.z,4.);
 col*=mix(vec3(.07,.14,.29),vec3(1.25,1.02,.92),dusk);
 float lights=land*(1.-dusk)*pow(vol(q*740.),8.)*smoothstep(.48,.6,vol(q*72.));
 col+=vec3(1.,.52,.11)*lights*2.*(1.-billow);
 float storm=pow(max(0.,sin(time*2.1+q.x*18.)),48.)*smoothstep(.65,.84,warp);
 col+=vec3(.55,.72,1.)*storm*billow;
 // A supernova behind the limb brings a second, sudden day.
 col+=novaLight*(vec3(.05,.09,.16)+.5*mix(vec3(.05,.10,.17),vec3(.6,.7,.8),billow))*(exp(height*3.2)*1.1+.12);
 halo+=novaLight*vec3(.35,.6,1.)*exp(-abs(height)*22.)*.5*exp(-sq((p.x-eventPos.x)*1.6));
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
  float cloud=clouds(q*7.);
  float belt=q.y+.051*cloud+.014*clouds(q*19.);
  float bands=fb(vec2(7.*q.x,107.*belt))+.12*sin(31.*belt);
  vec3 gas=mix(vec3(.09,.18,.26),vec3(.86,.61,.41),smoothstep(.22,.75,bands));
  gas+=.23*smoothstep(.55,.77,cloud);
  float lighting=dot(norm,normalize(vec3(.84,.39,-.25)));
  float shadow=smoothstep(.13,.25,abs(v.y/R)+.04*norm.z);
  gas*=.034+1.15*pow(sat((lighting+.16)/1.16),1.7)*(.41+.59*shadow)+novaLight*.55*sat(.35+dot(norm,normalize(vec3(eventPos-center,.05)))*.8);
  col=grade(gas);
 }
 col+=grade(vec3(.99,.62,.34)*pow(sat(.48+v.x/R),2.)*(.66*exp(-abs(d-1.)*95.)+.19*exp(-abs(d-1.)*18.)));
 if((v.y<0.||d>=1.)&&radius>1.17&&radius<5.7){
  float gap=smoothstep(.014,.054,abs(radius-2.14))*smoothstep(.028,.075,abs(radius-2.84));
  float band=fbFine(vec2(radius*13.,3.),px*13.)*.65+.35*mix(n(vec2(radius*85.,.1)),.5,smoothstep(.35,1.1,px*85.));
  float arc=angle+.112*time/pow(radius,1.5);
  // Single grains only where they are wider than a pixel, or the ring flickers.
  float fine=1.-smoothstep(.45,1.5,px*134.);
  float grain=mix(.5,n(vec2(radius*134.,arc*320.)),fine);
  float alpha=gap*smoothstep(1.17,1.31,radius)*(1.-smoothstep(3.,5.7,radius));
  vec3 hue=mix(vec3(.31,.58,.86),vec3(1.,.75,.46),smoothstep(.36,.64,band));
  float flecks=mix(.10,pow(grain,9.)*1.52+pow(n(vec2(radius*94.,arc*124.)),14.)*1.2,fine);
  alpha*=smoothstep(.14,.66,band);
  col=mix(col,grade(hue*(.14+band*1.03+grain*.14+flecks)*(1.+novaLight*.17)),alpha);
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
  float side=.5+.5*dot(w/size,vec2(.83,.56))+.35*(n(w*9.+seed*50.)-.5);
  w=rot(13.*seed+time*.13)*w;
  float rock=length(w*vec2(.79,1.14))-.16*size*(n(w*7.+seed*71.)+n(w*17.+seed*31.)-1.);
  float solid=visible*(1.-smoothstep(size*.72,size*.86,rock));
  vec3 stone=mix(vec3(.035,.055,.09),mix(vec3(1.,.80,.58),vec3(.80,.93,1.),n(id+71.)),smoothstep(.22,.95,side))*1.12;
  col=mix(col,stone,.94*solid)+visible*.05*exp(-9.*rock);
 }
 return col;
}
float coast(vec2 p,float t){
 return fb(vec2((p.x+t)*8.,18.))*.093+.026*fb(vec2(28.*p.x+t,41.));
}
vec3 shore(vec2 p,vec3 bg){
 float line=.094+.008*sin(time*.63);
 float y=mix(p.y+line,cloudDistance,smoothstep(.0,.42,worlds[6]));
 // Suppress tiny far-field glints below the pixel footprint.
 float haze=exp(-abs(y)*27.);
 float horizonGlow=exp(-abs(y)*18.);
 float coastHeight=coast(p,.07*sin(yaw))*smoothstep(.09,.72,abs(p.x))-.012;
 if(y>=0.){
  cover=1.-smoothstep(coastHeight-.002,coastHeight+.002,y);
  vec3 col=mix(bg,vec3(.024,.043,.074)*(1.+novaLight*2.),cover);
  vec3 air=mix(vec3(.21,.32,.49),vec3(.86,.43,.19),sat(novaLight.r*1.45));
  float mist=fb(vec2(p.x*3.+time*.014,p.y*16.));
  return col*(1.-.67*haze)+grade(air*horizonGlow*(.43+.58*mist));
 }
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
//RIDGE
float iceHeight(vec2 p){return terrain(p,false);}
float iceFine(vec2 p){return terrain(p,true);}
// Soft shadow toward the light: the closest miss along the ray sets the penumbra.
float iceShadow(vec3 v,vec3 light,float t){
 float open=1.,s=.03+.012*t;
 for(int i=0;i<14;i++){
  vec3 q=v+light*s;
  float gap=q.y-iceHeight(q.xz);
  open=min(open,.12+9.*gap/s);
  if(open<0.||q.y>4.5)break;
  s*=1.38;
 }
 return smoothstep(0.,1.,sat(open));
}
vec3 frozen(vec2 p,vec3 bg){
 vec3 ro=iceCamera(),ray=iceRay(p);
 float rock=fx[1]+fx[5];
 float t=.05,prev=t;
 bool hit=false;
#ifdef SKYLINE
 // The steepest line of sight up to each depth only grows, so the first hit can be bisected.
 ivec2 size=textureSize(skyline,0);
 int column=clamp(int(st.x*float(size.x)),0,size.x-1),low=-1,high=size.y-1;
 hit=texelFetch(skyline,ivec2(column,high),0).r>=ray.y;
 if(hit){
  for(int j=0;j<9;j++){
   if(high-low<2)break;
   int mid=(low+high)/2;
   if(texelFetch(skyline,ivec2(column,mid),0).r>=ray.y)high=mid;else low=mid;
  }
  t=iceDepth(float(high),float(size.y));prev=iceDepth(float(max(low,0)),float(size.y));
 }
#else
 for(int i=0;i<126;i++){
  vec3 point=ro+ray*t;
  float gap=point.y-iceHeight(point.xz);
  if(gap<.003){hit=true;break;}
  if(t>35.||point.y>4.5)break;
  prev=t;t+=.032+t*.031;
 }
#endif
 float night=1.-.52*fx[6]-.72*fx[8]-.35*fx[9]-.45*(fx[10]+fx[11]);
 vec3 haze=vec3(.245,.39,.54)+mix(vec3(.46,.22,.07),vec3(.02,.26,.20),fx[4])*exp(-abs(p.x)*4.);
 haze=mix(haze,vec3(.32,.147,.097)+vec3(.65,.39,.17)*exp(-abs(p.x-beacon.x)*6.),rock);
 haze=haze*night+novaLight*vec3(.10,.13,.18);
 vec3 col=bg+grade(haze*.65*exp(-abs(p.y+.06)*7.));
 cover=hit?1.:.9*(1.-smoothstep(0.,.02,ray.y));
 if(!hit)col=mix(col,grade(haze*(.83-.64*fx[5])),(1.-.94*fx[5])*(1.-smoothstep(.0,.065,ray.y)));
 if(hit){
  for(int j=0;j<5;j++){float mid=(prev+t)*.5;vec3 pt=ro+mid*ray;if(pt.y<iceHeight(pt.xz)+.003)t=mid;else prev=mid;}
  vec3 v=ro+t*ray;
  float e=.004+.001*t,h=iceFine(v.xz);
  vec3 normal=normalize(vec3(h-iceFine(v.xz+vec2(e,0.)),e,h-iceFine(v.xz+vec2(0.,e))));
  float snow=smoothstep(.39,.86,normal.y+fb(v.xz*5.)*.17);
  vec3 sun=normalize(vec3(.58,.42,.71));
  // Grain of the ice, fading out before it gets finer than a pixel.
  float near=1.-smoothstep(1.5,7.,t);
  if(near>0.){
   vec2 g=v.xz*31.;const vec2 o=vec2(.35,0.);
   normal=normalize(normal+.16*near*vec3(fb(g-o)-fb(g+o),0.,fb(g-o.yx)-fb(g+o.yx)));
  }
  float light=sat(dot(normal,sun)),cavity=1.;
  if(tier==2){
   light*=.12+.88*iceShadow(v,sun,t);
   float around=iceHeight(v.xz+vec2(.16,0.))+iceHeight(v.xz-vec2(.16,0.))+iceHeight(v.xz+vec2(0.,.16))+iceHeight(v.xz-vec2(0.,.16));
   cavity=mix(.55,1.12,sat(.5+2.2*(v.y-.25*around)));
  }
  float vein=abs(fb(v.xz*vec2(8.,1.7))-.45);
  vec3 albedo=mix(vec3(.028,.104,.18),vec3(.56,.82,.99),snow);
  albedo+=vec3(.01,.32,.49)*exp(-85.*vein);
  vec3 ice=albedo*(vec3(.19,.28,.46)+vec3(1.,.71,.42)*light)*(.53+.63*fb(v.xz*19.));
 ice+=(1.-rock)*vec3(.75,.88,1.)*(.10+.5*snow)*pow(sat(dot(reflect(normalize(ray),normal),sun)),22.);
 ice*=night;
  if(dot(novaLight,vec3(1.))>.002){
   vec3 toward=normalize(vec3(eventPos.x*1.4,.62,.8));
   float open=tier==2?iceShadow(v,toward,t):1.;
   ice+=albedo*novaLight*(.10+.95*open*sat(.12+dot(normal,toward)));
  }
  if(fx[8]>.001){
   // Where the turning beam of the pulsar meets the ground.
   vec3 away=26.*vec3(eventPos.x,eventPos.y+.087,1.);
   away.xz=rot(.10*sin(time*.1))*away.xz;
   vec3 aim=beam;aim.xz=rot(.10*sin(time*.1))*aim.xz;
   vec3 toward=normalize(away-ray*t);
   float spot=exp(15.*(dot(toward,aim)-1.))+exp(15.*(-dot(toward,aim)-1.));
   float open=tier==2&&spot>.02?iceShadow(v,normalize(toward+vec3(0.,.25,0.)),t):1.;
   ice+=fx[8]*glowPower*groundLight*albedo*vec3(.55,.8,1.)*(.05+spot*3.4*(.10+open*sat(.30+dot(normal,normalize(toward+vec3(0.,.5,0.))))));
   haze+=fx[8]*vec3(.10,.17,.27)*spot;
  }
  if(v.y<.14)ice=mix(ice,vec3(.019,.15,.23)+.41*sky(vec2(st.x+.055*normal.x,.79-st.y+.028*normal.z)),.67);
  vec3 cliff=vec3(.16,.095,.086)*(.2+light*2.)*(.25+fb(v.xz*26.));
  cliff+=vec3(.7,.32,.11)*pow(sat(dot(normal,normalize(vec3(-v.x,.32,2.)))),4.)*groundLight*glowPower;
  ice=mix(ice,cliff,rock)*cavity;
  col=grade(mix(ice,haze,1.-exp(-.044*t-.0014*t*t)));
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
//GIANT
//CLOUDS
//FRONTIERS
void main(){
 vec2 p=(st-.5)*res/res.y;
 vec3 bg=sky(st);p.y+=voyageHeight;
 cloudDistance=0.;
 if(worlds[6]>.0)cloudDistance=1.18*aboveEdge(cloudRay(cloudScreen(st,res)));
 vec3 col=worlds[0]*bg;
 float ground=0.;
 if(worlds[1]>.0001){cover=0.;col+=worlds[1]*horizon(p,bg);ground+=worlds[1]*cover;}
 if(worlds[2]>.0001){cover=0.;col+=worlds[2]*rings(p,bg);ground+=worlds[2]*cover;}
 if(worlds[3]>.0001){cover=0.;col+=worlds[3]*shore(p,bg);ground+=worlds[3]*cover;}
 if(worlds[4]>.0001){cover=0.;col+=worlds[4]*frozen(p,bg);ground+=worlds[4]*cover;}
 if(worlds[5]>.0001){cover=0.;col+=worlds[5]*iceGiant(p,bg);ground+=worlds[5]*cover;}
 if(worlds[6]>.0001){cover=0.;col+=worlds[6]*cloudSea(p,bg);ground+=worlds[6]*cover;}
 for(int i=0;i<8;i++)if(frontier[i]>.0001){
  cover=0.;col+=frontier[i]*front9(i,p,bg);ground+=frontier[i]*cover;
 }
 float halo=length((p-vec2(beacon.x,-.094))*vec2(1.,2.8));
 vec3 tint=vec3(1.,.45,.17)*(fx[1]+fx[2]+fx[5])+vec3(.09,.65,1.)*(fx[3]+fx[4]);
 col+=tint*groundLight*glowPower*(.37+.08*sin(streamClock*3.))*exp(-halo*9.)*(1.-worlds[0]-worlds[5]-worlds[6]);
 gl_FragColor=vec4(col,ground);
}
