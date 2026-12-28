varying vec2 st;uniform sampler2D src,universe;
void main(){
 vec2 p=1./vec2(textureSize(src,0));vec3 sum=vec3(0.);float ground=0.;
 for(int i=0;i<4;i++){
  vec2 at=st+p*vec2(i%2==0?-1.:1.,i<2?-1.:1.);
  vec4 v=texture2D(src,at);
  vec3 added=max(vec3(0.),toLinear(v.rgb)-(1.-v.a)*toLinear(texture2D(universe,at).rgb));
  float peak=max(added.r,max(added.g,added.b));
  sum+=added*smoothstep(.3,1.3,peak)/(1.+.2*peak);
  ground+=v.a;
 }
 gl_FragColor=vec4(sum,ground)*.25;
}
