varying vec2 st;uniform sampler2D b3,g0,exposure;uniform float exp5;
void main(){
 vec2 p=1./vec2(textureSize(g0,0));
 float ground=.25*(texture2D(g0,st-p).a+texture2D(g0,st+p).a+texture2D(g0,st+p*vec2(1.,-1.)).a+texture2D(g0,st+p*vec2(-1.,1.)).a);
 gl_FragColor=vec4(texture2D(b3,st).rgb*(1.-ground)*exp5*texture2D(exposure,vec2(.5)).r,1.);
}
