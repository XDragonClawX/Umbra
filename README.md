# UMBRA 8.0 · Abyssal Gravity

Eine interaktive Three.js-Reise durch fünf Phänomene und fünf Schauplätze mit neun Bildstilen und zwei Tonspuren.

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
| Starfall Ocean | Silent Shore | Fünf Kaskaden mit leuchtenden Wellenringen |
| Aurora Veil | Frozen World | Türkise und violette Schleier über dem Eis |
| Tree of Creation | Frozen World | Pulse steigen durch Lichtwurzeln in eine verzweigte Krone |

**A** startet Ascension. Bei einfacher Geschwindigkeit dauert der Aufstieg 180 Sekunden. Für den Flug aus dem Tal bis über die Galaxie eignet sich Celestial Falls. Andere Phänomene behalten ihr eigenes Motiv. Die Steuerung im Labor gilt auch in Dream. Die Grafikstufe skaliert Faser- und Partikelzahlen, Cinematic verwendet die eingestellten Höchstwerte.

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

Im Dream-Modus wechseln die Kombinationen aus Schauplatz und Phänomen alle 92 Sekunden mit einer Überblendung von 18 Sekunden. Auf fünf Lichtphänomene folgen die Ringe und der freie Weltraum. Stile und Farbwelten folgen einem eigenen 46-Sekunden-Takt. Bei 10:44 beginnt Into the Abyss mit Molten Gold. Nach 15:44 kehrt Dream zu den Lichtfällen zurück. Die manuelle Szenenwahl beendet die automatische Reise.

## Entwicklung

Mit Node.js und npm im Projektordner ausführen

```sh
npm ci
npm run build
```

Der Build erzeugt `index.html` aus `main8.js`, den GLSL-Shadern, den Oberflächenvorlagen und den Medien. `worlds7.glsl` berechnet die Landschaften und Spiegelungen. Die Laborregler dienen der künstlerischen Simulation.

`lens8.glsl` wird zweimal übersetzt. Ein Durchgang berechnet den Nebel in halber Auflösung, getrennt nach Schichten vor, zwischen und hinter den Scheibenschnitten. Der zweite setzt diese Schichten in voller Auflösung mit Scheibe, Sternen und Photonenringen zusammen. Ohne Float-Rendertargets läuft beides in einem Durchgang.

Landschaften werden in HDR gerendert. Danach folgen in `main8.js` Bloom, Tonwerte und Kantenglättung, zuletzt der Bildstil aus `art8.glsl`. Der Alphakanal von `worlds7.glsl` enthält die Abdeckung durch die Landschaft. Weiche Schatten im Tal berechnet nur die Stufe Cinematic.

## Automatische Veröffentlichung

Bei jedem Push eines Branches oder Tags mit diesem Workflow baut GitHub Actions die Demo neu. Auch Testbranches aktualisieren die öffentliche Seite. Bei parallelen Pushes hat der jüngste Stand Vorrang. Ein manueller Start ist über **Actions → Publish UMBRA demo → Run workflow** möglich.

Der Build übergibt nur die erzeugte `index.html` an einen getrennten Job. Dieser aktualisiert bei Änderungen den Branch `main` von [Umbra-Demo](https://github.com/XDragonClawX/Umbra-Demo). GitHub Pages veröffentlicht die [Demo](https://xdragonclawx.github.io/Umbra-Demo/). Änderungen direkt in der öffentlichen HTML-Datei werden beim nächsten Build überschrieben.

Der Schlüssel `UMBRA_DEMO_DEPLOY_KEY` liegt als Actions-Secret im privaten Repository und gehört zum schreibberechtigten Deploy-Key des Demo-Repositorys. Nur vertrauenswürdige Personen sollten Änderungen an Workflows und veröffentlichbaren Branches vornehmen.
