# UMBRA 8.0 · Abyssal Gravity

Eine interaktive Three.js-Reise durch neun Phänomene und sieben Schauplätze mit neun Bildstilen und zwei Tonspuren.

![Planetenrand, Planetenringe, Ozean und Eislandschaft](scenes/worlds.jpg)

## Start

Das Repository herunterladen und `index.html` in einem Browser mit WebGL 2 öffnen. Die HTML-Datei enthält die gesamte Demo und funktioniert offline. Die Zusätze `#abyss`, `#ascension`, `#journey` und `#dream` starten die entsprechenden Modi direkt.

**W** öffnet die Szenenwahl, **J** startet die 15-minütige Journey und **D** den endlosen Dream-Modus. Mit **1–9** lässt sich der Bildstil wechseln. **S** öffnet den Stilmischer und **L** das Labor. **H** blendet die Oberfläche aus, **M** schaltet den Ton ein.

Bildstil, Farbwelt, Kontrast und Sättigung gelten auch für die Landschaft. Unter **S** lässt sich das mit „Landschaft einbeziehen“ abschalten, dann verändert der Stil nur den Himmel.

## Into the Abyss

**B** startet den fünfminütigen Tiefflug. Die Farbwelt Molten Gold begleitet den Anflug, den Wirbel bei 01:44, die Staubschichten und die Nahaufnahme der Lichtbögen. Unter **L** stehen zehn neue Regler. Die Grafikstufen berechnen bis zu zwei, vier und sechs Wirbel. Die Oberfläche im Vordergrund ist eine künstlerische Näherung im Shader `lens8.glsl`.

Unter **Studio → Export** lässt sich die Darstellung für Bildschirm, 16:9, 21:9 und 9:16 wählen. Videos werden bei festem Format mit angepasster Aufnahmeauflösung gerendert. Codec und tatsächliche Bildrate hängen vom Browser und der GPU ab.

## Phänomene und Ascension

**P** öffnet die Phänomenwahl. Die automatische Zuordnung des Schauplatzes lässt sich dort abschalten. „Original“ zeigt wieder das schwarze Loch ohne Lichtströme.

| Phänomen | Startszene | Bewegung |
|---|---|---|
| Celestial Falls | Frozen World | Goldene Ströme lösen sich aus dem Galaxienkern und stürzen ins Felsental |
| Reverse Gravity | Last Horizon | Materie steigt zum schwarzen Loch auf |
| Aurora Veil | Frozen World | Türkise und violette Schleier über dem Eis |
| Supernova | Silent Shore | Ein Stern kollabiert, Blitz und Stoßwelle beleuchten Meer und Berge, zurück bleibt ein Nebel aus Filamenten |
| Star Eater | Deep Space | Das schwarze Loch zieht einen Stern in die Länge und verschlingt ihn als Strom |
| Pulsar | Frozen World | Zwei Lichtkegel drehen sich und streichen einmal je Umlauf über das Tal |
| Wormhole | Frozen World | Eine Kugel zeigt den nächsten Schauplatz, kommt näher und nimmt die Kamera mit hinein |
| Quasar | Deep Space | Eine goldene Spiralscheibe mit Staubwall und Lichtstrahl dreht sich, bis der Kern aufflammt |
| Comet | Deep Space | Ein Komet kommt aus der Ferne, die Kamera begleitet ihn, dann zieht er dicht vorbei. Hinter ihm ein blauer Gasschweif und ein Fächer aus goldenem Staub |

Starfall Ocean und Tree of Creation sind ausgeblendet. Ihr Code ist noch vorhanden. Wer ihre Nummern in `main8.js` aus der Liste `hiddenFx` entfernt und neu baut, bekommt sie im Menü und in Dream zurück.

Fünf Phänomene laufen als Schleife: Supernova 70, Star Eater 80, Pulsar 9, Wormhole 64 und Quasar 46 Sekunden. Ihre Auswahl beginnt immer am Anfang. Der Durchflug des Wormhole kommt nach 46 Sekunden und wechselt den Schauplatz. In Journey und Ascension bleibt die Kugel nur sichtbar. Beim Star Eater halten die Flüge Abstand zum schwarzen Loch, die freie Steuerung ist davon ausgenommen.

**A** startet Ascension. Bei einfacher Geschwindigkeit dauert der Aufstieg 180 Sekunden. Für den Flug aus dem Tal bis über die Galaxie eignet sich Celestial Falls. Andere Phänomene behalten ihr eigenes Motiv. Die Steuerung im Labor gilt auch in Dream. Die Grafikstufe skaliert Faser- und Partikelzahlen, Cinematic verwendet die eingestellten Höchstwerte.

## Rings of Uranus

Der sechste Schauplatz zeigt einen Eisriesen dicht über seinen dunklen Ringen, mit treibenden Eis- und Gesteinsbrocken und der Sonne im Gegenlicht. Mit „Original“ steht die Sonne an der Stelle des schwarzen Lochs. Die Wahl der Szene stellt „Original“ ein und ersetzt die Farbwelt Molten Gold durch die natürlichen Farben, solange „Passenden Schauplatz wählen“ aktiv ist. Andere Phänomene erscheinen links hinter dem Planeten. Journey besucht diese Szene nicht.

## Sea of Clouds

Der siebte Schauplatz schwebt dicht über einem geschlossenen Wolkenmeer. Das Phänomen am Himmel ist die Lampe: Die Akkretionsscheibe färbt die Wolkenränder golden, Supernova, Pulsar, Quasar und Komet beleuchten sie in ihrer eigenen Farbe und Stärke. Die Schatten bleiben blaugrau. Mit dem schwarzen Loch neigt sich der Horizont langsam zur Seite und richtet sich wieder auf. Journey besucht diese Szene nicht.

