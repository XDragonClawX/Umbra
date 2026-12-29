// Ground of the landscapes, built from the displacement maps. Shared by the scenes and by the
// pass that traces their skylines. Worlds: 3 and 12 coasts, 4 ice valley, 7 Titan, 8 crystals,
// 9 dunes, 10 broken moon. SCAPE names the one the program is made for: every world gets its
// own program, as a single one for all of them would take many seconds to compile.
mat2 turned(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
// One displacement map laid out over the ground: height, slope and openness to the sky.
vec4 laid(float layer,vec2 p,float tile,float angle,float amount,float pixel){
 mat2 m=turned(angle);
 vec4 r=relief(layer,m*p/tile+angle*.37,pixel/tile);
 return vec4(amount*r.x,amount/tile*(r.yz*m),mix(1.,r.w,min(1.,9.*amount/tile)));
}
vec4 stacked(vec4 a,vec4 b){return vec4(a.xyz+b.xyz,a.w*b.w);}
// Scale a layer by a mask that itself rises and falls.
vec4 masked(vec4 a,vec3 m){return vec4(a.x*m.x,a.yz*m.x+a.x*m.yz,mix(1.,a.w,min(1.,m.x)));}
vec3 ramp(float a,float b,vec3 v){
 float k=clamp((v.x-a)/(b-a),0.,1.);
 return vec3(k*k*(3.-2.*k),v.yz*6.*k*(1.-k)/(b-a));
}
// Distance from a winding line along the view, with its slope.
vec3 beside(vec2 p,float w){
 float v=p.x+w*(.53*sin(p.y*.59)+.3*sin(p.y*1.61)),s=v<0.?-1.:1.;
 return vec3(abs(v),s,s*w*(.313*cos(p.y*.59)+.483*cos(p.y*1.61)));
}
vec4 land(int id,vec2 p,float pixel){
#if SCAPE==4
 vec3 off=beside(p,1.);
 float low=1.-.80*fx[5]-.52*fx[4]-.52*ascent.x;
 vec3 wall=ramp(.62,4.6,off);wall*=low;
 vec4 v=masked(stacked(laid(0.,p,15.,.4,3.1,pixel),laid(0.,p,5.3,2.1,.52,pixel)),wall);
 vec3 bank=ramp(.55,1.25,off);
 v=stacked(v,masked(laid(6.,p,3.1,.7,.13,pixel),bank));
 v.x+=.10*bank.x-.05;v.yz+=.10*bank.yz;
 return v;
#elif SCAPE==9
 vec4 v=laid(1.,p+vec2(3.,0.),13.,.35,1.35,pixel);
 vec3 far=beside(p*.3,1.2);far.yz*=.3;far=ramp(1.4,7.5,far);
 v=stacked(v,masked(laid(0.,p,31.,1.1,4.2,pixel),far));
 return stacked(v,laid(5.,p,1.15,.62,.0085,pixel));
#elif SCAPE==10
 vec4 v=stacked(laid(2.,p+vec2(2.1,4.4),14.,.2,2.1,pixel),laid(2.,p,4.1,1.9,.20,pixel));
 v=stacked(v,laid(4.,p,2.3,.9,.045,pixel));
 // Fissures between large plates.
 vec4 gap=masked(vec4(1.,0.,0.,1.),ramp(.0,.44,laid(7.,p,27.,.5,1.,pixel).xyz));
 return vec4(v.x*(.35+.65*gap.x)-.62*(1.-gap.x),v.yz*(.35+.65*gap.x)+(.62+.65*v.x)*gap.yz,v.w*(.4+.6*gap.x));
#elif SCAPE==8
 vec3 off=beside(p,.7);
 vec4 v=masked(laid(0.,p,17.,.8,2.6,pixel),ramp(1.2,7.,off));
 return stacked(v,laid(4.,p,3.4,.3,.34,pixel));
#elif SCAPE==7
 vec3 off=beside(p*.6+vec2(.4,5.),1.7);off.yz*=.6;
 vec4 v=masked(laid(3.,p,17.,.5,2.7,pixel),ramp(.3,5.2,off));
 v=stacked(v,laid(3.,p,4.7,1.3,.16,pixel));
 v=stacked(v,laid(7.,p,1.5,.4,.022,pixel));
 v.x-=.16;return v;
#else
 // Coasts: mountains on both sides of a wide bay.
 vec3 off=beside(p*.35,1.8);off.yz*=.35;
 vec4 v=masked(stacked(laid(0.,p,21.,.4+float(id),4.6,pixel),laid(0.,p,6.,1.4,.5,pixel)),ramp(1.1,5.2,off));
 v=stacked(v,stacked(laid(3.,p,4.3,.4,.22,pixel),laid(4.,p,1.9,1.2,.035,pixel)));
 v.x-=.34;return v;
#endif
}
vec3 groundEye(int id){
 if(id==4)return vec3(.28*sin(time*.14),.62+.1*sin(time*.105)+ascent.x*.67+ascent.y*4.,.24*time+yaw*.4+ascent.x*7.);
 float x=1.3*sin(yaw);
 if(id==9)return vec3(x,1.62+.10*sin(time*.09),.20*time);
 if(id==10)return vec3(x,2.05+.08*sin(time*.08),.16*time);
 if(id==8)return vec3(.5*x,.86+.06*sin(time*.1),.17*time);
 if(id==7)return vec3(x,.62+.04*sin(time*.11),.15*time);
 return vec3(x,.76+.06*sin(time*.73),.15*time);
}
// Rays are level over the depth t, so all pixels of a column cross the same stretch of ground.
vec3 groundRay(int id,vec2 p){
 vec3 ray=vec3(p.x,p.y,1.)/length(vec2(p.x,1.));
 if(id==4)ray.xz=turned(.10*sin(time*.1))*ray.xz;
 return ray;
}
float groundDepth(float i,float steps){return .75*pow(62.,i/(steps-1.))-.7;}

// From the height-normalized picture to the view above: x sideways, y above the horizon.
vec2 groundView(int id,vec2 p){
 if(id>6){p.x+=.12*sin(yaw)+pan;p.y+=.08*(tilt-.25);}
 if(id==3||id==12)return p+vec2(0.,.094+.008*sin(time*.63));
 return p+vec2(0.,.087);
}
