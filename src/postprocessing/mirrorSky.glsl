varying vec2 st;uniform sampler2D universe;
void main(){gl_FragColor=texture2D(universe,vec2(1.-st.x,st.y)).bgra;}
