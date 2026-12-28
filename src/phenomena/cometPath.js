const chase=[[0,.60,.32,11],[4,.42,.22,4.6],[9,.05,.02,1.8],[16,-.42,-.16,1.1],[23,-.06,-.06,1.35],[30,-.42,-.17,1],[34.5,-.62,-.24,.72],[38,-1.5,-.62,.5],[41,-3.6,-1.6,.42],[44,-6,-2.7,.4]];
const crossing=[[0,.72,.19,4.2],[6,.52,.15,2.2],[16,.18,.08,1.4],[26,-.28,.01,1.1],[35,-.78,-.04,1],[40,-1.25,-.09,1],[44,-1.8,-.15,1]];
function follow(path,t){
 let i=1;while(i<path.length-2&&t>path[i][0])i++;
 const at=j=>path[Math.min(path.length-1,Math.max(0,j))],a=at(i-1),b=at(i),h=b[0]-a[0],u=Math.min(1,Math.max(0,(t-a[0])/h));
 const value=(p,k)=>k===3?Math.log(p[3]):p[k],slope=(p,q,k)=>q[0]===p[0]?0:(value(q,k)-value(p,k))/(q[0]-p[0]);
 return [1,2,3].map(k=>{const p=value(a,k),q=value(b,k),m=slope(at(i-2),b,k)*h,n=slope(a,at(i+1),k)*h;
  return p+u*(m+u*(3*(q-p)-2*m-n+u*(2*(p-q)+m+n)))});
}

export { follow, crossing, chase }
