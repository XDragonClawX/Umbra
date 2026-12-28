// Additional landscapes in the same HDR space as shore and frozen.
uniform float cosmos[8];
uniform float quietMode;
vec3 moon9(vec2 p,float r,vec3 rock){
 float d=length(p)/r;
 vec3 N=vec3(p/r,sqrt(max(0.,1.-d*d)));
 float a=fb(N.xy*13.+N.z*4.);
 float light=sat(dot(N,normalize(vec3(-.8,.53,.26))));
 return rock*(.06+light*(.55+a))+.22*rock*pow(sat(d),14.)*light;
}
vec3 front9(int i,vec2 p,vec3 bg){
 float t=time,drift=.035*t+.56*yaw;
 p.x+=.12*sin(yaw)+pan;
 p.y+=.08*(tilt-.25);
 vec3 light=vec3(1.)+min(novaLight,vec3(4.));
 if(i==7){
  // Integrate a moving volume along the sight line.
  vec3 ray=normalize(vec3(p,.86)),sum=vec3(0.);
  float trans=1.;
  int steps=tier==0?10:20;
  for(int j=0;j<20;j++){
   if(j>=steps)break;
   vec3 q=ray*(2.+float(j)*26./float(steps))+vec3(3.*yaw,1.,time*.24);
   q+=1.65*(vec3(vol(q*.45),vol(q*.45+17.),vol(q*.45+38.))-.5);
   float g=vol(q*1.38)+.45*vol(q*3.2)+.18*vol(q*8.);
   float a=1.-exp(-smoothstep(.71,1.31,g)*2.65/float(steps));
   vec3 tint=mix(vec3(.045,.31,.52),vec3(.92,.19,.09),smoothstep(.26,.65,vol(q*.63)));
   float rim=smoothstep(.67,.96,g)*(1.-smoothstep(.93,1.21,g));
   float dust=smoothstep(.89,1.27,g);
   float ion=vol(q*1.8+vec3(9.,3.,1.));
   vec3 line=mix(tint,vec3(.63,.78,1.),.43*smoothstep(.51,.81,ion));
   sum+=trans*a*line*(.09+.64*rim+.25*vol(q*.7+52.)+.68*pow(ion,5.));
   trans*=1.-a*(.74+.26*dust);
  }
  cover=.35*(1.-trans);return bg*(.18+.82*trans)+sum*sqrt(light);
 }
 if(i==6){
  float d=length(p-vec2(.21,.08));
  cover=0.;return .055*bg+vec3(1.,.65,.35)*(.06*exp(-42.*d)+exp(-1200.*d));
 }
 if(i==4){
  vec2 q=(p+vec2(.03,.11))*vec2(.79,1.6);
  float d=length(q);q=rot(.48*t/(2.+d*12.)+3.*exp(-3.*d))*q;
  float f=fb(q*9.+fb(q*4.)+.06*t);f=mix(f,fb(p*29.+vec2(.21*t,d*11.)),.43);
  float eye=smoothstep(.036,.16,d+.074*(f-.5));
  vec3 col=mix(vec3(.002,.013,.052),vec3(.084,.55,.88),f*f)*eye;
  col+=vec3(.5,.82,1.)*pow(f,4.)*eye;
  float bolt=abs(q.x+.34-.22*fb(q*46.));
  col+=vec3(.51,.81,1.)*exp(-180.*bolt)*pow(max(0.,sin(1.7*t)),32.)*(1.-quietMode);
  cover=1.-smoothstep(.15,.43,p.y+.13*(f-.5));
  return mix(bg,col*light,cover);
 }
 if(i==5){
  vec3 c=shore(p,bg);
  if(p.y<-.08){
   vec2 q=vec2(p.x*3.,1.)/max(.05,-p.y)*3.;
   float bloom=fb(q+vec2(.11*t,.18*t));
   c+=vec3(.01,.84,.69)*smoothstep(.51,.8,bloom)*(.5+.5*sin(32.*bloom+t))*smoothstep(.08,.27,-p.y);
  }
  return c;
 }
 vec3 hue=i==0?vec3(.98,.44,.096):i==1?vec3(.16,.68,.93):i==2?vec3(.96,.205,.064):vec3(.42,.39,.45);
 vec3 c=bg+exp(-abs(p.y+.095)*6.)*hue*.35;
 if(i==0){
  vec2 q=p-vec2(-.34,.19);
  vec2 u=rot(.32)*q;float ring=length(u*vec2(1.,6.));
  float a=smoothstep(.223,.227,ring)*(1.-smoothstep(.36,.364,ring));
  if(length(q)<.2)c=moon9(q,.2,vec3(1.,.71,.31))*(.8+.15*sin(q.y*84.));
  if(u.y<0.||length(q)>.2)c=mix(c,hue*(.48+.25*sin(420.*ring)),.86*a);
 }
 if(i==2){
  for(int j=0;j<2;j++){
   float d=length(p-vec2(.33+.092*float(j),.13+.055*float(j)));
   c+=(1.-float(j)*cosmos[3])*vec3(1.,.61,.3)*(2.*(1.-smoothstep(.019,.021,d+float(j)*.009))+.32*exp(-16.*d));
  }
 }
 if(i==3){
  for(int j=0;j<13;j++){
   float k=float(j),z=.5-.5*cos(6.283185*(k*.618+time*.004)),r=.012+.067*z*z;
   vec2 q=p-vec2((n(vec2(k,47.))-.5)*1.72+.12*sin(k+drift)*z,.34*n(vec2(k,36.))-.08+.05*cos(k+drift));
   q=rot(k+t*.03)*q;
   if(length(q)<r*(.7+.3*n(q/r*4.+k)))c=moon9(q,r,hue)*light;
  }
 }
 cover=0.;
 for(int j=0;j<4;j++){
  float k=float(j),x=p.x*(4.+k)+drift*(.29+k*.55);
  float h=-.081-.075*k+(.047+.038*k)*(fb(vec2(x,21.*k))-.32);
  if(i==2)h+=.035*sin(x*1.54+k);
  if(i==0&&j>0)break;
  if(i==1){
   float shaft=x*(.71+.16*k)+.77*sin(k*5.)+.54*sin(x*.75)+p.y*cos(k*8.)*.95;
   float id=floor(shaft),a=n(vec2(id,k+7.)),u=fract(shaft)-.5;
   h+=(.074+.38*a*a)*max(0.,1.-abs(u)*1.46);
   if(p.y<h){
    float rim=exp(-58.*abs(h-p.y)),f=fb(vec2(u*19.,p.y*4.+id));
    vec3 refractSky=sky(st+vec2(.09*sign(u),.05*f));
    c=(.16+.38*a)*refractSky+hue*(.06+.39*f*f+.16*step(.06,u)+rim*.56)*light*exp(-1.9*(h-p.y));
   }
  }else if(p.y<h){
   float rock=fb(vec2(x*9.,p.y*47.));
   c=hue*(.13+.39*rock+.15*sin(x*4.+k)+.24*exp(-32.*(h-p.y)))*light/(1.+k*.4);
   if(i==3)c+=vec3(1.,.25,.04)*exp(-160.*abs(rock-.42));
  }
  if(p.y<h)cover=1.;
 }
 if(i==0&&p.y<-.14){
  float z=1./max(.015,-p.y-.125);
  float ripple=fb(vec2(p.x*z,z*4.+t));
  c=.46*sky(vec2(st.x+.05*(ripple-.5),.72-st.y))+.18*hue*ripple*light;cover=.82;
 }
 return c;
}
