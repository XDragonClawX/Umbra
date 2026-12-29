// Terrain, crystals and debris of the flight. KIND is the number of the world. The mesh gives
// the large shape, the displacement maps move its vertices and carve everything finer.
uniform vec3 side,forward,center;
//LIGHT
vec4 stack(vec4 a,float layer,vec2 p,float tile,float amount,float pixel){
 vec4 r=relief(layer,p/tile+layer*.31,pixel/tile);
 return vec4(a.x+amount*r.x,a.yz+amount/tile*r.yz,a.w*mix(1.,r.w,min(1.,9.*amount/tile)));
}
// The valley along the flight path keeps its mesh, so nothing rises into the path.
float wall(vec2 p){return smoothstep(9.,26.,abs(p.x))*(1.-smoothstep(54.,74.,length(p)));}
vec4 massif(vec2 p,float pixel){
 float w=wall(p);
#if KIND==4
 return stack(vec4(0.,0.,0.,1.),0.,p,47.,8.5*w,pixel);
#elif KIND==9
 return stack(vec4(0.,0.,0.,1.),1.,p,36.,2.6*w,pixel);
#elif KIND==7
 return stack(vec4(0.,0.,0.,1.),3.,p,41.,5.5*w,pixel);
#else
 return stack(vec4(0.,0.,0.,1.),0.,p,43.,6.5*w,pixel);
#endif
}
#ifdef VERTEX
varying vec3 point,face;
#ifdef INSTANCED
varying mat3 frame;
varying vec3 local;
varying float seed;
#endif
void main(){
 vec3 p=position,N=normal;
 #ifdef INSTANCED
 mat3 m=mat3(instanceMatrix);
 seed=fract(dot(instanceMatrix[3].xyz,vec3(.137,.291,.173)));
 vec3 scale=vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2]));
 frame=mat3(m[0]/scale.x,m[1]/scale.y,m[2]/scale.z);
 #if KIND!=8
 // Every stone is broken along planes of its own and worn by the map of fractured rock.
 float cut=1.;
 for(int i=0;i<9;i++){
  float k=float(i)+seed*57.;
  vec3 w=normalize(fract(sin(vec3(k,k+1.7,k+3.1)*vec3(12.99,78.23,37.72))*437.58)-.5);
  cut=min(cut,(.46+.34*fract(sin(k*91.7)*437.5))/max(.05,dot(p,w)));
 }
 p*=cut*(.86+.14*wrapped(4.,p+seed*9.,3.4,.03).x);
 #endif
 local=p;
 p=(instanceMatrix*vec4(p,1.)).xyz;N=frame*N;
 #else
 p+=normalize(p)*massif(vec2(dot(p,side),dot(p,forward)),.4).x;
 #endif
 point=(modelMatrix*vec4(p,1.)).xyz;
 face=normalize(mat3(modelMatrix)*N);
 gl_Position=projectionMatrix*viewMatrix*vec4(point,1.);
}
#else
varying vec3 point,face;
#ifdef INSTANCED
varying mat3 frame;
varying vec3 local;
varying float seed;
#endif
uniform vec3 tint,sun;
uniform vec2 res;
uniform int tier;
uniform highp sampler3D turbulence;
float n(vec3 p){return textureLod(turbulence,p/96.,0.).r;}
float sat(float v){return clamp(v,0.,1.);}
// Everything large enough to cast a shadow, and then the finest layer on top.
vec4 ledges(vec2 p,float pixel){
 vec4 g=massif(p,pixel);
 float w=wall(p);
#if KIND==4
 return stack(g,0.,p.yx,13.,.35+1.1*w,pixel);
#elif KIND==9
 return stack(g,1.,p.yx*vec2(1.,-1.),13.,.42,pixel);
#elif KIND==7
 return stack(g,3.,p.yx,9.,.75,pixel);
#elif KIND==8
 return stack(g,0.,p.yx,15.,.6+.9*w,pixel);
#else
 g=stack(g,0.,p.yx,14.,.5+1.2*w,pixel);
 return stack(g,4.,p.yx,10.,.55*w,pixel);
#endif
}
vec4 carved(vec4 g,vec2 p,float pixel){
#if KIND==4
 return stack(g,6.,p,5.2,.20,pixel);
#elif KIND==9
 return stack(g,5.,p,3.1,.030,pixel);
#elif KIND==7
 return stack(g,7.,p,3.4,.075,pixel);
#elif KIND==8
 return stack(g,4.,p,5.6,.17,pixel);
#else
 return stack(g,4.,p,2.9,.07,pixel);
#endif
}
void main(){
 vec3 q=point-center,L=normalize(sun-point),V=normalize(cameraPosition-point),up=normalize(q);
 vec3 N=normalize(face);
 float dist=distance(point,cameraPosition),pixel=1.3*dist/res.y,open=1.,lamp=1.;
 vec3 albedo=tint,glow=vec3(0.),sunlight=vec3(1.,.76,.52)*2.7;
 vec3 above=vec3(.13,.18,.27),below=vec3(.05,.05,.06);
 float rough=.85,f0=.04;
#ifndef INSTANCED
 // From afar only the globe remains. The terrain fades in on the approach.
 float away=distance(center,cameraPosition);
 if(smoothstep(FAR,FAR-130.,away)<fract(52.983*fract(dot(floor(gl_FragCoord.xy),vec2(.06711,.005837))))+.002)discard;
#endif
 float broad=n(q*.9),grain=n(q*3.)*.5+n(q*12.)*.3+n(q*47.)*.2;
#ifdef INSTANCED
 #if KIND==8
 // Crystal: light passes through, frosted from the root, with bright edges.
 vec4 g=wrapped(6.,local*vec3(1.,3.,1.)+seed*7.,1.7,.004);
 N=normalize(N-.05*(g.yzw-dot(g.yzw,N)*N));
 float root=sat(.5-local.y),view=sat(dot(N,V)),fresnel=.045+.955*five(1.-view);
 // The view ray bends into the body: inner faces and veils shift against the surface.
 vec3 within=refract(-V,N,.66);
 float inner=n(q*1.3+within*7.)*.6+n(q*4.+within*19.)*.4,through=pow(sat(.5+.5*dot(within,L)),4.);
 vec3 crossing=abs(fract((frame*vec3(1.)+q*.31+within*2.3)*vec3(.9,.6,.8))-.5);
 float facet=smoothstep(.10,.13,min(crossing.x,crossing.z));
 float path=.35+1.1*sat(1.-abs(dot(within,N)))+.5*root;
 vec3 body=exp(-path*vec3(2.6,.85,.60)*2.1);
 vec3 c=body*(vec3(.05,.11,.17)*(.4+1.1*inner)*mix(.55,1.15,facet)+sunlight*through*(.30+.7*inner)*.55);
 c+=vec3(.30,.55,.66)*smoothstep(.62,.80,inner)*.10+vec3(.004,.10,.15)*root*root;
 c+=sunlight*lit(N,V,L,vec3(.012,.035,.045),.13+.12*g.x,.05);
 vec3 mirror=reflect(-V,N);
 c=mix(c,mix(vec3(.02,.07,.10),vec3(.12,.17,.30),smoothstep(-.2,.6,dot(mirror,up)))+vec3(1.,.55,.25)*.9*pow(sat(dot(mirror,L)),9.),fresnel);
 gl_FragColor=vec4(mix(c,vec3(.035,.10,.17),1.-exp(-.0075*dist)),1.);
 #else
 vec4 big=wrapped(4.,normalize(local)+seed*9.,3.4,.01),fine=wrapped(4.,local+seed*3.,.9,.012);
 vec3 o=normalize(cross(dFdx(local),dFdy(local)));
 if(dot(o,local)<0.)o=-o;
 vec3 bent=o-.10*(big.yzw-dot(big.yzw,o)*o)-.050*(fine.yzw-dot(fine.yzw,o)*o);
 N=normalize(frame*bent);
 open=.35+.65*smoothstep(.10,.55,big.x);
 albedo=tint*(.30+.75*fine.x)*(.7+.6*seed);
 above=vec3(.035,.045,.065);below=vec3(.02);
  #if KIND==5
 rough=.42;albedo=mix(albedo,vec3(.62,.74,.82),smoothstep(.45,.75,fine.x)*.7);
  #elif KIND==10
 glow=vec3(2.6,.42,.03)*pow(smoothstep(.30,.05,fine.x),2.)*(.4+grain);
  #endif
 #endif
#else
 vec2 p=vec2(dot(q,side),dot(q,forward));
 vec4 base=ledges(p,pixel),g=carved(base,p,pixel);
 // Slopes add up as long as both are measured along the same ground.
 float rise=max(.30,dot(N,up));
 vec3 flatN=N/rise-(side*g.y+forward*g.z);
 N=normalize(flatN);open=g.w;
 float level=dot(N,up);
 // What stands between this place and the sun, as far as the maps know.
 if(dot(N,L)>0.){
  float climb=max(.03,dot(L,up)),s=.12+.02*dist;
  vec2 way=vec2(dot(L,side),dot(L,forward));
  int steps=tier==0?3:tier==1?5:8;
  for(int i=0;i<10;i++){
   if(i>=steps)break;
   float over=base.x+climb*s-ledges(p+way*s,.05*s+pixel).x;
   lamp=min(lamp,.35+4.*over/s+.12);s*=tier==1?2.4:1.9;
  }
  lamp=smoothstep(0.,1.,sat(lamp));
 }
 #if KIND==4
 float snow=smoothstep(.56,.80,level+.30*(grain-.5));
 albedo=mix(mix(vec3(.05,.10,.15),vec3(.16,.19,.23),grain),vec3(.76,.84,.92),snow);
 rough=mix(.42,.60,snow);above=vec3(.16,.25,.42);
 #elif KIND==9
 albedo=mix(vec3(.38,.105,.034),vec3(.64,.235,.085),.5*broad+.5*grain);
 albedo*=mix(1.,.88+.24*sin(dot(q,up)*9.+3.*broad),smoothstep(.9,.6,level));
 above=vec3(.36,.19,.12);
 #elif KIND==7
 albedo=mix(vec3(.15,.070,.026),vec3(.42,.225,.085),.4*broad+.6*grain);above=vec3(.24,.14,.06);
 #elif KIND==8
 albedo=mix(vec3(.020,.060,.082),vec3(.12,.25,.31),grain);rough=mix(.42,.7,grain);
 above=vec3(.07,.17,.25);glow=vec3(.004,.10,.15)*pow(sat(1.35-g.x*1.3),3.)*broad;
 #else
 float snow=smoothstep(8.5,13.,length(q)-float(BASE)+4.*(grain-.5))*smoothstep(.55,.8,level);
 albedo=mix(mix(vec3(.050,.050,.053),vec3(.17,.155,.14),grain),vec3(.050,.070,.040),.55*smoothstep(.72,.92,level));
 albedo=mix(albedo,vec3(.72,.78,.85),snow);
  #if KIND==12
 above=vec3(.06,.17,.22);sunlight*=.8;
  #endif
 #endif
 #if KIND==3||KIND==7||KIND==12
 // The shore is wet: darker, and shining toward the sun.
 float wet=1.-smoothstep(.05,.75,length(q)-float(BASE)+.5*(grain-.5));
 albedo*=mix(1.,.36,wet);rough=mix(rough,.25,wet);
 #endif
#endif
#if !(defined(INSTANCED)&&KIND==8)
 vec3 mirror=reflect(-V,N);
 vec3 c=surrounded(N,V,albedo,rough,f0,open,above,below*albedo+below*.3,mix(below,above,smoothstep(-.1,.4,dot(mirror,up))));
 c+=sunlight*lamp*mix(1.,open,.4)*lit(N,V,L,albedo,rough,f0)+glow;
#ifndef INSTANCED
 // Air takes on the colour of the sun when looking toward it.
 float toward=pow(sat(dot(-V,L)),5.);
 #if KIND==9||KIND==7
 vec3 air=mix(vec3(.30,.105,.035),vec3(1.05,.42,.13),toward);
 #elif KIND==8
 vec3 air=mix(vec3(.035,.11,.18),vec3(.42,.38,.30),toward);
 #elif KIND==12
 vec3 air=mix(vec3(.02,.085,.115),vec3(.34,.32,.24),toward);
 #else
 vec3 air=mix(vec3(.10,.155,.26),vec3(.72,.44,.24),toward);
 #endif
 c=mix(c,air,1.-exp(-.0082*dist));
#endif
 gl_FragColor=vec4(c,1.);
#endif
}
#endif
