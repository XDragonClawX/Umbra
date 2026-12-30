// The cloud of the Stellar Nursery: its light in rgb, in a what still shines through.
// It is soft and costly, so it is worked out ahead at half resolution (see drawSoft in Renderer.js).
vec4 dustCloud(vec2 p){
 // Integrate a moving volume along the sight line.
 // Dark dust in front of glowing gas. Young stars light their surroundings from within.
 vec3 ray=normalize(vec3(p,.86)),sum=vec3(0.);
 // The middle stays open for whatever appears in the sky.
 float trans=1.,away=dot(p-vec2(.05,.10),p-vec2(.05,.10)),clear=.190*exp(-2.1*away),calm=1.-.985*exp(-7.*away*away-1.2*away);
 int steps=tier==0?12:tier==1?20:28;
 for(int j=0;j<32;j++){
  if(j>=steps||trans<.02)break;
  float far=2.2+(float(j)+.5)*15./float(steps);
  vec3 at=ray*far,q=at*.66+vec3(1.3*yaw,.4,time*.04);
  vec3 bend=vec3(soft(q*1.1),soft(q*1.1+17.),soft(q*1.1+38.))-.5;q+=1.3*bend;
  float big=soft(q*.8+5.),mid=soft(q*1.9),small=soft(q*4.1+9.),fine=.6*soft(q*8.7+3.)+.4*soft(q*18.1+7.);
  float g=.47*big+.28*mid+.16*small+.09*fine-clear,body=smoothstep(.486,.560+.0045*far,g)*calm;
  float a=1.-exp(-body*46./float(steps));
  if(a<.004)continue;
  // Three clusters of young stars in the depth of the cloud. The side facing them glows.
  vec3 to1=vec3(-2.6,1.5,9.)-at,to2=vec3(4.6,2.4,12.)-at,to3=vec3(1.2,-2.6,7.)-at;
  float d1=length(to1),d2=length(to2),d3=length(to3);
  float g1=2.4*exp(-d1*.42),g2=2.6*exp(-d2*.36),g3=1.5*exp(-d3*.60);
  vec3 to=normalize(g1*to1/d1+g2*to2/d2+g3*to3/d3+.0001);
  float ahead=.47*soft((q+.34*to)*.8+5.)+.28*soft((q+.34*to)*1.9)+.16*small+.09*fine-clear;
  float open=sat(.42+9.*(g-ahead)),edge=1.-smoothstep(.49,.585,g),fold=exp(-(abs(mid-.5)+.8*abs(small-.5))*16.);
  vec3 tint=mix(vec3(.92,.66,.40),vec3(.62,.38,.22),smoothstep(.42,.62,soft(q*.8+40.)));
  tint=mix(tint,vec3(.34,.52,.55),.70*smoothstep(.56,.72,soft(q*.7+63.)));
  vec3 shine=(g1+g2+g3)*vec3(1.10,.80,.50)*open*(.45+1.1*fine)*(.16+.9*edge+.7*fold);
  sum+=trans*a*(tint*(.012+.10*edge*open+.16*fold*open)+tint*shine*1.35+shine*.10);
  trans*=1.-a;
 }
 return vec4(sum,trans);
}
