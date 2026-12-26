// The Wormhole: near scene outside the throat, far scene inside it. Colours are display values.
varying vec2 st;
uniform float whole;
uniform sampler2D src,farScene;
uniform highp sampler3D turbulence;
uniform vec2 res,eventPos;
// Radius on screen, light inside the tunnel, strength of the rim, brightness of the far side.
uniform vec4 portal;
uniform float time;
float field(vec3 p){return textureLod(turbulence,(p+.5)/96.,0.).r;}
float sq(float x){return x*x;}
vec2 fold(vec2 uv){return 1.-abs(mod(uv,2.)-1.);}
vec4 nearAt(vec2 p){return texture2D(src,fold(.5+p*vec2(res.y/res.x,1.)));}
vec3 farAt(vec2 p){return textureLod(farScene,fold(.5+p*vec2(res.y/res.x,1.)),0.).rgb;}
void main(){
 vec2 screen=(st-.5)*res/res.y;
 float R=portal.x;
 vec2 d=screen-eventPos;
 float rho=length(d)/max(R,.00001);
 vec2 dir=d/max(length(d),.00001);
 float edge=1.5/(res.y*max(R,.0004));
 vec4 col=texture2D(src,st);
 float inside=R<.0004?0.:1.-smoothstep(1.-edge,1.+edge,rho);
 if(R>=.0004&&inside<1.){
  // Outside, light passing the throat is bent like at an Einstein ring.
  float bend=R/max(rho,1.)*exp(-max(0.,rho-1.)*.55);
  col=nearAt(screen-dir*bend);
  col.a=max(col.a,.9*smoothstep(mix(.02,.24,whole),mix(.2,.6,whole),bend/R));
 }
 if(inside>0.){
  // Inside, the whole far side is squeezed toward the rim. Close up the view opens to normal.
  float k=sqrt(.2+R*R),x=min(rho,.9985);
  float squeeze=mix(1.,inversesqrt(1.-x*x),exp(-R*.8));
  vec2 q=eventPos*R/k+dir*k*x*squeeze;
  // Up close the far side fills the screen. Ease its margins in, or they would show mirrored.
  vec2 u=q/vec2(.5*res.x/res.y,.5);
  q=mix(q,q*pow(1.+pow(abs(u),vec2(6.)),vec2(-1./6.)),smoothstep(.18,.30,R));
  float split=.006*x*x*x/(1.+4.*R);
  vec3 view=vec3(farAt(q*(1.-split)).r,farAt(q).g,farAt(q*(1.+split)).b)*portal.w;
  view*=1.-.55*smoothstep(.86,1.,x)*exp(-R*2.);
  col=mix(col,vec4(view,.9),inside);
 }
 float a=atan(d.y,d.x);
 // A thin crown of light marks the throat.
 if(R>=.0004){
 float wave=field(vec3(cos(a)*7.,sin(a)*7.,time*.6));
 float gap=(rho-1.)*R;
 float rim=exp(-abs(gap)/(.0016+.0035*R))*(.55+1.1*wave)+.20*exp(-abs(gap)/(.018+.02*R))*(.4+wave);
 col.rgb+=portal.z*rim*mix(vec3(.42,.72,1.),vec3(1.,.78,.5),smoothstep(-.6,.8,sin(a+time*.13)));
 }
 // The passage: walls of light rushing past.
 if(portal.y>.0005){
  float depth=.24/max(.03,length(d)),far=smoothstep(.05,.22,length(d));
  vec2 around=vec2(cos(a+depth*.05),sin(a+depth*.05));
  float streak=field(vec3(around*13.,depth*1.4+time*5.))*field(vec3(around.yx*41.+9.,depth*.8+time*8.));
  vec3 wall=mix(vec3(.16,.42,.95),vec3(1.,.74,.42),smoothstep(.2,.8,field(vec3(around*2.+30.,depth+time*1.7))));
  vec3 tunnel=wall*(.16+2.4*mix(.13,pow(streak,1.5),far))+vec3(.75,.86,1.)*(exp(-length(d)*3.6)*.75+exp(-length(d)*13.)*.6);
  col=mix(col,vec4(tunnel,.9),portal.y);
 }
 gl_FragColor=col;
}
