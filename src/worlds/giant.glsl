// Rings of Uranus: an ice giant seen from just above its rings. main8.js supplies the view
// in camera space, x to the right, y up, z forward, with the planet's radius as the unit.
uniform vec3 giant,ringUp,giantLight;
uniform vec4 giantView; // focal length, height above the rings, position of the sun
uniform float giantFlow;
float giantStars(vec2 p){
 float v=0.;
 for(int i=0;i<3;i++){
  vec2 g=p*(38.+41.*float(i))+17.*float(i),id=floor(g);
  vec2 w=fract(g)-.5-.7*(vec2(n(id+3.),n(id+31.))-.5);
  float size=n(id+61.);
  v+=smoothstep(.72,1.,n(id))*(.10+.9*pow(size,7.))*exp(-dot(w,w)*mix(520.,210.,size));
 }
 return v;
}
vec3 giantSun(vec2 p){
 vec2 v=p-giantView.zw;
 float r=length(v),a=atan(v.y,v.x);
 // Rays from noise on a circle, so no seam appears where the angle wraps.
 vec2 ring=vec2(cos(a),sin(a));
 float rays=pow(n(ring*9.+4.),3.)*1.5+pow(n(ring*31.+time*.05),5.)*1.7;
 vec3 c=vec3(1.,.95,.86)*(2.6*exp(-r*r*2600.)+.62*exp(-r*27.));
 c+=vec3(1.,.86,.66)*rays*(.62*exp(-r*9.)+.10*exp(-r*3.2))*smoothstep(0.,.03,r);
 c+=vec3(.36,.29,.21)*(.40*exp(-r*4.6)+.16*exp(-r*1.9));
 // Faint reflections inside the lens, on the line through the middle of the view.
 for(int i=0;i<3;i++){
  float k=float(i),size=.016+.011*k;
  float d=length(p-giantView.zw*(.52-.31*k));
  c+=vec3(.85,.62,.25)*.045*(1.-smoothstep(size*.8,size,d))*(.6+.4*smoothstep(0.,size,d));
 }
 return c;
}
// Opacity in x, brightness in y. Detail finer than a pixel fades to its mean.
vec2 ringProfile(float r,float blurred){
 #define LINE(f,o) mix(.5,n(vec2(r*f,o)),1.-smoothstep(.25,.9,blurred*f))
 float broad=LINE(9.,3.),mid=LINE(31.,17.),fine=LINE(107.,29.),hair=LINE(311.,43.),thread=LINE(887.,71.);
 float inner=smoothstep(1.50,1.54,r)*(1.-smoothstep(2.05,2.09,r));
 float lines=.20*broad+.26*mid+.26*fine+.17*hair+.11*thread;
 float tight=inner*(.66+.34*smoothstep(.38,.56,lines));
 float bright=.62*exp(-sq((r-2.02)/max(.009,blurred)))*.009/max(.009,blurred);
 float outer=smoothstep(2.14,2.5,r)*(1.-smoothstep(4.2,6.5,r));
 float dust=outer*(.42+.55*smoothstep(.30,.68,lines));
 return vec2(sat(.86*tight+dust),inner*(.13+.80*smoothstep(.40,.68,lines)+bright)+outer*(.17+.62*smoothstep(.36,.70,lines)));
}
vec3 iceGiant(vec2 p,vec3 bg){
 float focal=giantView.x,height=giantView.y,pixel=1.4/res.y;
 vec3 ray=normalize(vec3(p,focal)),L=giantLight;
 // The original scene has no phenomenon in the sky. Here the sun takes its place.
 float own=fx[0];
 vec3 col=mix(bg,grade(vec3(.006,.008,.012)+vec3(.86,.93,1.)*giantStars(p)),own);
 vec3 sunlight=giantSun(p)*(.22+.78*own);
 float along=dot(ray,giant),miss=sqrt(max(0.,dot(giant,giant)-along*along));
 float edge=pixel*length(giant)/focal;
 float disc=1.-smoothstep(1.-edge,1.+edge*.3,miss);
 // Light scattered in the thin upper haze, seen against space.
 vec3 limb=normalize(ray*along-giant);
 float dayLimb=smoothstep(-.35,.95,dot(limb,L));
 float above=max(0.,miss-1.);
 vec3 air=vec3(.40,.80,.92)*dayLimb*(.55*exp(-above*70.)+.13*exp(-above*13.))+vec3(1.,.97,.90)*pow(dayLimb,9.)*.65*exp(-above*52.);
 col+=(1.-disc)*grade(sunlight+air+novaLight*vec3(.2,.4,.5)*exp(-above*30.));
 float reach=1e5;
 if(disc>0.){
  float t=along-sqrt(max(0.,1.-miss*miss));
  reach=t;
  vec3 N=normalize(ray*t-giant);
  float face=sat(-dot(N,ray));
  // Latitude and longitude around the tilted axis of the winds.
  vec3 axis=normalize(vec3(-.40,.84,.37)),side=normalize(cross(axis,vec3(0.,0.,1.))),front=cross(side,axis);
  vec3 q=vec3(dot(N,side),dot(N,axis),dot(N,front));
  q.xz=rot(time*.012)*q.xz;
  vec3 flow=vec3(q.x*1.7,q.y*7.,q.z*1.7);
  float drift=clouds(flow+3.);
  float bands=clouds(vec3(q.x*.5,q.y*13.+1.4*drift,q.z*.5));
  // Long torn cloud streaks: the ridge of a noise field stretched along the wind.
  vec3 tear=vec3(q.x*2.1,q.y*15.+3.8*drift,q.z*2.1);
  float streak=1.-abs(2.*clouds(tear+11.)-1.);
  float group=smoothstep(-.78,-.40,q.y)*smoothstep(.47,.64,clouds(vec3(q.x*1.3,q.y*3.1,q.z*1.3)+21.));
  float wisps=pow(smoothstep(.84,1.,streak),2.4)*group;
  wisps*=.25+1.1*clouds(vec3(q.x*7.,q.y*74.,q.z*7.)+drift*4.);
  float sun=dot(N,L);
  float day=smoothstep(-.10,1.02,sun);
  // The rings throw thin shadows on the clouds.
  float toRing=-(dot(ray*t,ringUp)+height)/dot(L,ringUp);
  if(toRing>0.){
   float r=length(ray*t+L*toRing-giant);
   day*=1.-.42*ringProfile(r+.007*sin(.045*time),.03).x*smoothstep(1.48,1.6,r)*(1.-smoothstep(2.05,2.12,r));
  }
  vec3 gas=mix(vec3(.004,.022,.030),vec3(.075,.33,.41),smoothstep(0.,.42,day));
  gas=mix(gas,vec3(.36,.71,.79),smoothstep(.30,.92,day));
  gas*=.88+.42*(bands-.5)+.16*(drift-.5);
  // Relief of the cloud belts, strongest where the sun stands low.
  vec4 band=belts(q,1.4*drift,1.6*pixel);
  vec3 low=vec3(dot(L,side),dot(L,axis),dot(L,front));low.xz=rot(time*.012)*low.xz;
  gas*=mix(1.,raised(q,band.yzw,low,.030),.75);
  gas+=vec3(.62,.80,.84)*wisps*day*.62;
  float rim=pow(1.-face,3.2);
  gas+=vec3(.14,.46,.95)*pow(1.-face,7.)*(.13+day);
  gas+=vec3(.42,.78,.88)*rim*day*.55+vec3(1.,.98,.92)*pow(1.-face,2.2)*pow(sat(sun),5.)*1.15;
  gas*=mix(.62,1.,smoothstep(0.,.30,face+.35*day));
  gas+=novaLight*vec3(.10,.22,.26)*(.25+.75*sat(dot(N,normalize(vec3(eventPos-p,.12)))+.3));
  col=mix(col,grade(gas),disc);
  cover=disc;
 }
 float slope=-dot(ray,ringUp);
 if(slope>1e-4){
  float t=height/slope;
  vec3 at=ray*t-giant;
  float r=length(at);
  if((disc<.5||t<reach)&&r>1.45&&r<6.6){
   vec3 F=normalize(giant+ringUp*height),S=cross(ringUp,F);
   // Width of a pixel measured along the radius.
   vec3 outward=at/r;
   float foot=pixel*t/focal*sqrt(1.+sq(dot(outward,ray)/slope));
   vec2 ring=ringProfile(r,foot);
   float arc=atan(dot(at,S),-dot(at,F))-giantFlow/r;
   float sharp=1.-smoothstep(.004,.022,foot);
   float grain=.5*n(vec2(r*151.,arc*97.))+.5*n(vec2(r*389.,arc*211.)),clump=fb(vec2(r*7.,arc*5.));
   // Shadow of the planet across its rings.
   float toward=dot(-at,L),off=length(-at-toward*L);
   float open=toward>0.?smoothstep(.90,1.04,off):1.;
   float glare=exp(-2.6*length(p-giantView.zw));
   vec3 hue=mix(vec3(.30,.31,.34),vec3(.44,.41,.38),smoothstep(.35,.65,clump));
   vec3 dust=hue*(.05+ring.y*(.72+.5*(clump-.5)+.95*(grain-.5)*sharp+2.6*pow(n(vec2(r*611.,arc*430.)),9.)*sharp))*(.55+1.6*glare);
   dust*=.10+.90*open;
   dust+=vec3(.03,.10,.12)*ring.y/(r*r)*2.4+novaLight*.12*hue;
   float alpha=ring.x*mix(.93,1.,smoothstep(2.4,3.2,r));
   col=mix(col,grade(dust),alpha);
   cover=max(cover*(1.-alpha),.9*alpha);
  }
 }
 return col;
}
