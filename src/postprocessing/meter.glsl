uniform sampler2D b6,previous;uniform float dt;
void main(){
 float lum=0.;
 for(int i=0;i<8;i++)for(int j=0;j<5;j++){
 vec3 v=texture2D(b6,(vec2(i,j)+.5)/vec2(8.,5.)).rgb;
 lum+=log(1.+dot(v,vec3(.21,.72,.07))*5.);
 }
 float target=clamp(1.38/(1.+lum*.018),.51,1.28)*.5;
 float old=texture2D(previous,vec2(.5)).r;
 gl_FragColor=vec4(mix(old,target,1.-exp(-dt*(target<old?2.7:1.35))),0.,0.,1.);
}
