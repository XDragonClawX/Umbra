varying vec2 st;uniform sampler2D src,g0,g1,g2,g3,g4,s0,s1,s2,s3;
uniform float bloom5,whole,styles[9],amount,colorMix,time;uniform vec3 midTone,highTone;
void main(){
 vec4 v=texture2D(src,st);
 vec3 c=toLinear(v.rgb);
 vec3 glow=.045*texture2D(g0,st).rgb+.055*texture2D(g1,st).rgb+.065*texture2D(g2,st).rgb+.065*texture2D(g3,st).rgb+.05*texture2D(g4,st).rgb;
 vec3 spill=1.-exp(-.13*texture2D(s0,st).rgb-.17*texture2D(s1,st).rgb-.15*texture2D(s2,st).rgb-.08*texture2D(s3,st).rgb);
 if(whole<.5){
  spill*=mix(1.,styles[0],amount);
  spill=mix(spill,dot(spill,vec3(.27,.59,.14))*2.*toLinear(mix(midTone,highTone,.5)),colorMix);
 }
 c+=bloom5*(glow+v.a*spill);
 // Overexposed light keeps part of its hue instead of clipping each channel.
 float peak=max(1.,max(c.r,max(c.g,c.b)));
 c=mix(min(c,vec3(1.)),mix(c/peak,vec3(1.),(1.-1./peak)*.6),.4);
 float dither=fract(52.982*fract(dot(gl_FragCoord.xy+5.588*floor(time*24.),vec2(.06711,.005837))))-.5;
 gl_FragColor=vec4(pow(c,vec3(.47))+dither/255.,v.a);
}
