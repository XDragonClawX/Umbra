function journeyPose(t,base,windowed){
 const s=Math.sin,c=Math.cos,a=t*Math.PI/450;
 const high=windowed(t,225,370,441,570),rise=windowed(t,479,565,650,703);
 const approach=windowed(t,595,748,803,878);
 const dive=windowed(t,720,774,788,846);
 return [.18+.5*high+.93*rise+.092*s(a*7)-.16*dive,
 .85+.09*c(6*a)-.24*high+.96*approach+.72*dive,
 .12*s(a*5)-.08*dive,.062*s(a*4),.024*c(7*a),base+3*a-.43*s(3*a)]
}

export { journeyPose }
