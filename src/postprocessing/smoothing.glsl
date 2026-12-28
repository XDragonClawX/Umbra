varying vec2 st;uniform sampler2D src;uniform float whole;
float luma(vec4 c){return dot(c.rgb,vec3(.299,.587,.114));}
// A style pass still needs the coverage. The canvas has to be opaque.
void show(vec4 c){gl_FragColor=vec4(c.rgb,whole>.5?c.a:1.);}
void main(){
 vec2 p=1./vec2(textureSize(src,0));
 vec4 mid=texture2D(src,st),nw=texture2D(src,st-p),ne=texture2D(src,st+p*vec2(1.,-1.)),sw=texture2D(src,st+p*vec2(-1.,1.)),se=texture2D(src,st+p);
 show(mid);
 float ground=smoothstep(.93,1.,max(mid.a,max(max(nw.a,ne.a),max(sw.a,se.a))));
 float a=luma(nw),b=luma(ne),c=luma(sw),d=luma(se),m=luma(mid);
 float low=min(m,min(min(a,b),min(c,d))),high=max(m,max(max(a,b),max(c,d)));
 if(ground<=0.||high-low<max(.03,high*.11))return;
 vec2 dir=vec2(c+d-a-b,a+c-b-d);
 dir=clamp(dir/(min(abs(dir.x),abs(dir.y))+max((a+b+c+d)*.03125,.0078)),-8.,8.)*p;
 vec4 near=.5*(texture2D(src,st-dir/6.)+texture2D(src,st+dir/6.));
 vec4 far=.5*near+.25*(texture2D(src,st-dir*.5)+texture2D(src,st+dir*.5));
 float l=luma(far);
 show(mix(mid,l<low||l>high?near:far,ground));
}
