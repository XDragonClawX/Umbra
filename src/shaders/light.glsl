// Physically based light shared by all grounds. A white matte surface facing a light of
// strength 1 returns 1, so the values can be compared with the sky.
uniform highp sampler2DArray reliefs;
// Height, slope in both directions per repeat, openness. The level of detail follows the size of
// the pixel on the ground, given in repeats of the map.
vec4 relief(float layer,vec2 uv,float pixel){
 vec4 v=textureLod(reliefs,vec3(uv,layer),max(0.,log2(max(1e-7,pixel)*float(textureSize(reliefs,0).x))));
 #ifdef COARSE
 vec2 k=2.*v.yz-1.;v.x*=2.;v.yz=4.*k/max(vec2(.02),1.-abs(k));
 #endif
 return v;
}
float five(float v){v=clamp(v,0.,1.);float w=v*v;return w*w*v;}
// GGX distribution with the matching visibility term, and a matte part after Burley.
vec3 lit(vec3 N,vec3 V,vec3 L,vec3 albedo,float rough,float f0){
 float nl=dot(N,L);
 if(nl<=0.)return vec3(0.);
 vec3 H=normalize(L+V);
 float nv=max(.02,dot(N,V)),nh=clamp(dot(N,H),0.,1.),lh=clamp(dot(L,H),0.,1.);
 float a=max(.002,rough*rough),q=nh*nh*(a*a-1.)+1.;
 float D=a*a/(q*q),G=.5/mix(2.*nl*nv,nl+nv,a),F=f0+(1.-f0)*five(1.-lh);
 float grazing=.5+2.*rough*lh*lh-1.;
 float matte=(1.+grazing*five(1.-nl))*(1.+grazing*five(1.-nv));
 return nl*(albedo*matte*(1.-F)+vec3(min(3.,D*G*F)));
}
// Light from the whole sky: matte part by direction, glossy part after Karis.
vec3 surrounded(vec3 N,vec3 V,vec3 albedo,float rough,float f0,float open,vec3 above,vec3 below,vec3 mirrored){
 float nv=clamp(dot(N,V),0.,1.);
 vec4 r=rough*vec4(-1.,-.0275,-.572,.022)+vec4(1.,.0425,1.04,-.04);
 float k=min(r.x*r.x,exp2(-9.28*nv))*r.x+r.y;
 vec2 ab=vec2(-1.04,1.04)*k+r.zw;
 // Narrow places lose the reflection before the matte light.
 float seen=clamp(pow(nv+open,exp2(-16.*rough-1.))-1.+open,0.,1.);
 // Light bounced between bright walls brightens and tints hollows.
 vec3 bounce=max(vec3(open),((2.04*albedo-.33)*open-4.80*albedo+.64)*open*open+(2.76*albedo+.69)*open);
 return albedo*mix(below,above,.5+.5*N.y)*bounce+mirrored*(f0*ab.x+ab.y)*seen;
}
// A map laid over a rounded body from three sides: height, and slope in space.
vec4 wrapped(float layer,vec3 q,float tile,float pixel){
 vec3 w=pow(abs(normalize(q)),vec3(4.));w/=w.x+w.y+w.z;
 vec4 a=relief(layer,q.yz/tile+.13,pixel/tile),b=relief(layer,q.zx/tile+.41,pixel/tile),c=relief(layer,q.xy/tile+.77,pixel/tile);
 return vec4(a.x*w.x+b.x*w.y+c.x*w.z,(w.x*vec3(0.,a.yz)+w.y*vec3(b.z,0.,b.y)+w.z*vec3(c.yz,0.))/tile);
}
// Cloud belts drawn out along the wind: a map wound twice around the axis y.
vec4 belts(vec3 q,float drift,float pixel){
 float away=max(.12,length(q.xz));
 vec4 r=relief(1.,vec2(atan(q.z,q.x)/3.14159+.3*drift,q.y*1.7+.12*drift),pixel*1.7);
 return vec4(r.x,.318*r.y*vec3(-q.z,0.,q.x)/(away*away)+vec3(0.,1.7*r.z,0.));
}
// How much brighter or darker a displaced surface is than the smooth body underneath.
float raised(vec3 N,vec3 slope,vec3 L,float depth){
 vec3 bent=normalize(N-depth*(slope-dot(slope,N)*N));
 float even=dot(N,L);
 return clamp(1.+(dot(bent,L)-even)/max(.30,even+.30),.12,2.4);
}
