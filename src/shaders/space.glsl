// Building blocks of the solar system that the scenes share: noise, stars, the Milky Way and the
// surface of a sun. Needs the uniforms noise, turbulence and tier.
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
// One star per cell at most. Points stay round and sharp at any focal length.
vec3 starfield(vec2 q,float cells,float chance,float bright,float pixel){
 vec2 g=q*cells,c=floor(g);vec4 h=dice(ivec2(c)+int(cells)*7);
 if(h.x>chance)return vec3(0.);
 vec2 at=c+.2+.6*h.yz;
 float power=pow(h.w,7.),size=max(.75,.55+1.5*power)*pixel*cells,d=length(g-at)/size;
 vec3 tint=mix(vec3(1.,.80,.60),vec3(.72,.84,1.),fract(h.y*7.3+h.z*3.1));
 return tint*bright*(.16+4.*power)*(exp(-1.6*d*d)+.035*power*exp(-.55*d));
}
// Black sky with crisp stars. The Milky Way rises towards the upper right.
// q is the direction, m the same seen from the middle of the band.
vec3 heavens(vec2 q,vec2 m,float pixel){
 const vec2 along=vec2(.940,.341),across=vec2(-.341,.940);
 float u=dot(m,along),v=dot(m,across);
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
// Seething surface: glowing filaments around dark, burnt patches.
vec3 photosphere(vec3 N,float mu,float pixel,float t){
 vec3 q=N;q.xz=rot(.006*t)*q.xz;
 float slow=fb(q*4.+vec3(0.,.025*t,0.),pixel*4.);
 vec3 w=q*21.+5.*vec3(slow,n(q*9.+17.),n(q*9.+41.))+2.*vec3(n(q*23.),n(q*23.+31.),n(q*23.+67.));
 float cells=fb(w+vec3(.05*t),pixel*26.);
 float vein=ridge(w*.85+vec3(0.,-.04*t,3.)),hair=ridge(w*2.1+vec3(.05*t,9.,0.));
 float heat=sat(1.15*cells+.34*vein*vein*vein+.26*hair*hair*hair+.75*slow-.86);
 vec3 c=mix(vec3(.045,.0016,.0001),vec3(.80,.055,.0008),smoothstep(.04,.34,heat));
 c=mix(c,vec3(2.4,.33,.010),smoothstep(.28,.58,heat));
 c=mix(c,vec3(4.0,1.45,.14),smoothstep(.56,.95,heat));
 float rim=1.-mu;
 return c*(.80+.5*rim)+vec3(2.6,.50,.025)*pow(rim,2.6)+vec3(6.,3.0,.62)*pow(rim,6.);
}
// Dust circling a body, e in the plane of the disc, r0 and r1 its edges. The inner parts run
// faster, so two layers take turns before their threads are wound up too tightly. w is the
// width of a pixel, alpha is what the dust covers.
vec4 orbiting(vec2 e,float r0,float r1,float t,float w){
 float r=length(e);
 if(r<r0*.8||r>r1)return vec4(0.);
 float x=r/r0,lean=atan(e.y,e.x)+.55*log(x),pace=pow(x,-1.5),veil=0.,thread=0.;w/=r0;
 for(int i=0;i<2;i++){
  float turns=t/9.+.5*float(i),f=fract(turns),share=.5-.5*cos(6.2832*f),k=7.*float(i)+3.*mod(floor(turns),5.);
  if(share<.03)continue;
  float a=lean-9.*f*pace;vec2 u=vec2(cos(a),sin(a));
  float y=x*5.+1.3*(n(vec3(u*2.1,x*.9+k))-.5);
  float s1=n(vec3(u*2.6,y*.9+k)),s2=mix(n(vec3(u*4.3+3.,y*2.7+k)),.5,smoothstep(.030,.10,w)),s3=mix(n(vec3(u*7.+7.,y*7.+k)),.5,smoothstep(.012,.036,w)),s4=mix(n(vec3(u*12.+1.,y*19.+k)),.5,smoothstep(.0045,.014,w)),s5=mix(n(vec3(u*19.+5.,y*47.+k)),.5,smoothstep(.0018,.0056,w));
  float bundle=smoothstep(.45,.70,.6*s1+.4*s2);
  veil+=share*smoothstep(.30,.72,.24*s1+.24*s2+.26*s3+.15*s4+.11*s5);
  thread+=share*(pow(sat(1.40*(.45*s3+.55*s4)),12.)*(.08+1.5*bundle)+.8*pow(sat(1.38*(.45*s4+.55*s5)),12.)*(.12+bundle)+.16*pow(sat(1.4*(.4*s2+.6*s3)),10.));
 }
 float near=exp(-(x-1.)*.9),far=exp(-(x-1.)*.28),body=smoothstep(.85,1.12,x)*smoothstep(r1,r1*.55,r);
 vec3 c=mix(vec3(.050,.028,.016),vec3(.50,.19,.055),near)*(.08+veil*veil)*(.20+far+1.4*near);
 c+=mix(vec3(.62,.29,.11),vec3(3.2,1.35,.34),near)*thread*(.20+far+2.*near);
 return vec4(c*body,body*(.35+.6*veil)*(.4+.6*far));
}
