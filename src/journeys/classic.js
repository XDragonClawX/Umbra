const itinerary=[
 [0,3,'Silent Shore'],[150,4,'Frozen World'],[300,1,'Last Horizon'],[450,2,'Rings of Eternity'],
 [600,0,'Anflug'],[720,0,'Scheibendurchflug'],[840,3,'Heimkehr']
];
const stops=itinerary.map(x=>x[0]);

export { itinerary, stops }
