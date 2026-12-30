// Rocks right in front of the lens, softened by a small disc of samples. Alpha is what they cover.
varying vec2 st;
uniform sampler2D sysSoft;
uniform vec2 res;
uniform float sysFade;
void main(){
 // The one at the right edge is the closest.
 float wide=mix(.0009,.0050,smoothstep(.74,.84,st.x));vec4 sum=vec4(0.);
 for(int i=0;i<28;i++){
  float k=float(i)+.5,a=k*2.39996,r=sqrt(k/28.)*wide;
  sum+=texture2D(sysSoft,st+vec2(cos(a),sin(a)*res.x/res.y)*r);
 }
 gl_FragColor=sum/28.*sysFade;
}
