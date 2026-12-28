// Look controls shared by the landscapes and the ice in front of the ringed giant.
uniform float colorMix,contrast5,sat5,exp5,whole;
uniform vec3 lowTone,midTone,highTone;
vec3 grade(vec3 col){
 col*=sqrt(exp5);
 if(whole>.5)return col;
 float value=dot(col,vec3(.27,.59,.14));
 vec3 pal=mix(lowTone,midTone,smoothstep(.0,.54,value));
 pal=mix(pal,highTone,smoothstep(.5,.91,value));
 col=mix(col,pal,colorMix*.82);
 return max(vec3(0.),(mix(vec3(value),col,sat5)-.28)*contrast5+.28);
}
