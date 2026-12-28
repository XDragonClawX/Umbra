const shots=[
 [.21,.59,.095,.03,0],
 [.16,.81,.15,0,0],
 [.098,1.05,.23,.05,.03],
 [.062,1.35,.33,.15,.06],
 [.21,1.42,.21,.08,.04],
 [.32,1.24,-.04,-.025,-.02],
 [.153,1.21,-.175,.045,.02],
 [-.079,1.31,-.23,-.025,-.03],
 [.155,1.64,-.21,-.18,-.075],
 [.24,3.54,.12,-.60,-.28],
 [.39,2.2,.32,-.22,-.23],
 [.91,1.12,.42,-.045,-.07],
 [1.36,.71,.24,.015,0],
 [1.43,.88,-.095,-.025,.005],
 [.66,.94,-.155,.01,.035],
 [.26,.83,.002,.055,.012]
];
const keys=['tilt','zoom','bank','pan','lift','yaw'];
function tourAt(t,base){
 let i=Math.floor(t/7.5),f=t/7.5-i,N=shots.length,theta=t*Math.PI*2/120;
 const pose=shots[0].map((_,k)=>{
  let [a,b,c,d]=[-1,0,1,2].map(j=>shots[(i+j+N)%N][k]);
  return b+.5*f*((c-a)+f*((2*a-5*b+4*c-d)+f*(3*(b-c)+d-a)))
 });
 pose.push(base+theta-.21*Math.sin(theta*2));
 return pose
}
function abyssPose(t,base,smooth,windowed){
 const ramp=(a,b)=>smooth(t,a,b);
 const low=windowed(t,44,114,224,288),orbit=ramp(117,204),close=windowed(t,200,257,262,298);
 const angle=orbit*2*Math.PI;
 return [.29-.224*low+.06*close,.42+.45*ramp(0,98)+.39*low+.87*close-.45*ramp(267,300),
 -.69+.47*ramp(5,104)+.13*Math.sin(angle)+.14*close-.47*ramp(267,300),
 .042*Math.sin(angle)+.062*Math.sin(t*.02094395),.024+.119*low+.05*close,
 base+2*Math.PI*ramp(0,300)+angle*.24-.24*2*Math.PI*ramp(206,300)]
}

export {keys,tourAt,abyssPose}
