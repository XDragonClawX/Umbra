// Ground of the Frozen World, shared by the landscape and by the pass that traces its skyline.
// Straight interpolation would fold the ground along the lattice of the noise.
vec2 eased(vec2 p){vec2 f=fract(p);return floor(p)+f*f*(3.-2.*f);}
// Hardware filtering resolves 1/256 texel, coarser than the step used for the
// normals. Interpolate those samples in full precision.
float exactNoise(vec2 p){
 vec2 f=fract(p);ivec2 a=ivec2(floor(p));f*=f*(3.-2.*f);
 vec4 v=vec4(texelFetch(noise,a&511,0).r,texelFetch(noise,(a+ivec2(1,0))&511,0).r,
  texelFetch(noise,(a+ivec2(0,1))&511,0).r,texelFetch(noise,(a+1)&511,0).r);
 return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}
float terrain(vec2 p,bool exact){
 float corridor=abs(p.x+.53*sin(p.y*.59)+.3*sin(p.y*1.61));
 float ridge=smoothstep(.84,4.4,corridor);
 float rock=0.,w=.59;
 vec2 q=p*.62;
 for(int j=0;j<5;j++){
  float tooth=1.-abs((exact?exactNoise(q):textureLod(noise,(eased(q)+.5)/512.,0.).r)*2.-1.);
  rock+=w*tooth*tooth;
  q=mat2(1.66,1.31,-1.31,1.66)*q+13.;w*=.48;
 }
 return .11*rock+ridge*(.28+3.51*rock)*(1.-.86*fx[5]-.56*fx[4]-.56*ascent.x);
}
vec3 iceCamera(){
 return vec3(.28*sin(time*.14),.67+.1*sin(time*.105)+ascent.x*.67+ascent.y*4.,.24*time+yaw*.4+ascent.x*7.);
}
// Sample a common set of horizontal depths along each column to keep the skyline contiguous.
vec3 iceRay(vec2 p){
 vec3 ray=vec3(p.x,p.y+.087,1.)/length(vec2(p.x,1.));
 float a=.10*sin(time*.1);
 ray.xz=mat2(cos(a),sin(a),-sin(a),cos(a))*ray.xz;
 return ray;
}
float iceDepth(float i,float steps){return .75*pow(47.6,i/(steps-1.))-.7;}
