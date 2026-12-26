// Ice, rock and dust drifting over the rings of the ice giant. Each piece is a screen-aligned
// quad; the ice and rock intersect the view ray with a small convex polyhedron.
uniform vec3 giant,ringUp;
uniform vec4 giantView;
uniform float giantFlow;
uniform vec2 res;
#ifdef DUST
attribute vec4 seeds;
varying vec2 corner;varying vec3 glow;
void main(){
 vec3 F=normalize(giant+ringUp*giantView.y),S=cross(ringUp,F);
 float f=.45+4.4*seeds.y*seeds.y,s=(fract(seeds.x+giantFlow/7.)-.5)*7.;
 float k=(seeds.z+seeds.w-1.)*.045+.20*pow(seeds.z,14.);
 vec3 c=F*f+S*s+ringUp*(k-giantView.y);
 float along=dot(normalize(c),giant),miss=sqrt(max(0.,dot(giant,giant)-along*along));
 bool hidden=c.z<.12||length(c-giant)<1.5||(miss<1.&&length(c)>along);
 float spark=fract(seeds.w*57.31);
 float size=max(.0006+.0012*pow(spark,12.),.8/res.y)*(1.+.2/f);
 // Pieces close to the camera leave a short trail.
 vec2 at=c.xy/c.z*giantView.x,next=(c+S*.012).xy/(c+S*.012).z*giantView.x;
 vec2 trail=next-at;float len=length(trail);
 vec2 dir=len>1e-6?trail/len:vec2(1.,0.);
 corner=position.xy;
 vec2 p=at+dir*position.x*(size+min(len*.22,.007))*1.8+vec2(-dir.y,dir.x)*position.y*size*1.8;
 float twinkle=.55+.45*sin(giantFlow*40.*(.4+spark)+seeds.x*90.);
 glow=mix(vec3(.62,.68,.76),vec3(1.,.95,.88),fract(seeds.x*31.7))*(.16+.95*pow(spark,4.)*twinkle)/(1.+len*26.);
 glow*=smoothstep(.12,.5,f)*(1.-smoothstep(3.6,5.,f))*(.6+1.3*exp(-3.*length(at-giantView.zw)));
 gl_Position=hidden?vec4(3.,3.,3.,1.):vec4(p*2.*vec2(res.y/res.x,1.),0.,1.);
}
#else
attribute vec4 spot,trait; // position and size; seed, kind, opacity, light
varying vec2 at;
flat varying vec4 piece,look;
flat varying mat3 turn;
mat3 spin(vec3 a,float g){
 float c=cos(g),s=sin(g),d=1.-c;
 return mat3(c+a.x*a.x*d,a.y*a.x*d+a.z*s,a.z*a.x*d-a.y*s,a.x*a.y*d-a.z*s,c+a.y*a.y*d,a.z*a.y*d+a.x*s,a.x*a.z*d+a.y*s,a.y*a.z*d-a.x*s,c+a.z*a.z*d);
}
void main(){
 piece=spot;look=trait;
 float g=trait.x*71.;
 turn=spin(normalize(vec3(sin(g),cos(g*1.7),sin(g*2.3+1.))),g*3.+giantFlow*(1.5+5.*fract(g))*(fract(g*3.1)<.5?-1.:1.));
 float reach=1.34*spot.w;
 at=spot.xy/spot.z*giantView.x+position.xy*reach/max(.04,spot.z-reach)*giantView.x;
 gl_Position=trait.z<.002?vec4(3.,3.,3.,1.):vec4(at*2.*vec2(res.y/res.x,1.),0.,1.);
}
#endif
//FRAGMENT
#ifdef DUST
uniform float worlds[6];
varying vec2 corner;varying vec3 glow;
//TONE
void main(){
 float a=exp(-3.2*dot(corner,corner))-.04;
 if(a<=0.)discard;
 gl_FragColor=vec4(grade(glow)*a*worlds[5],0.);
}
#else
uniform float worlds[6],giantFlow;
uniform vec3 giant,giantLight,novaLight;
uniform vec4 giantView;
uniform vec2 res;
uniform highp sampler3D turbulence;
varying vec2 at;
flat varying vec4 piece,look;
flat varying mat3 turn;
//TONE
float sat(float v){return clamp(v,0.,1.);}
float vol(vec3 p){vec3 f=fract(p);return textureLod(turbulence,(floor(p)+f*f*(3.-2.*f)+.5)/96.,0.).r;}
float grit(vec3 p){return .53*vol(p)+.27*vol(p.yzx*2.1+5.)+.14*vol(p.zxy*4.3+9.)+.06*vol(p*8.9);}
float hash(float v){return fract(sin(v*91.17)*4375.85);}
void main(){
 bool rock=look.y>.5;
 float seed=look.x*97.;
 vec3 view=normalize(vec3(at,giantView.x));
 vec3 stretch=vec3(1.,.72+.3*hash(seed),.66+.4*hash(seed+1.));
 vec3 o=(-piece.xyz)*turn/piece.w/stretch,d=view*turn/stretch;
 float per=length(d);d/=per;
 float enter=-1e4,second=-1e4,leave=1e4;vec3 face=vec3(0.,0.,1.);
 for(int i=0;i<17;i++){
  float k=float(i),y=1.-2.*(k+.5)/17.,a=2.39996*k+1.1*hash(seed+k);
  y=clamp(y+.16*(hash(seed+k*3.1)-.5),-1.,1.);
  vec3 m=vec3(sqrt(1.-y*y)*vec2(cos(a),sin(a)),y).xzy;
  float dist=.70+.30*hash(seed+k*7.3),dn=dot(d,m),t=(dist-dot(o,m))/dn;
  if(dn<0.){if(t>enter){second=enter;enter=t;face=m;}else second=max(second,t);}
  else leave=min(leave,t);
 }
 vec3 q=o+d*enter;
 float rough=grit(q*2.6+seed);
 float gap=leave-enter-(rock?.75:.22)*rough;
 float pixel=piece.z/(giantView.x*res.y*piece.w);
 // Pieces right in front of the camera are out of focus.
 float soft=max(3.*pixel,.10+1.5*smoothstep(1.05,.45,piece.z));
 float alpha=smoothstep(0.,soft,gap)*look.z;
 if(alpha<.003)discard;
 float e=max(.03,pixel*1.5);
 vec3 bump=vec3(grit((q+vec3(e,0.,0.))*4.+seed),grit((q+vec3(0.,e,0.))*4.+seed),grit((q+vec3(0.,0.,e))*4.+seed))-grit(q*4.+seed);
 vec3 N=normalize(face/stretch-bump/e*(rock?.55:.17));
 vec3 L=giantLight*turn,V=view*turn;
 float ridge=exp(-(enter-second)*(rock?9.:15.)),light=sat(dot(N,L)),glance=pow(1.-sat(-dot(N,V)),3.);
 vec3 col;
 if(rock){
  float pits=smoothstep(.30,.60,grit(q*3.4+seed+20.));
  col=mix(vec3(.17,.155,.145),vec3(.33,.305,.28),grit(q*9.+seed))*(.5+.55*pits);
  col*=.20+1.75*light*(.4+.6*pits);
  col+=vec3(.10,.17,.20)*glance*.5+.10*ridge*light;
 }else{
  vec3 inside=q+refract(V,N,.76)*.42;
  float crack=1.-abs(2.*grit(inside*2.7+seed+40.)-1.);
  float vein=pow(sat(crack),14.),milk=smoothstep(.36,.66,grit(inside*3.6+seed+60.));
  float frost=smoothstep(.40,.66,grit(q*7.+seed));
  col=mix(vec3(.075,.12,.15),vec3(.30,.41,.46),milk);
  col=mix(col,vec3(.50,.60,.64),.42*frost);
  col*=.40+.88*light;
  col+=vec3(.42,.55,.61)*vein*(.25+.55*light)+vec3(.62,.75,.80)*ridge*(.10+.55*light);
  // The planet mirrors itself in the facets.
  vec3 mirror=turn*reflect(V,N),to=giant-piece.xyz;
  float b=dot(mirror,to),near=dot(to,to)-b*b;
  col+=(b>0.?1.-smoothstep(.7,1.15,near):0.)*vec3(.16,.42,.50)*(.22+glance);
  col+=glance*vec3(.20,.27,.31);
  vec3 H=normalize(L-V);
  col+=vec3(1.,.98,.94)*(pow(sat(dot(N,H)),90.)*1.1+pow(sat(dot(N,H)),14.)*.09);
 }
 col=col*look.w+novaLight*(rock?.06:.16)*(.4+light);
 gl_FragColor=vec4(grade(max(col,vec3(0.))),1.)*alpha*worlds[5];
}
#endif
