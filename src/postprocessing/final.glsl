varying vec2 st;uniform sampler2D b0,b1,b2,b3,b4,b5,b6,zTex,exposure,stripe;
uniform float blur5,bloom5,exp5,grain5,rays,lens5,chromatic,zoom;uniform int mode,tier;uniform float time,focus,shutter,pan,lift;uniform vec2 res;
void main(){
 vec3 c=texture2D(b0,st).rgb;
 if(mode==0){
 vec2 p=st-.5,off=p*dot(p,p)*.002*chromatic;
 float z=texture2D(zTex,st).r;
 vec3 fine=texture2D(b1,st).rgb;
 vec3 soft=texture2D(b2,st).rgb;
 if(tier>0){
 c.r=mix(c.r,texture2D(b0,st+off).r,.48);
 c.b=mix(c.b,texture2D(b0,st-off).b,.48);
 }
 float coc=focus*(z>.98?.53:smoothstep(.04,.31,abs(z-.25))*.72);
 c=mix(c,mix(fine,soft,.38),coc);

 if(blur5>0.&&shutter>0.&&tier>0){
  vec2 rel=(st-.5-vec2(pan,lift))*res/min(res.y,res.x*1.12);
  float radius=length(rel)/zoom;
  vec2 vel=vec2(-rel.y,rel.x)*min(res.y,res.x*1.12)/res;
  vel*=.0034*blur5*shutter/(.11+radius*radius*4.);
  vec3 trail=texture2D(b0,st+vel).rgb+texture2D(b0,st-vel).rgb;
  c=mix(c,.5*trail,.22*(1.-smoothstep(.19,.62,radius))*smoothstep(.1,.76,c.r));
 }
 vec3 wide=texture2D(b4,st).rgb;
 c+=bloom5*mix(.26,.86,smoothstep(.0,.6,c.r))*(.045*fine+.052*soft+.11*texture2D(b3,st).rgb+.15*wide+.16*texture2D(b5,st).rgb+.105*texture2D(b6,st).rgb);

 vec2 axis=st-.5-vec2(pan,lift);
 vec3 beam=vec3(0.);
 for(int j=1;j<=10;j++){
  float t=float(j)*.048;
  vec3 b=texture2D(b2,st-axis*t).rgb;
  beam+=b*smoothstep(.72,3.8,dot(b,vec3(.29,.57,.14)))*(1.-t);
 }
 c+=rays*.009*beam;
 c+=lens5*texture2D(stripe,st).rgb*vec3(.86,.95,1.35);
 c*=exp5*2.*texture2D(exposure,vec2(.5)).r*(1.-.67*dot(p,p));
 c=1.-exp(-c);
 c+=vec3(.00028,.00065,.0016)*(1.-smoothstep(.0,.085,c.r));
 c*=vec3(1.,.992,.975);
 }else c=1.-exp(-c);
 float grain=fract(52.982*fract(dot(gl_FragCoord.xy+floor(time*24.)*vec2(.7,.47),vec2(.06711,.005837))))-.5;
 gl_FragColor=vec4(pow(max(c,vec3(0.)),vec3(.47))+grain*.012*grain5,1.);
}
