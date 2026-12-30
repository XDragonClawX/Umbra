// The solar system of the main menu: sun, planets, dust disc and Milky Way in one pass.
// Rocks are meshes and share the depth written here.
varying vec2 st;
uniform mat3 sysView;
uniform vec3 sysEye;
uniform vec2 sysLens,res;
uniform vec4 sysBodies[8];
uniform float sysTime;
uniform vec2 sysBand;
uniform sampler2D noise;
uniform highp sampler3D turbulence;
uniform int tier;
//PLACES
const float RINGS=1.21,PI=3.14159265,NEAR=.2,FAR=900.;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
// Straight steps between the texels would show as corners in threads and flames.
float n(vec3 p){vec3 q=p-.5,f=fract(q);return textureLod(turbulence,(floor(q)+.5+f*f*(3.-2.*f))/96.,0.).r;}
// Octaves finer than a pixel w wide fade into their mean.
float fb(vec3 p,float w){
 float g=0.,a=.52;
 for(int j=0;j<6;j++){
  if(w>1.2)return g+a*.98*.5;
  g+=a*mix(n(p),.5,smoothstep(.4,1.2,w));p=p.yzx*2.08+13.71;w*=2.08;a*=.5;
 }
 return g;
}
// Bright ridge wherever slow noise crosses its middle: threads of gas and fire.
float ridge(vec3 p){return 1.-min(1.,abs(n(p)-.5)*3.2);}
vec4 dice(ivec2 c){
 return vec4(texelFetch(noise,c&511,0).r,texelFetch(noise,(c+ivec2(71,193))&511,0).r,texelFetch(noise,(c.yx+ivec2(311,37))&511,0).r,texelFetch(noise,(c.yx+ivec2(17,401))&511,0).r);
}
//LIGHT
// One star per cell at most. Points stay round and sharp at any focal length.
vec3 starfield(vec2 q,float cells,float chance,float bright,float pixel){
 vec2 g=q*cells,c=floor(g);vec4 h=dice(ivec2(c)+int(cells)*7);
 if(h.x>chance)return vec3(0.);
 vec2 at=c+.2+.6*h.yz;
 float power=pow(h.w,7.),size=max(.75,.55+1.5*power)*pixel*cells,d=length(g-at)/size;
 vec3 tint=mix(vec3(1.,.80,.60),vec3(.72,.84,1.),fract(h.y*7.3+h.z*3.1));
 return tint*bright*(.16+4.*power)*(exp(-1.6*d*d)+.035*power*exp(-.55*d));
}
// Direction in half widths of the resting picture, measured from its middle.
vec2 chart(vec3 d){
 const vec3 F=vec3(0.,-.2153,-.9766),Y=vec3(0.,.9766,-.2153);
 return vec2(atan(d.x,dot(d,F)),asin(clamp(dot(d,Y),-1.,1.)))/SPREAD;
}
// Black sky with crisp stars. The Milky Way rises towards the upper right.
vec3 heavens(vec3 d){
 vec2 q=chart(d);float pixel=sysLens.x/(res.x*SPREAD);
 const vec2 along=vec2(.940,.341),across=vec2(-.341,.940);
 vec2 m=q-sysBand;float u=dot(m,along),v=dot(m,across);
 v+=.10*(n(vec3(u*2.6,4.,9.))-.5);
 float broad=fb(vec3(u*4.2,v*7.,2.),pixel*7.),fine=fb(vec3(u*11.+broad*2.5,v*17.,7.),pixel*17.);
 float wide=.078+.05*n(vec3(u*3.1,1.,2.)),reach=smoothstep(-.85,-.05,u);
 float band=exp(-sq(v/wide))*reach,halo=exp(-sq(v/(2.1*wide)))*reach;
 // A dark lane splits the band, smaller ones fray from it.
 float middle=v-.10*(n(vec3(u*4.5,3.,17.))-.5)-.012,torn=fb(vec3(u*13.,v*21.,41.),pixel*21.);
 float dark=sat(smoothstep(.070,.018,abs(middle)+.26*(torn-.46))+.85*smoothstep(.50,.62,fb(vec3(u*8.+2.*torn,v*13.+broad*3.,11.),pixel*13.)));
 float cloud=smoothstep(.40,.66,.34*broad+.66*fine);
 vec3 gas=mix(mix(vec3(.010,.013,.034),vec3(.40,.38,.52),cloud*cloud),mix(vec3(.016,.007,.0025),vec3(.22,.115,.055),cloud*cloud),smoothstep(.48,.66,n(vec3(q*6.+3.,5.))+.16*dark));
 vec3 c=vec3(.0004,.0005,.0009);
 c+=gas*(.035*halo+.74*band*(.04+cloud))*(1.-.95*dark);
 c+=vec3(.050,.019,.0055)*dark*band*smoothstep(.40,.72,torn);
 // Knots of young stars light up the gas around them.
 float knot=pow(sat(n(vec3(u*10.,v*10.,21.))*1.3-.22),6.)*band;
 c+=mix(vec3(1.,.55,.28),vec3(.62,.70,1.),smoothstep(-.2,.4,u))*knot*(.3+1.7*fine)*(1.-.8*dark)*.9;
 float crowd=band*(1.-.85*dark);
 c+=starfield(q,24.,.10,.55,pixel)+starfield(q+3.7,70.,.055+.05*band,.17,pixel);
 c+=starfield(q*rot(.7)+1.3,170.,.055+.40*crowd,.070+.040*crowd,pixel);
 if(tier>0)c+=starfield(q*rot(1.9)+5.1,360.,.62*crowd,.050*crowd,pixel);
 return c;
}
vec2 meet(vec3 o,vec3 d,float r){
 float b=dot(-o,d);vec3 h=o+d*b;float k=r*r-dot(h,h);
 return k<0.?vec2(1e6,-1.):b+vec2(-1.,1.)*sqrt(k);
}
// Seething surface: glowing filaments around dark, burnt patches.
vec3 photosphere(vec3 N,float mu,float pixel){
 vec3 q=N;q.xz=rot(.006*sysTime)*q.xz;
 float slow=fb(q*4.+vec3(0.,.025*sysTime,0.),pixel*4.);
 vec3 w=q*21.+5.*vec3(slow,n(q*9.+17.),n(q*9.+41.))+2.*vec3(n(q*23.),n(q*23.+31.),n(q*23.+67.));
 float cells=fb(w+vec3(.05*sysTime),pixel*26.);
 float vein=ridge(w*.85+vec3(0.,-.04*sysTime,3.)),hair=ridge(w*2.1+vec3(.05*sysTime,9.,0.));
 float heat=sat(1.15*cells+.34*vein*vein*vein+.26*hair*hair*hair+.75*slow-.86);
 vec3 c=mix(vec3(.045,.0016,.0001),vec3(.80,.055,.0008),smoothstep(.04,.34,heat));
 c=mix(c,vec3(2.4,.33,.010),smoothstep(.28,.58,heat));
 c=mix(c,vec3(4.0,1.45,.14),smoothstep(.56,.95,heat));
 float rim=1.-mu;
 return c*(.80+.5*rim)+vec3(2.6,.50,.025)*pow(rim,2.6)+vec3(6.,3.0,.62)*pow(rim,6.);
}
// Tongues of fire at the edge of the sun and the glow around it.
vec3 corona(vec3 o,vec3 d){
 // Looking away from the sun, the closest point of the ray is the eye itself.
 float ahead=dot(-o,d),b=max(0.,ahead);
 vec3 h=o+d*b;float gap=max(0.,length(h)-SUN);
 vec3 u=h/max(.001,length(h));
 float lick=n(u*15.+vec3(0.,0.,.05*sysTime))*.6+n(u*37.+vec3(.12*sysTime,0.,0.))*.4;
 float ray=n(u*7.+4.)*.6+n(u*23.)*.4;
 vec3 c=vec3(5.5,2.3,.40)*exp(-gap*(6.-5.*lick))*(.35+lick);
 c+=vec3(1.7,.34,.020)*exp(-gap*1.05)*(.25+1.2*ray)+vec3(1.,.17,.010)*.26*exp(-gap*.34)*(.6+.7*ray);
 c+=vec3(1.,.22,.03)*.014*exp(-gap*.10);
 if(gap>8.||ahead<0.)return c;
 vec3 X=normalize(cross(vec3(0.,1.,0.),-normalize(o))),Y=cross(-normalize(o),X);
 float phi=atan(dot(h,Y),-dot(h,X)),t=.05*sysTime;
 // How far the fire reaches out at this place of the edge.
 float reach=.5+1.3*n(vec3(phi*5.,t*.5,1.))+7.*exp(-sq((phi-1.06)/.20))+5.*exp(-sq((phi-.74)/.09))+3.6*exp(-sq((phi-.45)/.09))
  +1.6*exp(-sq((phi-.12)/.10))+2.2*exp(-sq((phi+.62)/.14))+3.*exp(-sq((phi-1.6)/.16));
 // The tongues bend and curl more the higher they rise.
 vec2 s=vec2(phi*SUN,gap);
 float sweep=min(gap,4.);
 s.x+=1.5*sweep*(n(vec3(s*vec2(.35,.30)-vec2(0.,t),3.))-.5)+.9*sweep*(n(vec3(s*vec2(.9,.75)-vec2(0.,1.6*t),13.))-.5);
 vec2 curl=vec2(n(vec3(s*1.15-vec2(0.,2.*t),23.)),n(vec3(s*1.15-vec2(0.,2.*t),43.)))-.5;
 vec2 k=s*vec2(1.05,.42)+1.9*curl;
 float a1=ridge(vec3(k-vec2(0.,1.2*t),5.)),a2=ridge(vec3(k*2.1-vec2(0.,2.2*t),15.)),a3=ridge(vec3(k*4.3-vec2(0.,3.5*t),25.));
 float strands=.62*pow(a1,9.)+.66*pow(a2,7.)*(.25+a1)+.46*pow(a3,5.)*(.15+a1*a2);
 float body=smoothstep(.40,.72,n(vec3(k*.8,33.))),high=gap/reach,fall=sat(1.-high);
 float fire=(strands*(.22+1.05*body)+.05*body)*fall;
 c+=mix(vec3(1.3,.11,.002),vec3(4.2,1.35,.10),sat(1.7*fire*fall))*fire*2.5;
 return c;
}
// Axis of each planet, and its turn in radians per second.
vec3 axis(int i){
 if(i==2)return vec3(.35,.90,.26);
 if(i==5)return normalize(vec3(-.20,.96,.13));
 if(i==6)return normalize(vec3(.62,.70,.34));
 if(i==7)return normalize(vec3(-.30,.92,.22));
 return normalize(vec3(.05,1.,.04));
}
// How much light reaches a point of the disc past the planets. Shadows widen with distance.
float shade(vec3 p){
 float light=1.;vec3 way=LAMP-p;float all=length(way);way/=all;
 for(int i=0;i<8;i++){
  vec3 c=sysBodies[i].xyz-p;float r=sysBodies[i].w,b=dot(c,way);
  if(b<0.)continue;
  float gap=length(c-way*b)-r,soft=.05*r+.045*b;
  float cut=smoothstep(-soft,soft,gap);
  // Far behind a planet its shadow fills with stray light.
  light*=mix(1.,cut,.93*exp(-b/(34.*r)));
  if(i==5){
   vec3 A=axis(5);float k=dot(c,A)/dot(way,A),x=length(way*k-c)/r;
   if(k>0.)light*=1.-.55*smoothstep(1.40,1.55,x)*(1.-smoothstep(2.35,2.50,x))*cut;
  }
 }
 return light;
}
// The disc of dust: brown and matt, drawn out into wisps, white-hot next to the sun.
// Alpha holds what it covers.
vec4 dust(vec3 p,float t,float slant){
 float r=length(p.xz);
 if(r>105.)return vec4(0.);
 // The wisps wind slowly outwards.
 float a=atan(p.z,p.x)+.42*log(max(r,1.)/SUN)-.0022*sysTime;vec2 e=vec2(cos(a),sin(a));
 // Seen at a flat angle a pixel covers more dust towards the horizon than sideways.
 float w=t*sysLens.y/res.y*mix(1.,1./max(.05,slant),abs(p.z)/max(r,1.));
 float w1=n(vec3(e*3.3,r*.13)),w2=n(vec3(e*9.+5.,r*.42)),w3=n(vec3(e*23.+2.,r*1.3));
 float x=r+4.2*(w1-.5)+(.45+.55*smoothstep(34.,16.,r))*(w2-.5)+.14*(w3-.5);
 float s1=n(vec3(e*5.,x*.6)),s2=mix(n(vec3(e*8.+3.,x*2.1)),.5,smoothstep(.15,.45,w)),s3=mix(n(vec3(e*16.+7.,x*6.)),.5,smoothstep(.05,.18,w)),s4=mix(n(vec3(e*30.+1.,x*17.)),.5,smoothstep(.018,.06,w)),s5=mix(n(vec3(e*52.+5.,x*43.)),.5,smoothstep(.007,.024,w));
 // Where the dust lies thin its finest streaks blur into each other.
 float calm=smoothstep(.36,.64,n(vec3(e*9.+21.,r*.31)));
 float veil=smoothstep(.29,.73,.22*s1+.20*s2+.30*s3+mix(.28,.16*s4+.12*s5,.30+.70*calm)-mix(.14,0.,.30+.70*calm));
 // Grit, so that the dust does not look like cloth.
 float speck=t*sysLens.y/res.y/max(.05,slant),grit=.5*mix(n(vec3(p.xz*3.1,6.)),.5,smoothstep(.10,.35,speck))+.5*mix(n(vec3(p.xz*9.5,16.)),.5,smoothstep(.035,.12,speck));
 veil=sat(veil+1.0*(grit-.5));
 // Fine threads gather in bundles instead of covering everything.
 float bundle=smoothstep(.46,.70,.65*n(vec3(e*7.+9.,x*.33))+.35*s2);
 float thread=(.13*pow(sat(1.36*(.35*s2+.65*s3)),11.)+.80*pow(sat(1.40*(.45*s3+.55*s4)),13.))*(.05+1.3*bundle*bundle)*(.35+.65*calm)
  +.75*pow(sat(1.38*(.45*s4+.55*s5)),12.)*(.12+bundle);
 float out_=max(0.,r-SUN),hot=exp(-out_/5.2),near=exp(-out_/9.5),far=exp(-out_/27.);
 vec3 c=mix(vec3(.028,.0190,.0140),vec3(.30,.120,.0400),near)*(.52+.70*veil*veil)*(.26+1.10*far+1.2*near);
 c+=mix(vec3(.40,.185,.075),vec3(1.9,.78,.19),near)*thread*(.45+1.1*grit)*(.12+1.0*far+2.2*near);
 // A broad arm of brighter dust sweeps through the foreground.
 float arm=exp(-sq((r-47.-5.*cos(a+.6)+6.*(w1-.5))/5.5))*smoothstep(-.6,.7,e.y);
 c+=vec3(.30,.115,.036)*arm*(.10*veil*veil+1.3*thread);
 // The belt is filled with finer dust than its rocks.
 float ring=exp(-sq((r-28.7)/1.5));
 c+=vec3(.20,.088,.034)*ring*(.05+.30*veil);
 float light=shade(p);
 c*=mix(.07,1.,light);
 c+=vec3(5.6,2.9,.85)*hot*(.10+.95*veil*veil+3.6*thread)*mix(.5,1.,light);
 // The rim of the disc is lost in haze.
 float edge=smoothstep(105.,62.,r)*smoothstep(-66.,-30.,p.z);
 return vec4(c,1.)*edge;
}
// Surface of planet i. q is the point on the turning body, L the light in the same frame.
vec3 ground(int i,vec3 q,vec3 L,float w,out float gloss,out vec3 glow){
 gloss=0.;glow=vec3(0.);
 float broad=fb(q*2.4+float(i)*7.,w*2.4),fine=fb(q*11.+broad*2.,w*11.);
 // Every planet needs up to three more noises. Asking for them in one place keeps the shader
 // short: each call is unrolled by the compiler, which would hold up the start.
 vec3 k=q,at=q*1.9+17.;float wa=1.9;
 if(i==1){k.xz=rot(1.5*abs(q.y))*k.xz;at=k*vec3(3.,5.,3.);wa=5.;}
 if(i==2){at=q*1.55+3.1;wa=1.55;}
 if(i==4){vec3 e=vec3(q.x*2.6,q.y*21.,q.z*2.6);at=e+2.4*vec3(n(e*.8+3.),n(e*.7+31.),n(e*.8+57.));wa=21.;}
 if(i==5){at=vec3(q.x*1.6,q.y*26.,q.z*1.6);wa=26.;}
 if(i==6){at=vec3(q.x*1.2,q.y*9.,q.z*1.2);wa=9.;}
 if(i==7){at=vec3(q.x*2.,q.y*15.,q.z*2.)+1.4*broad;wa=15.;}
 float first=fb(at,w*wa),second=.5,third=.5;
 vec2 spot=vec2(atan(q.z,q.x)+1.15,q.y+.365)/vec2(.27,.105);float eye=length(spot);bool red=i==4&&eye<2.2&&abs(spot.x)<6.;
 if(i==1||i==2||i==4||i==7){
  at=k*vec3(1.7,6.5,1.7)+1.5*first;wa=6.5;
  if(i==2){at=q*vec3(2.6,5.2,2.6)+2.6*n(q*2.2+9.);wa=5.2;}
  if(i==4){at=vec3(q.x*7.,q.y*46.,q.z*7.)+3.*first;wa=46.;}
  if(i==7){at=vec3(q.x*3.4,q.y*30.,q.z*3.4)+7.;wa=30.;}
  second=fb(at,w*wa);
 }
 if(i==2||red){
  at=q*17.;wa=17.;
  if(red){at=vec3(rot(4.*exp(-eye*1.4))*spot*3.,8.);wa=20.;}
  third=fb(at,w*wa);
 }
 // Relief of the rocky ones: a broad map, and a finer one for Mercury and Mars.
 float grown=1.;
 if(i==0||i==2||i==3){
  vec3 set=i==0?vec3(2.,.95,.055):i==2?vec3(0.,.62,.018):vec3(3.,.80,.040);
  vec4 a=wrapped(set.x,q,set.y,w),b=vec4(0.);
  if(i!=2)b=wrapped(2.,i==0?q.yzx+.4:q.zxy,i==0?.33:.52,w)*(i==0?.5:.55);
  grown=raised(q,a.yzw+b.yzw,L,set.z);
 }
 if(i==0){
  vec3 c=mix(vec3(.12,.058,.023),vec3(.52,.30,.135),sat(.55*broad+.65*fine));
  float rays=smoothstep(.72,.80,n(q*5.+2.));
  return (c+.16*rays*fine)*grown;
 }
 if(i==1){
  return mix(vec3(.22,.050,.006),vec3(.80,.31,.060),smoothstep(.30,.66,second+.16*(fine-.5)));
 }
 if(i==2){
  float cont=first,land=smoothstep(.485,.515,cont+.16*(fine-.5));
  float cold=smoothstep(.80,.93,abs(q.y)+.10*(fine-.5)),dry=smoothstep(.42,.60,n(q*3.1+5.)+.35*(.42-abs(abs(q.y)-.33)));
  vec3 sea=mix(vec3(.0025,.020,.16),vec3(.006,.075,.30),smoothstep(.40,.49,cont));
  vec3 soil=mix(vec3(.030,.055,.012),vec3(.25,.125,.040),dry)*(.62+.8*fine);
  soil*=grown;
  vec3 c=mix(mix(sea,soil,land),vec3(.80,.85,.90),cold);
  float before=c.b;c=mix(c,vec3(.86,.89,.93),smoothstep(.54,.74,second+.22*(third-.5))*.70);
  gloss=(1.-land)*(1.-cold)*(1.-smoothstep(.02,.3,abs(c.b-before)));
  // Cities glow on the night side.
  float night=smoothstep(.10,-.16,dot(q,L));
  glow=vec3(1.,.55,.19)*night*land*(1.-cold)*mix(pow(sat(1.5*n(q*46.)-.38),4.),.012,smoothstep(.006,.03,w))*(.3+dry)*4.*(1.-smoothstep(.02,.3,abs(c.b-before)));
  return c;
 }
 if(i==3){
  float dark=smoothstep(.50,.63,first+.14*(fine-.5));
  vec3 c=mix(vec3(.30,.046,.0060),vec3(.55,.125,.022),smoothstep(.3,.7,fine));
  c=mix(c,vec3(.10,.018,.004),.82*dark);
  float canyon=1.-smoothstep(.0,.045,abs(q.y+.09+.10*(broad-.5)));
  c*=1.-.30*canyon*smoothstep(.45,.85,q.x)*fine*1.6;
  c*=grown;
  return mix(c,vec3(.93,.90,.87),smoothstep(.885,.915,abs(q.y)+.05*(fine-.5)));
 }
 if(i==4){
  // Belts and zones, torn into eddies where they rub against each other.
  float y=q.y,eddy=first,roll=second;
  float yy=y+.060*(eddy-.5)+.030*(roll-.5);
  // Two wide rusty belts beside the equator, thinner ones towards the poles.
  float belt=1.05*exp(-sq((yy-.12)/.080))+1.05*exp(-sq((yy+.27)/.085))+.75*exp(-sq((yy-.40)/.045))+.8*exp(-sq((yy+.52)/.045))+.8*exp(-sq((yy-.60)/.06))+.7*exp(-sq((yy+.70)/.05))+.45*exp(-sq((yy+.06)/.014))+.35*exp(-sq((yy-.27)/.010));
  belt*=.70+1.3*(roll-.4);
  vec3 c=mix(vec3(.78,.64,.49),vec3(.30,.056,.0070),smoothstep(.08,.50,belt+.45*(eddy-.5)));
  c=mix(c,vec3(.16,.026,.003),.75*smoothstep(.95,1.3,belt));
  c=mix(c,vec3(.50,.22,.075),.42*smoothstep(.42,.75,n(vec3(1.,yy*14.,4.))));
  c*=.80+.42*roll;
  c=mix(c,vec3(.20,.135,.085),smoothstep(.62,.95,abs(y)));
  if(red)c=mix(c,mix(vec3(.78,.60,.40),vec3(.50,.095,.018),smoothstep(1.12,.72,eye))*(.72+.55*third),1.-smoothstep(1.05,1.45,eye));
  return c;
 }
 if(i==5){
  float eddy=first,yy=q.y+.010*(eddy-.5);
  float zone=.10+.85*n(vec3(3.,yy*9.,1.))+.30*(n(vec3(7.,yy*31.,2.))-.5);
  vec3 c=mix(vec3(.42,.17,.045),vec3(.90,.52,.20),sat(zone+.5*(eddy-.5)));
  return mix(c,vec3(.32,.20,.095),smoothstep(.80,1.,abs(q.y)));
 }
 if(i==6){
  return mix(vec3(.090,.22,.26),vec3(.21,.40,.44),smoothstep(.22,.80,first*.5+.42*(.5+.5*q.y)+.08));
 }
 vec3 c=mix(vec3(.0030,.010,.18),vec3(.018,.070,.85),smoothstep(.28,.70,first*.6+.4*(.5+.5*sin(q.y*11.+3.*broad))));
 float wisps=pow(sat(1.45*second-.32),5.);
 c+=vec3(.40,.55,.90)*wisps*1.1;
 vec2 s=vec2(atan(q.z,q.x)+1.25,q.y+.30)/vec2(.30,.115);
 return c*(1.-.62*exp(-dot(s,s)*1.3));
}
vec3 air(int i){
 if(i==1)return vec3(.95,.66,.30);
 if(i==2)return vec3(.16,.46,1.);
 if(i==3)return vec3(.80,.40,.22);
 if(i==4||i==5)return vec3(.62,.44,.26);
 if(i==6)return vec3(.32,.74,.88);
 if(i==7)return vec3(.12,.34,1.);
 return vec3(0.);
}
vec4 rings(int i,vec3 d,vec3 c,float r,out float t){
 vec3 A=axis(i);t=dot(c-sysEye,A)/dot(d,A);
 if(t<0.){t=1e6;return vec4(0.);}
 vec3 q=sysEye+t*d-c;float x=length(q)/r,w=t*sysLens.y/res.y/r/max(.12,abs(dot(d,A)));
 if(i==5)x/=RINGS;
 if(x<1.15||x>2.2)return vec4(0.);
 vec3 L=normalize(normalize(-c+vec3(0.,5.,0.))+.40*normalize(sysEye-c));
 // Shadow of the planet on its rings.
 float along=dot(q,-L),off=length(q+L*along);
 float lit_=along>0.?mix(.12,1.,smoothstep(.86*r,1.08*r,off)):1.;
 if(i==6){
  float line=max(.006,w);
  float e=.4*exp(-sq((x-1.95)/line))*min(1.,.012/line)+.12*exp(-sq((x-1.72)/line))*min(1.,.012/line);
  return vec4(vec3(.62,.72,.76)*lit_*e,e*.7);
 }
 float f1=n(vec3(x*31.,2.,3.)),f2=mix(n(vec3(x*96.,5.,1.)),.5,smoothstep(.004,.014,w)),f3=mix(n(vec3(x*310.,9.,4.)),.5,smoothstep(.0012,.0045,w));
 float body=smoothstep(1.20,1.28,x)*(1.-smoothstep(2.02,2.06,x));
 float dens=body*mix(.28,.94,smoothstep(1.42,1.50,x))*(.42+.55*f1+.38*(f2-.5)+.30*(f3-.5));
 dens*=1.-.93*exp(-sq((x-1.80)/max(.020,w)));dens*=1.-.55*exp(-sq((x-1.965)/max(.007,w)));
 dens=sat(1.4*dens);
 vec3 tint=mix(vec3(.26,.135,.055),vec3(.72,.44,.20),sat(.2+.9*f2*f1+.25*f3));
 return vec4(tint*1.18*lit_*dens,dens);
}
void main(){
 vec3 ray=normalize(vec3((st-.5)*sysLens,-1.)),d=normalize(sysView*ray);
 float pixel=sysLens.y/res.y,closest=FAR*.9;
 vec3 col=heavens(d);
 vec2 s=meet(sysEye,d,SUN);
 float b=dot(-sysEye,d);vec3 h=sysEye+d*b;
 vec3 flare=corona(sysEye,d);
 float face=b>0.?smoothstep(SUN+.5,SUN-.5,length(h)):0.;
 if(b>0.){
  float edge=sat(.5+(SUN-length(h))/(b*pixel));
  if(edge>0.){
   float t=s.y>0.?s.x:b;vec3 N=normalize(sysEye+t*d);
   col=mix(col+flare,photosphere(N,sat(dot(N,-d)),t*pixel/SUN),edge);
   if(edge>.5)closest=t;
   flare=vec3(0.);
  }
 }
 col+=flare;
 vec4 sheet=vec4(0.);
 float level=(PLANE-sysEye.y)/d.y;
 // The face of the sun shines through the dust in front of it.
 if(level>0.&&level<closest)sheet=dust(sysEye+level*d,level,abs(d.y))*(1.-face);
 col=col*(1.-sheet.a)+sheet.rgb;
 // Sparks glitter in the dust.
 vec2 q0=chart(d);float px=sysLens.x/(res.x*SPREAD),grains;
 // Slanted and in two sizes, so the swarms do not show the squares of the noise.
 vec3 swarm=vec3(rot(.62)*q0*7.,4.*q0.x-5.*q0.y+31.);
 grains=smoothstep(.40,.70,.58*n(swarm)+.42*n(swarm.zxy*2.3+7.));
 col+=(starfield(q0+9.1,60.,.006+.09*grains*grains,.16,px)+starfield(q0*rot(.4)+2.3,170.,.03+.30*grains,.10,px))*vec3(.62,.36,.18)*sheet.a*(.15+1.2*grains*grains);
 // Find the planet in front first. Its surface is the expensive part and is worked out once.
 int id=-1,hits=0;float edge=0.,near=1e6;
 for(int i=0;i<8;i++){
  vec3 o=sysEye-sysBodies[i].xyz;float u=dot(-o,d);
  if(u<0.)continue;
  float gap=length(o+d*u)-sysBodies[i].w,cover=sat(.5-gap/(u*pixel));
  if(cover<=0.)continue;
  hits++;
  if(u<near&&(id<0||gap<0.||edge<.5)){id=i;near=u;edge=cover;}
 }
 if(hits>1)edge=1.;
 vec3 before=vec3(0.),after=vec3(0.);
 for(int i=1;i<8;i++){
  vec3 c=sysBodies[i].xyz,o=sysEye-c;float r=sysBodies[i].w,u=dot(-o,d),gap=length(o+d*u)-r;
  if(u<0.||gap<0.||gap>r)continue;
  float facing=dot(normalize(o+d*u),normalize(normalize(-c+vec3(0.,5.,0.))+.40*normalize(o)));
  vec3 a=air(i)*smoothstep(-.25,.7,facing)*(.30*exp(-gap/(.022*r))+.035*exp(-gap/(.10*r)));
  if(u<near)after+=a;else before+=a;
 }
 col+=before;
 float t5,t6;vec4 band5=rings(5,d,sysBodies[5].xyz,sysBodies[5].w,t5),band6=rings(6,d,sysBodies[6].xyz,sysBodies[6].w,t6);
 if(t5>near)col=col*(1.-band5.a)+band5.rgb;
 if(t6>near)col=col*(1.-band6.a)+band6.rgb;
 if(id>=0){
  vec3 c=sysBodies[id].xyz,o=sysEye-c;float r=sysBodies[id].w;
  // Some of the light comes from the side of the viewer, or half of every planet would be lost.
  vec3 L=normalize(normalize(-c+vec3(0.,5.,0.))+.40*normalize(o)),A=axis(id);
  vec2 m=meet(o,d,r);float t=m.y>0.?m.x:near;
  vec3 N=normalize(o+t*d),V=-d,B=normalize(cross(A,vec3(0.,0.,1.))),C=cross(B,A);
  mat3 frame=mat3(B,A,C);
  float mu=max(.04,dot(N,V)),turn=sysTime*(id==4||id==5?.034:id==1?-.012:.022)+vec4(.4,1.,2.2,.7)[id&3]*float(id+1);
  vec3 q=N*frame,l=L*frame;q.xz=rot(turn)*q.xz;l.xz=rot(turn)*l.xz;
  float gloss;vec3 glow,skin=ground(id,q,l,t*pixel/(r*mu),gloss,glow);
  // The sun is large and near, so day fades softly into night.
  float nl=dot(N,L),day=smoothstep(-.12,.42,nl)*max(.05,.20+.90*nl);
  vec3 sun=vec3(1.55,1.20,.88)*mix(1.9,1.,smoothstep(14.,33.,length(c)));
  if(id==5){
   // Shadow of the rings on Saturn.
   float k=dot(-(o+t*d),A)/dot(L,A),x=length(o+t*d+L*k)/(r*RINGS);
   if(k>0.)day*=1.-.72*smoothstep(1.22,1.30,x)*(1.-smoothstep(2.,2.06,x))*(1.-.8*exp(-sq((x-1.80)/.03)));
  }
  vec3 lit3=skin*(sun*day+vec3(.006,.006,.008)+vec3(.030,.013,.005)*sat(.5-.5*N.y))+glow;
  float shine=sat(dot(N,normalize(L+V)));
  lit3+=sun*vec3(1.,.86,.66)*gloss*(.55*pow(shine,60.)+.10*pow(shine,9.))*smoothstep(0.,.2,nl);
  lit3+=air(id)*pow(1.-mu,2.8)*(.01+.55*smoothstep(-.10,.75,nl));
  col=mix(col,lit3,edge);
  if(edge>.5&&t<closest)closest=t;
 }
 col+=after;
 if(t5<=near){col=col*(1.-band5.a)+band5.rgb;if(band5.a>.5)closest=min(closest,t5);}
 if(t6<=near)col=col*(1.-band6.a)+band6.rgb;
 float viewZ=max(NEAR,-ray.z*closest);
 gl_FragDepth=FAR/(FAR-NEAR)*(1.-NEAR/viewZ);
 // Faint light sinks towards black, so the dust keeps its depth.
 col=max(col,vec3(0.));float l=dot(col,vec3(.3,.6,.1));
 gl_FragColor=vec4(col*l/(l+.0015),1.);
}
