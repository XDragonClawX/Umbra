// Vanishing velocity and acceleration at both ends prevent a visible start or stop.
export function transition(seconds,duration){
 const u=Math.max(0,Math.min(1,seconds/duration))
 return u*u*u*(10+u*(6*u-15))
}
export function eventTime(rows,k,clock){
 while(k>0&&rows[k-1][3]===rows[k][3])k--
 return clock-rows[k][0]
}
