# UMBRA 9.0 · Beyond Infinity

Interaktive WebGL-2-Reise mit sechs Schauplätzen im All, 18 sichtbaren Himmelsmotiven (inklusive Original), neun Bildstilen und zwei Tonspuren.

![Rings of Eternity](assets/scenes/2.jpg)

## Starten

[Silver Horizon](https://xdragonclawx.github.io/Umbra-Demo/#silver) ist ein achtsekündiger Kameraflug um das Schwarze Loch. Die Kamera rollt beim Anflug über die leuchtende Scheibe und kehrt nahtlos zum Ausgangspunkt zurück. Im [durchgehenden Rundflug](https://xdragonclawx.github.io/Umbra-Demo/#flight) erscheint das Schwarze Loch ab 5:00. Im Hauptmenü oder unter **Studio → Reise → Schwarzes Loch** kannst du für den Rundflug zwischen **Klassisch** (Standard) und **Silver Horizon** wechseln. Der Browser speichert deine Wahl. Beide Ansichten lassen sich im Programmmenü auswählen.

Die fertige HTML-Datei in Edge, Chrome oder einem anderen Browser mit WebGL 2 öffnen. Alle Medien sind darin enthalten. Für die Entwicklung mit Node.js 22 im Projektverzeichnis ausführen:

```sh
npm ci
npm test
npm run build
```

Danach liegt die Offline-Version in `dist/index.html`. Mit `npm run dev` entsteht eine unkomprimierte Fassung mit eingebetteter Source Map in `dist/dev.html`. Nach Änderungen erneut bauen.

## Bedienung

**[3D-Rundflug direkt starten](https://xdragonclawx.github.io/Umbra-Demo/#flight)** oder im Startmenü „Alle Welten · 3D“ wählen. Diese Reise besucht alle sechs Schauplätze auf einer geschlossenen Bahn in sechs Minuten. Ziehen schwenkt die Kamera während des Flugs, das Mausrad zoomt, ein Doppelklick stellt die geführte Blickrichtung wieder her. Über die Kapitel und die Zeitleiste sind direkte Sprünge möglich. Die automatische Fahrt selbst enthält keine Schnitte oder Szenenüberblendungen.

Die 3D-Route führt von Last Horizon über Rings of Uranus, Rings of Eternity, Stellar Nursery und The Void zum Schwarzen Loch in Deep Space und zurück.

### Das Sonnensystem als Hauptmenü

Die Startseite zeigt ein Sonnensystem: links die angeschnittene Sonne mit ihren Flammen, davor eine Scheibe aus Staub, auf die die Planeten lange Schatten werfen, im Vordergrund unscharfe Felsbrocken. Ein Klick auf einen Himmelskörper fliegt dorthin und blendet in dessen Szene über. Dasselbe geschieht beim Heranzoomen mit dem Mausrad oder mit zwei Fingern. Am Anfang des Zooms lässt sich noch umkehren.

| Himmelskörper | Szene |
| --- | --- |
| Sonne | Schwarzes Loch |
| Merkur | Solar Prominence |
| Venus | Total Eclipse |
| Erde | Last Horizon mit Polarlicht |
| Mars | Comet |
| Jupiter | Planetary Collision |
| Saturn | Rings of Eternity |
| Uranus | Rings of Uranus |
| Neptun | The Void |
| Milchstraße | Stellar Nursery mit Cosmic Web |

Die Schaltfläche „Sonnensystem“, die Wortmarke oben links und Esc führen aus jeder Szene zurück. Mit den Pfeiltasten und der Eingabetaste lassen sich die Körper auch ohne Maus ansteuern. Auch ihre Namen sind anklickbar. In jeder Szene steht dieselbe Auswahl als kleine Planetenreihe am oberen Rand: Ein Klick fliegt direkt weiter, der aktuelle Ort ist hervorgehoben. Ist im System weniger Bewegung eingestellt, entfällt der Anflug. Reiseauswahl, Erkunden, Dream und Studio liegen am Rand der Startseite. In Erkunden lassen sich Szenen und Phänomene kombinieren. Die Option „Passenden Schauplatz wählen“ abschalten, um die Szene beizubehalten. Mit der Maus ziehen, um die Kamera selbst zu führen. Das Scrollrad verändert den Zoom.

| Taste | Funktion |
| --- | --- |
| J | Ausgewählte Journey starten oder verlassen |
| W / P | Szenen / Phänomene |
| D | Dream umschalten |
| A / B | Ascension / Into the Abyss |
| S / L | Stile / Labor |
| 1–9 | Bildstil |
| Leertaste / M | Pause / Ton |
| H / Esc | Bedienung ausblenden / Menü schließen oder öffnen |

Die Adresszusätze `#journey`, `#dream`, `#abyss` und `#ascension` überspringen das Hauptmenü. Der Ton startet erst nach einer Eingabe. Unter Studio → Reise lassen sich Raumklang, reduzierte Lichtblitze und der Schlaftimer einstellen. Der Timer pausiert die Wiedergabe. Die Option für Lichtblitze dämpft die Supernova und schaltet den Sturmblitz aus. Helle Bildwechsel sind weiterhin möglich.

## Reisen

| Programm | Dauer | Verlauf |
| --- | --- | --- |
| Alle Welten · 3D | 6 min | Durchgehender Rundflug durch sechs Welten mit frei schwenkbarer Kamera |
| Beyond Infinity | 20 min | Planetenrand, Polarlicht, Finsternis, Uranus, Sternengeburt, Supernova, Wurmloch, Schwarzes Loch und Heimkehr |
| Celestial Dreams | 30 min | Sechs ruhige Kapitel zwischen Polarlicht, Ringen und Nebeln |
| The Life of a Star | 10 min | Vom Gasnebel bis zum Pulsar |
| The End of Everything | 15 min | Planetenkollision, Magnetar, Gammablitz, Verschmelzung und Leere |
| Classic | 15 min | Die Kamerafahrt aus Umbra 8 mit heutigen Schauplätzen |
| Infinity | endlos | Je 24 neu kombinierte Abschnitte von 90 Sekunden |
| Into the Abyss | 5 min | Separater Tiefflug über die Akkretionsscheibe über B oder Studio → Reise |

In Dream wechseln Szenen und Phänomene alle 92 Sekunden. Nach dem letzten Kapitel folgt der Tiefflug. In Studio → Reise ist auch der ältere Kamerapfad „Infinity“ verfügbar. Er steuert nur die Kamera. Das gleichnamige Reiseprogramm wechselt zusätzlich die Welten und Ereignisse.

## Quellcode

| Pfad | Inhalt |
| --- | --- |
| src/core | Three.js-Renderer, Kamerapfade, Texturen, Umgebungsgeräusche und Auflösungsbudget |
| src/system | Sonnensystem des Hauptmenüs: Himmelskörper und ihre Ziele, Kamera, Zoom, Gestein und Shader |
| src/flight | Gemeinsames Koordinatensystem, Flugbahn, Perspektivkamera, Tiefenpuffer, Planeten, Ringe und Gelände |
| src/journeys | Zeitachsen, Kapitel und Kamera-Interpolation |
| src/worlds | Landschaften und Katalog |
| src/phenomena | Himmelsereignisse, Zuordnung der Startwelten und Kometenbahn |
| src/shaders | Linsenmodell, Orbitalfunktionen und Lichtmodell der Oberflächen |
| src/postprocessing | Belichtung, Bloom, Glättung und Bildstile |
| src/ui | HTML, Navigation und CSS |
| assets | Medien und gerenderte Vorschauen |
| tests | Automatische Prüfungen und Browseraufnahmen |

Neun Landschaften auf Planeten und Monden sind ausgeblendet: Silent Shore, Frozen World, Sea of Clouds, Titan’s Silence, Crystal Abyss, The Red Expanse, Broken Moon, Neptune’s Eye und Eventide. Ihr Code bleibt erhalten. Die Liste `hiddenWorlds` in `src/worlds/catalog.js` bestimmt, was im Menü, in Dream, in freien Reisen und im Rundflug fehlt. Der Rundflug legt seine Bahn nach der Zahl der sichtbaren Welten an.

Die numerischen Positionen der alten Katalogeinträge bleiben für Shader und Favoriten erhalten. Neue Kapitel in `src/journeys/programs.js` verwenden die Namen der Welten und Phänomene. Die ursprünglichen Shader erhalten Teilansichten der Gewichtungsarrays, die neuen Pässe die übrigen acht Einträge. `Renderer.js` koordiniert weiterhin den gemeinsam genutzten Zustand, die bestehenden Laborregler und den Export.

### Oberflächen und Licht

Acht Displacement Maps (`src/worlds/relief.glsl`) entstehen beim Laden auf der Grafikkarte: Gebirge, Dünen, Krater, verwitterte Hügel, gebrochener Fels, Sandrippel, Schnee und Lavakruste. Jede enthält Höhe, Gefälle und Offenheit zum Himmel. `src/core/Reliefs.js` legt sie in einer gemeinsamen Textur ab, in Performance mit 512, sonst mit 1024 Pixeln Kantenlänge.

`src/worlds/ground.glsl` setzt daraus das Gelände der einzelnen Welten zusammen. `src/worlds/scape.glsl` sucht den Schnittpunkt des Blickstrahls mit dem Gelände und berechnet Material, weiche Schatten und Dunst. Für jede Bildspalte steht vorab fest, wie steil der Blick auf das Gelände bis zu jeder Entfernung höchstens ist. Jede dieser Welten hat ein eigenes Shaderprogramm (`#define SCAPE`). Im 3D-Rundflug verschiebt `src/flight/terrain.glsl` die Eckpunkte der Netze mit denselben Karten. Entlang der Flugbahn bleibt das Tal unverändert, das prüft `npm test`.

`src/shaders/light.glsl` enthält das gemeinsame Lichtmodell: GGX für Glanz, Burley für matte Flächen und das Umgebungslicht des Himmels. Die stärkste Lichtquelle am Himmel beleuchtet auch den Boden.

`src/shaders/space.glsl` enthält die Bausteine des Sonnensystems, die Menü, Phänomene und Himmel gemeinsam nutzen: Rauschen, Sterne, Milchstraße, Sonnenoberfläche und kreisenden Staub. Die Phänomene aus `cosmos.glsl` haben je ein eigenes Programm und werden nur gezeichnet, wenn sie zu sehen sind. Der Staub der Stellar Nursery (`src/worlds/dust.glsl`) und das Gas des Cosmic Web werden vorab in halber Auflösung berechnet und mit `src/shaders/resample.glsl` scharf vergrößert. Hinter dichtem Staub genügt vom Schwarzen Loch eine gröbere Fassung.

## Prüfen

`npm test` prüft Zeitachsen, Kamerawerte, Kataloge, Vorschaubilder und Auflösung. Nach dem Build laufen mit installiertem Edge zusätzlich `node tests/browser.js`, `node tests/trips.js`, `node tests/system.js` und `node tests/gallery.js`. Die Browserprüfungen schreiben Aufnahmen in das übergeordnete Verzeichnis. Mit der Umgebungsvariable `CARDS=1` ersetzt der Galerie-Test die neuen Vorschaubilder in assets. Danach erneut bauen.

Mit `node tests/flight.js` lassen sich 20 feste Blickpunkte überprüfen. `node tests/flythrough.js` rendert die gesamte Bahn in 288 Zeitschritten in das Verzeichnis `../flythrough` und prüft die Kapitel sowie den Schleifenschluss.

Im 3D-Flug berechnet die Kamera ihre Position und Orientierung ausschließlich aus der Flugzeit und dem manuellen Blickwinkel. Das Kapitel steuert die Anzeige und den Raumklang. Die Planeten und ihre Ringe werden durch Strahlschnitte in Weltkoordinaten berechnet, die Landschaften und Trümmer durch Dreiecksnetze. Beide verwenden denselben Tiefenpuffer. Größen und Entfernungen sind für den Rundflug verkürzt. Die Welten sind eigene räumliche Interpretationen der bisherigen Motive. Die früheren Reisen und Dream verwenden weiterhin ihre bisherigen Shader und Überblendungen. Bei schwacher Grafikleistung „Performance“ wählen und die automatische Auflösung aktiviert lassen. Aufnahmeformat und Bildrate hängen vom Browser und von der GPU ab.

## Veröffentlichung

Der GitHub-Workflow testet und baut Pushes. Nur der Branch main darf das erzeugte HTML in Umbra-Demo veröffentlichen. Dafür wird der bereits im Ausgangsprojekt konfigurierte Deploy-Key benötigt. Die erstellten Dateien in dist sind nicht Teil des Quellstands.
