// Displacement maps, computed once on the graphics card. All of them repeat without a seam:
// the octaves are turned and scaled by integer matrices, which map the lattice onto itself.
// 0 mountains with gullies, 1 dunes, 2 craters, 3 worn hills
// 4 fractured rock, 5 sand ripples, 6 wind-pressed snow, 7 crust of cooled lava
uniform highp sampler2D heights;
uniform sampler2D noise;
varying vec2 st;
const mat2 TURN=mat2(2.,1.,-1.,2.);
float sat(float v){return clamp(v,0.,1.);}
vec2 hash(ivec2 c,int period,int seed){
 c=(c+period*8)%period+seed*ivec2(37,101);
 return vec2(texelFetch(noise,c&511,0).r,texelFetch(noise,(c+ivec2(193,71))&511,0).r);
}
// Gradient noise in x, its slope in yz.
vec3 wave(vec2 p,int period,int seed){
 ivec2 i=ivec2(floor(p));vec2 f=fract(p);
 vec2 u=f*f*f*(f*(f*6.-15.)+10.),du=30.*f*f*(f*(f-2.)+1.);
 vec2 a=hash(i,period,seed)*2.-1.,b=hash(i+ivec2(1,0),period,seed)*2.-1.;
 vec2 c=hash(i+ivec2(0,1),period,seed)*2.-1.,d=hash(i+1,period,seed)*2.-1.;
 float va=dot(a,f),vb=dot(b,f-vec2(1.,0.)),vc=dot(c,f-vec2(0.,1.)),vd=dot(d,f-1.);
 float k=va-vb-vc+vd;
 return vec3(va+u.x*(vb-va)+u.y*(vc-va)+u.x*u.y*k,
  a+u.x*(b-a)+u.y*(c-a)+u.x*u.y*(a-b-c+d)+du*(u.yx*k+vec2(vb,vc)-va));
}
float fbm(vec2 p,int period,int seed,int octaves,float gain){
 float v=0.,w=1.,sum=0.;
 for(int i=0;i<octaves;i++){v+=w*wave(p,period,seed+i).x;sum+=w;p=TURN*p;w*=gain;}
 return .5+.72*v/sum;
}
// Sharp crests, with less detail on slopes that are already steep.
vec3 crests(vec2 p,int period,int seed,int octaves,float wear){
 float v=0.,w=.5;vec2 slope=vec2(0.);mat2 back=mat2(1.);
 for(int i=0;i<octaves;i++){
  vec3 n=wave(p,period,seed+i);
  // Slightly rounded, or the slope would jump at the crest and tear the finer layers apart.
  float a=sqrt(n.x*n.x+.0016),r=1.-a*1.9;
  vec2 g=-n.x/a*3.8*r*(n.yz*back);
  slope+=w*g;v+=w*r*r/(1.+wear*dot(slope,slope));
  p=TURN*p;back=TURN*back;w*=.46;
 }
 return vec3(v,slope);
}
// Water runs downhill: stripes across the slope inside overlapping cells become gullies.
vec3 gullies(vec2 p,vec2 along,int period,int seed){
 ivec2 cell=ivec2(floor(p));vec2 f=fract(p);
 vec3 v=vec3(0.);float sum=0.;
 for(int x=-2;x<=2;x++)for(int y=-2;y<=2;y++){
  vec2 o=vec2(x,y),d=f-o-hash(cell+ivec2(x,y),period,seed)*.7;
  float w=exp(-dot(d,d)*2.2),phase=dot(d,along)*6.2832;
  v+=vec3(cos(phase),-sin(phase)*along)*w;sum+=w;
 }
 return v/sum;
}
// Nearest and second nearest point, and a random value of the cell.
vec3 cells(vec2 p,int period,int seed){
 ivec2 cell=ivec2(floor(p));vec2 f=fract(p);
 float a=9.,b=9.,id=0.;
 for(int x=-2;x<=2;x++)for(int y=-2;y<=2;y++){
  ivec2 c=cell+ivec2(x,y);vec2 h=hash(c,period,seed);
  vec2 d=vec2(x,y)+h*.86+.07-f;float r=dot(d,d);
  if(r<a){b=a;a=r;id=hash(c,period,seed+91).x;}else b=min(b,r);
 }
 return vec3(sqrt(a),sqrt(b),id);
}
float eroded(vec2 uv,int base,int seed,float wear,float depth){
 vec3 h=crests(uv*float(base),base,seed,3,wear);
 float v=h.x,w=depth,f=4.;
 vec2 slope=h.yz;
 int period=base*4;
 for(int i=0;i<5;i++){
  vec2 along=vec2(-slope.y,slope.x);
  along*=1.05/max(.55,length(along));
  vec3 g=gullies(uv*float(period),along,period,seed+20+i);
  // Valley floors and crests stay smooth, the flanks are cut deepest.
  float cut=w*smoothstep(.04,.40,v)*smoothstep(.12,.8,length(h.yz));
  v+=cut*g.x;slope+=cut*f*6.28*g.yz;
  w*=.47;period*=2;f*=2.;
 }
 return v;
}
float craters(vec2 uv,float share){
 float v=0.,w=.34;int period=4;
 for(int i=0;i<4;i++){
  vec2 p=uv*float(period);ivec2 cell=ivec2(floor(p));vec2 f=fract(p);
  float uneven=.05*wave(uv*float(period*6),period*6,73+i).x;
  for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){
   ivec2 c=cell+ivec2(x,y);vec2 h=hash(c,period,70+i),k=hash(c,period,80+i);
   if(k.x>share)continue;
   float size=mix(.16,.46,k.y*k.y),r=length(vec2(x,y)+.5+(h-.5)*.8-f)/size+uneven;
   float bowl=min(0.,r*r*1.25-1.)*.75,rim=.42*exp(-pow(abs(r-1.)*4.2,2.));
   v+=w*size*(bowl+rim+.12*(1.-smoothstep(1.,2.,r)))*smoothstep(2.1,1.7,r);
  }
  w*=.47;period=period*5/2+1;
 }
 return v;
}
float dunes(vec2 uv,vec2 dir,float bend,int seed){
 float phase=dot(uv,dir)+bend*(wave(uv*3.,3,seed).x+.42*wave(uv*7.,7,seed+1).x+.13*wave(uv*19.,19,seed+2).x);
 float t=fract(phase),k=.74;
 // A long rise on the windward side, a short fall behind the crest.
 float rise=pow(sin(1.5708*sat(t/k)),1.6),lee=1.-smoothstep(0.,1.,sat((t-k)/(1.-k)));
 return min(rise,lee);
}
#ifdef HEIGHT
float height(vec2 uv){
 #if LAYER==0
 return .95*eroded(uv,3,3,.10,.042);
 #elif LAYER==1
  float large=dunes(uv,vec2(1.,6.),1.6,5),swell=.35+.65*smoothstep(.3,.72,fbm(uv*3.,3,41,2,.5));
  float small=dunes(uv,vec2(-7.,19.),2.1,11);
  return large*swell*.86+small*.085*(1.-.6*large)+.03*fbm(uv*24.,24,17,3,.5);
 #elif LAYER==2
  float v=.46+.34*(fbm(uv*3.,3,61,7,.52)-.5)+craters(uv,.62);
  return v;
 #elif LAYER==3
 return .74*eroded(uv,3,131,.40,.030)+.09*fbm(uv*9.,9,140,5,.45);
 #elif LAYER==4
  vec2 q=uv+.012*vec2(wave(uv*12.,12,161).x,wave(uv*12.,12,162).x);
  vec3 c=cells(q*9.,9,151),d=cells(q*27.,27,152);
  float v=.42*c.z+.20*d.z;
  v+=.30*crests(uv*6.,6,155,6,.1).x;
  v-=.22*exp(-(c.y-c.x)*22.)+.10*exp(-(d.y-d.x)*15.);
  return sat(.16+.82*v);
 #elif LAYER==5
  float a=dunes(uv,vec2(4.,29.),1.5,171),b=dunes(uv,vec2(-9.,53.),1.9,175);
  return .16+.52*a*(.55+.45*fbm(uv*5.,5,178,2,.5))+.10*b+.24*fbm(uv*90.,90,179,3,.6);
 #elif LAYER==6
  // Stretched along the wind, with a sharp edge on one side.
  float drift=.55*dunes(uv,vec2(9.,3.),2.6,181)+.22*dunes(uv,vec2(23.,-7.),2.2,185);
  return .22+.5*drift*fbm(uv*4.,4,195,3,.5)*1.4+.20*fbm(uv*14.,14,196,5,.5);
 #else
 vec2 q=uv+.02*vec2(wave(uv*9.,9,201).x,wave(uv*9.,9,202).x);
 vec3 c=cells(q*7.,7,203),d=cells(q*21.,21,204),b=cells(uv*64.,64,205);
 float gap=c.y-c.x,small=d.y-d.x;
 float plate=.40+.28*c.z+.12*smoothstep(.0,.6,gap)+.14*crests(uv*11.,11,207,4,.1).x-.10*exp(-small*18.)-.07*smoothstep(.32,.1,b.x)*step(.55,b.z);
 return plate*smoothstep(.0,.20,gap);
 #endif
}
// Without float targets the height is spread over three bytes and the slope is squeezed into two.
void main(){
 float h=height(st);
 #ifdef COARSE
 vec3 parts=fract(clamp(h*.5,0.,.9999)*vec3(1.,255.,65025.));
 gl_FragColor=vec4(parts-parts.yzz*vec3(1./255.,1./255.,0.),1.);
 #else
 gl_FragColor=vec4(h,0.,0.,1.);
 #endif
}
#else
float stored(ivec2 at){
 vec4 v=texelFetch(heights,at,0);
 #ifdef COARSE
 return 2.*dot(v.rgb,vec3(1.,1./255.,1./65025.));
 #else
 return v.r;
 #endif
}
// Height, slope along both axes per repeat, and how far a place lies in the open.
void main(){
 ivec2 at=ivec2(gl_FragCoord.xy),size=textureSize(heights,0);
 #define AT(x,y) stored((at+ivec2(x,y)+size)%size)
 float h=AT(0,0),k=float(size.x)*.125;
 vec2 slope=k*vec2(2.*(AT(1,0)-AT(-1,0))+AT(1,1)-AT(-1,1)+AT(1,-1)-AT(-1,-1),2.*(AT(0,1)-AT(0,-1))+AT(1,1)-AT(1,-1)+AT(-1,1)-AT(-1,-1));
 float open=0.,sum=0.;
 for(int i=0;i<24;i++){
  float r=float(size.x)*.004*pow(1.17,float(i)),a=2.39996*float(i);
  ivec2 o=ivec2(round(r*vec2(cos(a),sin(a))));
  // Light is lost under everything that rises above the place itself.
  float rise=(AT(o.x,o.y)-h)*float(size.x)/r;
  open+=1./sqrt(1.+max(0.,rise)*max(0.,rise)*.05);sum+=1.;
 }
 #ifdef COARSE
 gl_FragColor=vec4(h*.5,.5+.5*slope/(4.+abs(slope)),open/sum);
 #else
 gl_FragColor=vec4(h,slope,open/sum);
 #endif
}
#endif
