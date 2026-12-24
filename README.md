# UMBRA 6.0 · Worlds Beyond

Eine interaktive Three.js-Reise durch fünf Schauplätze mit neun Bildstilen und zwei Tonspuren.

![Planetenrand, Planetenringe, Ozean und Eislandschaft](scenes/worlds.jpg)

## Start

Das Repository herunterladen und `index.html` in einem Browser mit WebGL 2 öffnen. Die HTML-Datei enthält die gesamte Demo und funktioniert offline. Die Zusätze `#journey` und `#dream` starten die entsprechenden Modi direkt.

**W** öffnet die Szenenwahl, **J** startet die 15-minütige Journey und **D** den endlosen Dream-Modus. Mit **1–9** lässt sich der Bildstil wechseln. **S** öffnet den Stilmischer und **L** das Labor. **H** blendet die Oberfläche aus, **M** schaltet den Ton ein.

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

Im Dream-Modus wechseln die Schauplätze alle 92 Sekunden. Stile und Farbwelten folgen einem eigenen 46-Sekunden-Takt. Die manuelle Szenenwahl beendet die automatische Reise.

## Entwicklung

Mit Node.js und npm im Projektordner ausführen

```sh
npm ci
npm run build
```

Der Build erzeugt `index.html` aus `main6.js`, den GLSL-Shadern, den Oberflächenvorlagen und den Medien. `worlds.glsl` berechnet die Landschaften und Spiegelungen. Die Laborregler dienen der künstlerischen Simulation.
