// Star Eater: shared by the strands and the star, so both use the camera of lens8.glsl.
// eater: angle of the star, its orbital radius, its size, how far it is stretched.
// tide: reach of the stream toward the hole, its trailing end, brightness, flare of the disc.
uniform vec4 eater,tide;
uniform float invDistance;
vec2 holeView(vec3 pos){
 float c=cos(tilt),s=sin(tilt);
 vec2 at=vec2(pos.x,pos.y*c-pos.z*s);
 // Light from behind the hole is bent around it: b' = (b + sqrt(b*b + 8d)) / 2.
 float behind=max(0.,-(pos.y*s+pos.z*c)),b=max(.001,length(at));
 at*=.5*(b+sqrt(b*b+8.*behind))/b;
 at*=zoom/12.8;
 return vec2(cos(bank)*at.x-sin(bank)*at.y,sin(bank)*at.x+cos(bank)*at.y)+vec2(pan,lift);
}
// Nothing behind the hole shows inside its shadow.
float unshadowed(vec3 pos){
 float c=cos(tilt),s=sin(tilt),behind=-(pos.y*s+pos.z*c),b=length(vec2(pos.x,pos.y*c-pos.z*s));
 return behind<0.?1.:mix(1.,smoothstep(2.95,3.5,.5*(b+sqrt(b*b+8.*behind))),smoothstep(0.,.5,behind));
}
// From the star (u=1) inward to the hot rim of the disc (u=0), along the disc's own rotation.
vec3 orbitPoint(float u,vec2 offset){
 float r=mix(2.5,eater.y,pow(u,.82));
 float a=eater.x-yaw+3.9*log(eater.y/r);
 r+=offset.x;
 return vec3(r*cos(a),.11*r*sin(a+yaw-.7)*u+offset.y,r*sin(a));
}
float viewScale(vec2 res){return min(res.y,res.x*1.12);}
