// Reads a picture of lower resolution with a Catmull-Rom filter, which keeps threads and edges
// crisp where linear steps would show as facets.
vec4 resample(sampler2D from,vec2 uv){
 vec2 size=vec2(textureSize(from,0)),at=uv*size,c=floor(at-.5)+.5,f=at-c;
 vec2 w0=f*(-.5+f*(1.-.5*f)),w1=1.+f*f*(-2.5+1.5*f),w2=f*(.5+f*(2.-1.5*f)),w3=f*f*(-.5+.5*f);
 vec2 w=w1+w2,a=(c-1.)/size,b=(c+w2/w)/size,d=(c+2.)/size;
 vec4 v=(texture2D(from,vec2(b.x,a.y))*w0.y+texture2D(from,vec2(b.x,d.y))*w3.y+texture2D(from,b)*w.y)*w.x;
 v+=(texture2D(from,vec2(a.x,b.y))*w0.x+texture2D(from,vec2(d.x,b.y))*w3.x)*w.y;
 return max(v/(w.x*w.y+w.x*(w0.y+w3.y)+w.y*(w0.x+w3.x)),0.);
}
