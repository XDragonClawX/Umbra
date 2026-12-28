varying vec2 st;uniform sampler2D b3;
void main(){
 vec3 total=vec3(0.);
 for(int i=-54;i<=54;i++){
  float h=float(i)*.0046;
  vec3 v=texture2D(b3,vec2(st.x+h,st.y)).rgb;
  float lum=dot(v,vec3(.32,.59,.09));
  total+=v*smoothstep(1.38,4.,lum)*exp(-abs(h)*13.);
 }
 gl_FragColor=vec4(total*.00235,1.);
}
