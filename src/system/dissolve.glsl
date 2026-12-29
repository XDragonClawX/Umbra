// The picture that was left behind: it keeps growing towards the body and fades out.
varying vec2 st;uniform sampler2D left;uniform vec3 leaving;
void main(){
 vec2 p=(st-.5)/leaving.y+.5;
 float a=smoothstep(0.,1.,leaving.x);
 gl_FragColor=vec4(texture2D(left,p).rgb,a);
}
