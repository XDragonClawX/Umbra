varying vec2 st;uniform sampler2D src;
void main(){vec2 p=1./vec2(textureSize(src,0));vec3 c=vec3(0.);
for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)c+=texture2D(src,st+vec2(x,y)*p*1.35).rgb*float((2-abs(x))*(2-abs(y)))/16.;
gl_FragColor=vec4(c,1.);}
