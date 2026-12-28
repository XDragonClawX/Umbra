# UMBRA 9.0 · Beyond Infinity

Interaktive WebGL-2-Reise mit 15 Schauplätzen, 18 sichtbaren Himmelsmotiven (inklusive Original), neun Bildstilen und zwei Tonspuren.

![Von der Küste ins All](assets/scenes/12.jpg)

## Starten

Die fertige HTML-Datei in Edge, Chrome oder einem anderen Browser mit WebGL 2 öffnen. Alle Medien sind darin enthalten. Für die Entwicklung mit Node.js 22 im Projektverzeichnis ausführen:

```sh
npm ci
npm test
npm run build
```

Danach liegt die Offline-Version in `dist/index.html`. Mit `npm run dev` entsteht eine unkomprimierte Fassung mit eingebetteter Source Map in `dist/dev.html`. Nach Änderungen erneut bauen.

## Bedienung

Über die Wortmarke oben links geht es zurück ins Hauptmenü. Die Startseite bietet eine Reiseauswahl, Erkunden, Dream und Studio. In Erkunden lassen sich Szenen und Phänomene kombinieren. Die Option „Passenden Schauplatz wählen“ abschalten, um die Landschaft beizubehalten. Mit der Maus ziehen, um die Kamera selbst zu führen. Das Scrollrad verändert den Zoom.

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
| Beyond Infinity | 20 min | Küste, Wolken, Atmosphäre, Uranus, Sternengeburt, Supernova, Wurmloch, Schwarzes Loch und Heimkehr |
| Celestial Dreams | 30 min | Sechs ruhige Kapitel über Wasser, Kristallen und Wolken |
| The Life of a Star | 10 min | Vom Gasnebel bis zum Pulsar |
| The End of Everything | 15 min | Planetenkollision, Magnetar, Gammablitz, Verschmelzung und Leere |
| Classic | 15 min | Die ursprüngliche Route aus Umbra 8 |
| Infinity | endlos | Je 24 neu kombinierte Abschnitte von 90 Sekunden |
| Into the Abyss | 5 min | Separater Tiefflug über die Akkretionsscheibe über B oder Studio → Reise |

In Dream wechseln Szenen und Phänomene alle 92 Sekunden. Nach dem letzten Kapitel folgt der Tiefflug. In Studio → Reise ist auch der ältere Kamerapfad „Infinity“ verfügbar. Er steuert nur die Kamera. Das gleichnamige Reiseprogramm wechselt zusätzlich die Welten und Ereignisse.

## Quellcode

| Pfad | Inhalt |
| --- | --- |
| src/core | Three.js-Renderer, Kamerapfade, Texturen, Umgebungsgeräusche und Auflösungsbudget |
| src/journeys | Zeitachsen, Kapitel und Kamera-Interpolation |
| src/worlds | Landschaften und Katalog |
| src/phenomena | Himmelsereignisse, Zuordnung der Startwelten und Kometenbahn |
| src/shaders | Linsenmodell und Orbitalfunktionen |
| src/postprocessing | Belichtung, Bloom, Glättung und Bildstile |
| src/ui | HTML, Navigation und CSS |
| assets | Medien und gerenderte Vorschauen |
| tests | Automatische Prüfungen und Browseraufnahmen |

Die numerischen Positionen der alten Katalogeinträge bleiben für Shader und Favoriten erhalten. Neue Kapitel in `src/journeys/programs.js` verwenden die Namen der Welten und Phänomene. Die ursprünglichen Shader erhalten Teilansichten der Gewichtungsarrays, die neuen Pässe die übrigen acht Einträge. `Renderer.js` koordiniert weiterhin den gemeinsam genutzten Zustand, die bestehenden Laborregler und den Export.

## Prüfen

`npm test` prüft Zeitachsen, Kamerawerte, Kataloge, Vorschaubilder und Auflösung. Nach dem Build laufen mit installiertem Edge zusätzlich `node tests/browser.js`, `node tests/trips.js` und `node tests/gallery.js`. Die Browserprüfungen schreiben Aufnahmen in das übergeordnete Verzeichnis. Mit der Umgebungsvariable `CARDS=1` ersetzt der Galerie-Test die neuen Vorschaubilder in assets. Danach erneut bauen.

Die neuen Phänomene sind künstlerische Shaderdarstellungen. Die Reise verbindet Kamerabewegungen, Geländewechsel und Überblendungen. Sie bildet keinen durchgehend modellierten dreidimensionalen Kosmos ab. Bei schwacher Grafikleistung „Performance“ wählen und die automatische Auflösung aktiviert lassen. Aufnahmeformat und Bildrate hängen vom Browser und von der GPU ab.

## Veröffentlichung

Der GitHub-Workflow testet und baut Pushes. Nur der Branch main darf das erzeugte HTML in Umbra-Demo veröffentlichen. Dafür wird der bereits im Ausgangsprojekt konfigurierte Deploy-Key benötigt. Die erstellten Dateien in dist sind nicht Teil des Quellstands.
