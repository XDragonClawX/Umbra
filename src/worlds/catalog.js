const worldNames=['Deep Space','Last Horizon','Rings of Eternity','Silent Shore','Frozen World','Rings of Uranus',"Sea of Clouds","Titan's Silence","Crystal Abyss","The Red Expanse","Broken Moon","Neptune's Eye","Eventide","The Void","Stellar Nursery"];
const worldLabels=['Freier Weltraum','Planetenrand','Planetenringe','Ozean','Eislandschaft','Eisriese','Wolkenmeer','Methanseen','Kristallgarten','Zwei Sonnen','Mondfragmente','Gassturm','Leuchtendes Meer','Fernes Licht','Sternentstehung'];

// Landscapes on the ground of a planet or moon stay in the code but are left out of the menu,
// Dream, the journeys and the flight.
const hiddenWorlds=[3,4,6,7,8,9,10,11,12]
const shownWorlds=worldNames.map((_,i)=>i).filter(i=>!hiddenWorlds.includes(i))

export { worldNames, worldLabels, hiddenWorlds, shownWorlds }
