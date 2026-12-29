// The disc shares its normal with the orbiting fragments in world space.
uniform vec3 discNormal;
uniform float silverPhase;
vec3 silverHole(vec3 ray,vec3 v,vec3 skyColor){
 float dist=length(v);
 vec3 axis=v/dist;
 vec3 across=discNormal-axis*dot(discNormal,axis);
 float inclination=dot(-axis,discNormal);
 vec3 normal=normalize(across+vec3(.000001,0.,0.));
 vec3 along=cross(normal,axis);
 vec2 p=vec2(dot(ray,along),dot(ray,normal))*dist/29.;
 float r=length(p);
 if(r>7.)return skyColor;
 float px=clamp(dist*lens.y/(res.y*29.),.0008,.22);
 float t=silverPhase;
 float angle=atan(p.y,p.x);
 vec2 dir=p/max(.0001,r);
 float shear=angle+1.94*log(.3+r)+t*.17;
 vec2 arc=vec2(cos(shear),sin(shear));
 float wind=fb(vec3(arc*4.8,r*2.7+.3*t));
 float swirl=fb(vec3(arc*11.+wind*2.,r*9.-t*.32));
 float fine=fb(vec3(arc*27.,r*61.+wind*6.-t*.58));
 float strand=.32+.68*smoothstep(.15,.83,swirl*.52+fine*.48);
 float asymmetry=.8+.23*dir.x+.14*dir.y;
 vec3 ivory=vec3(1.,.945,.84);
 vec3 silver=vec3(.71,.81,.94);
 vec3 tint=mix(silver,ivory,smoothstep(.2,.72,wind));
 float inside=smoothstep(.965-px,.965+px,r);
 float delta=max(0.,r-.975);
 float photon=exp(-abs(r-.99)/(.009+px*.58));
 float lensArc=exp(-delta*5.2)*(.3+1.2*strand);
 float threads=.37+.63*pow(.5+.5*cos((r+wind*.22+swirl*.11)*76.),2.);
 float tail=exp(-delta*1.52)*strand*threads;
 vec3 c=skyColor*.48;
 c+=ivory*photon*1.92+tint*asymmetry*(lensArc*1.38+tail*.8);
 // Fine returning streams surround the bright inner caustic.
 float path=r+.4*sin(2.*shear+.65*wind)+.16*(swirl-.5);
 float shell=exp(-abs(path-2.17)*6.)+.36*exp(-abs(path-3.23)*8.);
 c+=tint*shell*pow(swirl,3.)*strand*.91;
 c*=inside;
 // A warped secondary image lies behind the foreground sheet.
 float h=max(.036,abs(inclination));
 vec2 warped=p*(1.-1.04/max(.04,r*r));
 float ring=length(warped*vec2(.51,1./(.15+h)));
 float arcGlow=exp(-abs(ring-.96)*2.65);
 c+=tint*arcGlow*strand*(.52+1.33*fine)*inside;
 // Along the near rim, optically dense dust obscures the photons behind it.
 float offset=-inclination*sqrt(max(1.,5.3-.16*p.x*p.x));
 float y=p.y-offset+.03*(wind-.5);
 vec3 flow=vec3(p.x*.92-t*.27,y*12.,t*.11);
 float warp=fb(flow);
 float filaments=fb(vec3(flow.x*5.,y*48.+warp*7.+swirl*1.2,flow.z));
 float width=.054+.049*abs(p.x)+.08*h;
 float s=abs(y+.058*(warp-.5))/width;
 float gas=exp(-s*(.68+warp))*(.25+filaments*1.45);
 float horizon=1.-smoothstep(3.,6.9,abs(p.x));
 float opacity=(1.-exp(-gas*5.))*horizon;
 float edge=exp(-abs(s-1.6)*1.3);
 vec3 material=tint*(.004+pow(filaments,4.)*.18+edge*.24)*(.25+.75*warp);
 material+=ivory*pow(filaments,9.)*2.;
 c=mix(c,material,opacity);
 c+=tint*horizon*exp(-s*.34)*smoothstep(.75,2.7,s)*(.09+1.1*pow(filaments,3.));
 c*=mix(.006,1.,smoothstep(.88,.982,r));
 return mix(skyColor,c,(1.-smoothstep(4.8,7.,r))*smoothstep(0.,.35,dot(axis,ray)));
}
