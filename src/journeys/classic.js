const itinerary=[
 [0,5,'Rings of Uranus'],[150,14,'Stellar Nursery'],[300,1,'Last Horizon'],[450,2,'Rings of Eternity'],
 [600,0,'Anflug'],[720,0,'Scheibendurchflug'],[840,5,'Heimkehr']
];
const stops=itinerary.map(x=>x[0]);

export { itinerary, stops }
