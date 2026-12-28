varying vec2 st;
uniform vec2 res;
uniform sampler2D sky,noise;
uniform highp sampler3D turbulence;
uniform float streamClock,flowNoise,streamWidth,branching,time,yaw,zoom,tilt,bank,fx[12],skyMix,cloudMass,galaxyTilt,skyHeight,glowPower;
uniform vec4 ascent;
uniform vec2 beacon;
uniform int tier;
mat2 turn(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float field(vec3 p){return textureLod(turbulence,(p+.5)/96.,0.).r;}
float mist(vec3 p){
 float v=0.,w=.51;
 for(int i=0;i<5;i++){v+=field(p)*w;p=p.yzx*2.08+15.2;w*=.498;}
 return v;
}
float sq(float x){return x*x;}
void main(){
 vec2 screen=(st-.5)*res/res.y;
 float t=time;
 vec3 ray=normalize(vec3(screen,1.));ray.xz=turn(.21*yaw)*ray.xz;
 vec2 stars=vec2(atan(ray.x,ray.z)*.159155+.5,asin(ray.y)*.31831+.5);
 vec3 dust=texture2D(sky,stars).rgb*.69;
 float ice=fx[3]+fx[4];
 vec3 gold=mix(vec3(1.,.51,.24),vec3(.11,.76,1.),ice);
 gold=mix(gold,vec3(1.,.66,.19),fx[5]);
 vec3 violet=mix(vec3(.26,.12,.43),vec3(.02,.23,.47),ice);
 float ang=galaxyTilt*.017453+.19*bank+.055*sin(yaw);
 vec2 p=turn(-ang)*(screen-(beacon-vec2(ascent.x*(beacon.x+.076*fx[1]+.018*sin(time*.15)),ascent.y))/max(.05,1.-ascent.x));
 float span=(.47+.086*zoom)*(1.+ascent.x*1.1-.27*ascent.z);
 float incline=mix(.245+.12*abs(sin(tilt)),.82,ascent.z);
 vec2 disc=vec2(p.x,p.y/incline)/span;
 float r=length(disc);
 vec2 q=turn(yaw*.23-.074*t+2.55*log(r+.14))*disc;
 float cloud=mist(vec3(q*4.8,t*.044));
 float phase=atan(q.y,q.x)*3.+cloud*4.;
 float arm=pow(.5+.5*cos(phase),3.);
 float detail=mist(vec3(q*22.+cloud*3.,t*.11));
 float grit=field(vec3(q*156.,t*.17));
 float rim=exp(-sq((r-.7)/.34));
 vec3 col=dust+vec3(.002,.0017,.008)+violet*.066*mist(vec3(screen*4.,t*.017));
 float density=exp(5.*(detail-.52)+2.4*(cloud-.5));
 col+=mix(gold,vec3(.18,.48,.93),smoothstep(.15,1.2,r))*(.44*arm+.074)*density*exp(-r*r);
 col+=vec3(.69,.81,1.)*pow(grit,10.)*rim*(.7+3.*arm);
 col+=gold*(1.3*exp(-r*5.)+.047*rim);
 // Finite gas layer along the underside of the rotating spiral.
 float depth=p.y/span;
 if(abs(depth)<.63&&abs(p.x)<span*1.68&&cloudMass>.0){
  int layers=tier==0?12:(tier==1?22:32);
  vec3 fog=vec3(0.);float trans=1.;
  for(int j=0;j<32;j++){
   if(j>=layers)break;
   float z=(float(j)+.5)/float(layers)*2.6-1.3;
   vec2 plane=vec2(p.x/span,z);
   float rad=length(plane);
   if(rad>1.3)continue;
   vec2 spiral=turn(.72*log(rad+.32)+.15*yaw-.046*t)*plane;
   float y=depth+z*incline;
   vec3 uv=vec3(spiral,y*1.25)*6.;
   float h=field(uv+3.)-.5;
   float mask=exp(-sq((y+.054+h*.13)/.098))*(1.-smoothstep(.85,1.3,rad));
   float m=mist(uv*1.82+1.7*h);
   float puff=mask*exp(8.*(m-.51))*cloudMass;
   float opacity=1.-exp(-puff*4./float(layers));
   float rimLight=pow(m,3.)*2.2*(.33+arm);
   vec3 glow=mix(violet,gold,.52+.45*sin(rad*5.))*(.025+rimLight)*(.52+exp(-rad*2.));
   fog+=glow*opacity*trans;trans*=1.-opacity;
  }
  col=col*trans+fog;
 }
 float core=length(p);
 float jet=abs(p.x+.012*sin(13.*p.y+t*.41)+.023*sin(7.*p.y+t*.21)*p.y);
 float plume=exp(-jet*94.)+exp(-jet*22.)*.14;
 col+=gold*(1.-ascent.z)*smoothstep(-.012,.03,p.y)*plume*exp(-5.*p.y)*(.24+1.2*cloud);
 col+=gold*(exp(-core*29.)*2.4+exp(-core*9.)*.22)*glowPower;
 float tree=fx[5]*(1.-ascent.z);
 col=mix(col,dust*.65+(col-dust)*smoothstep(-.17,.056,p.y)*.48,tree*.91);
 if(fx[4]>.001){
  vec3 veil=vec3(0.);
  for(int j=0;j<3;j++){
   float layer=float(j);
   float a=(screen.x-beacon.x)*6.7/streamWidth+layer*2.8+time*.21;
   float m=mist(vec3(a*.77,layer*5.,time*.071));
   float x=a+flowNoise*(m-.5)*1.47;
   // Low, gentle hems: high arches would read as dark domes in front of the light.
   float foot=-.030+.052*layer+.026*sin(x*1.13+layer)+branching*.015*sin(x*2.97+time*.17);
   float height=(screen.y-foot-ascent.y*.2);
   float streak=mist(vec3(x*23.+height*3.,height*1.7+streamClock*.2,layer*6.));
   float fold=.30+1.5*smoothstep(.34,.66,mist(vec3(x*.9+40.,layer*9.,time*.05)));
   float shine=exp(-abs(height)*(4.6+1.3*layer))*smoothstep(-.044,.03,height)*(.22+pow(streak,3.)*5.)*fold;
   vec3 glow=mix(vec3(.015,.95,.52),vec3(.39,.066,.98),smoothstep(.02,.33,height+.07*sin(x)));
   veil+=mix(glow,vec3(.62,.10,.62),.25*(1.-smoothstep(-.034,.004,height)))*shine;
  }
  col=mix(col,dust*.73+.053*col+veil*glowPower*.36,fx[4]*(1.-ascent.z));
 }
 float crossing=ascent.w*mist(vec3(screen*4.7,time*.11));
 col=mix(col,gold*.61+violet*.52,clamp(crossing*1.55,0.,1.));
 gl_FragColor=vec4(col,skyMix);
}
