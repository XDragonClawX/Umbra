// The star in Star Eater: a sphere that the tide pulls into a drop.
varying vec2 st;
uniform vec2 res;
uniform highp sampler3D turbulence;
uniform float time,tilt,yaw,zoom,bank,pan,lift,fx[10],glowPower;
//ORBIT
float field(vec3 p){return textureLod(turbulence,(p+.5)/96.,0.).r;}
float mist(vec3 p){
 float v=0.,w=.51;
 for(int i=0;i<5;i++){v+=field(p)*w;p=p.yzx*2.08+15.2;w*=.498;}
 return v;
}
void main(){
 float seen=fx[7]*(1.-smoothstep(0.,.04,invDistance));
 float size=eater.z*zoom/12.8;
 vec2 screen=(st-.5)*res/viewScale(res);
 vec2 center=holeView(orbitPoint(1.,vec2(0.)));
 vec2 p=screen-center;
 float d=length(p);
 gl_FragColor=vec4(0.);
 if(seen*size<.00001||d>size*9.+.12)return;
 // Lean along the stream, which leaves the star on the side of the hole.
 vec2 axis=normalize(holeView(orbitPoint(.93,vec2(0.)))-center);
 float pull=eater.w;
 vec2 q=vec2(dot(p,axis),dot(p,vec2(-axis.y,axis.x)))/size;
 float ahead=max(0.,q.x);
 q.x/=1.+pull*(q.x>0.?1.5:.12);
 q.y*=1.+pull*(.16+1.25*smoothstep(.15,1.15,q.x));
 float r=length(q);
 vec3 hot=vec3(.62,.80,1.),col=vec3(0.);
 float edge=1.2/(viewScale(res)*size),body=1.-smoothstep(1.-edge,1.+edge,r);
 if(r<1.+edge){
  vec3 n=vec3(q,sqrt(max(0.,1.-r*r)));
  vec3 s=n;s.xz=mat2(cos(time*.12),sin(time*.12),-sin(time*.12),cos(time*.12))*s.xz;
  s.x-=time*.05*pull;
  float cells=mist(s*8.+time*.05),spots=field(s*3.+9.);
  float limb=.32+.68*n.z;
  col=mix(vec3(.16,.38,1.),vec3(.70,.85,1.),clamp(limb+1.6*(cells-.5),0.,1.))*limb*(1.+2.3*(cells-.46))*(.7+.6*spots);
  col=max(col,0.)*1.15+vec3(.6,.78,1.)*(.35*pow(1.-n.z,3.)+pull*smoothstep(.35,1.05,q.x)*.7);
 }
 float beyond=max(0.,r-1.);
 float flames=mist(vec3(normalize(q)*3.,r*1.3-time*.22));
 vec3 corona=hot*(exp(-beyond*6.5)*(.10+1.5*flames*flames)+.035*exp(-beyond*1.3))*(1.-body);
 gl_FragColor=vec4((col*body+corona)*seen*mix(1.,glowPower,.5),body*seen);
}
