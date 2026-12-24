# UMBRA 5.0

Interaktive Three.js-Demo eines schwarzen Lochs mit neun Bildstilen, sieben Kamerafahrten und einem automatischen Dream-Modus.

![Dream-Modus](Umbra-5.0-Dream.jpg)

## Start

Das Repository herunterladen und `index.html` in einem Browser mit WebGL 2 öffnen. Die HTML-Datei enthält die Demo und beide Tonspuren und funktioniert offline.

Mit **D** startet der Dream-Modus. **1–9** wählt einen Bildstil, **S** öffnet den Stilmischer und **L** das Labor. Mit **H** lässt sich die Oberfläche ausblenden und mit **M** der Ton einschalten.

## Entwicklung

Mit Node.js und npm im Projektordner ausführen

```sh
npm ci
npm run build
```

Der Build erzeugt `index.html` aus `main5.js`, den GLSL-Shadern, den Oberflächenvorlagen und den Medien. Die Laborregler dienen der künstlerischen Simulation.