## Journey

Bei einfacher Geschwindigkeit umfasst ein Durchgang 900 Sekunden. Die Szenen gehen jeweils über 20 Sekunden ineinander über. Die Kapitelauswahl und die Zeitleiste erlauben direkte Sprünge.

| Start | Kapitel |
|---|---|
| 00:00 | Silent Shore |
| 02:30 | Frozen World |
| 05:00 | Last Horizon |
| 07:30 | Rings of Eternity |
| 10:00 | Anflug im freien Weltraum |
| 12:00 | Scheibendurchflug |
| 14:00 | Heimkehr zum Ozean |

Im Dream-Modus wechseln die Kombinationen aus Schauplatz und Phänomen alle 92 Sekunden mit einer Überblendung von 18 Sekunden. Dreizehn Kapitel zeigen alle Phänomene des Menüs, die Ringe, den Eisriesen, das Wolkenmeer und den freien Weltraum. Im Kapitel des Wormhole wechselt der Schauplatz beim Durchflug. Stile und Farbwelten folgen einem eigenen 46-Sekunden-Takt. Bei 19:56 beginnt Into the Abyss mit Molten Gold. Nach 24:56 kehrt Dream zu den Lichtfällen zurück. Die manuelle Szenenwahl beendet die automatische Reise.

## Entwicklung

Mit Node.js und npm im Projektordner ausführen

```sh
npm ci
npm run build
```

Der Build erzeugt `index.html` aus `main8.js`, den GLSL-Shadern, den Oberflächenvorlagen und den Medien. `worlds7.glsl` berechnet die Landschaften und Spiegelungen. Die Laborregler dienen der künstlerischen Simulation.

`lens8.glsl` wird zweimal übersetzt. Ein Durchgang berechnet den Nebel in halber Auflösung, getrennt nach Schichten vor, zwischen und hinter den Scheibenschnitten. Der zweite setzt diese Schichten in voller Auflösung mit Scheibe, Sternen und Photonenringen zusammen. Ohne Float-Rendertargets läuft beides in einem Durchgang. Jeder Schritt wird auf die Gasschicht zugeschnitten. Was sich innerhalb eines Schritts zu weit dreht, geht in seinen Mittelwert über, sonst entstünden Wellenmuster im Schatten.

`ridge8.glsl` enthält das Gelände der Eislandschaft. `main8.js` berechnet daraus einmal pro Bild und Spalte die steilste Sichtlinie je Entfernung. `worlds7.glsl` findet den Boden darin mit einer binären Suche, statt jeden Bildpunkt einzeln abzuschreiten. Ohne Float-Rendertargets gilt der alte Weg.

`events8.glsl` zeichnet den Himmel für Supernova, Pulsar und Wormhole. `star8.glsl` zeichnet den Stern des Star Eater, `orbit8.glsl` enthält die gemeinsame Bahn von Stern und Strom. Für das Wormhole wird die nächste Landschaft unter gespiegeltem Himmel ein zweites Mal gerendert, `portal8.glsl` setzt beide zusammen. `quasar8.glsl` berechnet die Scheibe des Quasars mit ihrem Staubwall als beleuchtetes Relief, `comet8.glsl` zeichnet Kopf und Schweife des Kometen.

`giant8.glsl` berechnet Planet, Ringe und Sonne von Rings of Uranus als Teil von `worlds7.glsl`. `ice8.glsl` zeichnet davor bis zu 420 Brocken und 22.000 Staubkörner, die Grafikstufe bestimmt die Anzahl. Jeder Brocken ist ein Vielflächner, den der Shader als Schnitt mehrerer Ebenen berechnet. `tone8.glsl` enthält die gemeinsame Farbanpassung.

`clouds8.glsl` enthält das Wolkenmeer. Beim ersten Besuch entsteht daraus eine 3D-Textur mit den Wolkenformen. Danach durchläuft ein Durchgang in verringerter Auflösung die Wolken und verfolgt von jeder Stelle aus das Licht zur Lampe. Ein zweiter verbindet das Ergebnis mit den vorigen Bildern und gleicht dabei den Flug der Kamera aus. Den Planetenrand zeichnet `worlds7.glsl` in voller Auflösung. Himmel, den die Wolken verdecken, berechnet `lens8.glsl` nicht.

Landschaften werden in HDR gerendert. Danach folgen in `main8.js` Bloom, Tonwerte und Kantenglättung, zuletzt der Bildstil aus `art8.glsl`. Der Alphakanal von `worlds7.glsl` enthält die Abdeckung durch die Landschaft. Weiche Schatten im Tal berechnet nur die Stufe Cinematic.

## Automatische Veröffentlichung

Bei jedem Push eines Branches oder Tags mit diesem Workflow baut GitHub Actions die Demo neu. Auch Testbranches aktualisieren die öffentliche Seite. Bei parallelen Pushes hat der jüngste Stand Vorrang. Ein manueller Start ist über **Actions → Publish UMBRA demo → Run workflow** möglich.

Der Build übergibt nur die erzeugte `index.html` an einen getrennten Job. Dieser aktualisiert bei Änderungen den Branch `main` von [Umbra-Demo](https://github.com/XDragonClawX/Umbra-Demo). GitHub Pages veröffentlicht die [Demo](https://xdragonclawx.github.io/Umbra-Demo/). Änderungen direkt in der öffentlichen HTML-Datei werden beim nächsten Build überschrieben.

Der Schlüssel `UMBRA_DEMO_DEPLOY_KEY` liegt als Actions-Secret im privaten Repository und gehört zum schreibberechtigten Deploy-Key des Demo-Repositorys. Nur vertrauenswürdige Personen sollten Änderungen an Workflows und veröffentlichbaren Branches vornehmen.
