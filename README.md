# Pixelwerkstatt

Eine lokale Mac-App für animierte Spielfiguren. Beschreibe eine Figur auf Deutsch und probiere sie in acht Richtungen aus. Die Werkstatt erzeugt 32 × 32 Pixel große Einzelbilder und exportiert transparente PNG-Sprite-Sheets.

![Die native Mac-Oberfläche mit der Beispielfigur Fino](docs/werkstatt.png)

## Start

Du brauchst einen Mac mit Apple Silicon, macOS 26 oder neuer und Xcode 26 mit dem macOS-26-SDK. Aktiviere für die Generierung Apple Intelligence in den Systemeinstellungen und warte, bis das lokale Modell bereit ist.

Öffne das Terminal im Projektordner und führe die folgenden Befehle aus.

```bash
./build.sh
open build/Pixelwerkstatt.app
```

Das Skript kompiliert die SwiftUI-App, kopiert den Pixelrenderer und die Hintergründe und signiert die App lokal. Es lädt keine Pakete herunter. Du brauchst keinen API-Schlüssel. Wenn du nur `Sources/index.html` im Browser öffnest, kannst du die Beispielfigur bearbeiten und exportieren. Die KI und der gespeicherte Verlauf stehen in der Mac-App zur Verfügung.

## Deine erste Figur

> Eine Katzenhexe mit schwarzem Fell, lila Robe, blauem Umhang und goldenem Zauberstab

1. Klicke auf **Generieren** oder drücke **⌘ + Eingabe**. Erneutes Generieren ergibt eine Variante.
2. Wähle **Laufen** oder **Stehen**. Klicke neben der Wiedergabe auf die aktuelle Richtung, um alle acht Ansichten zu sehen. Mit Fokus auf der Vorschau kannst du auch die Pfeiltasten oder WASD verwenden. Halte zwei Tasten für Diagonalen.
3. Klicke in der Bildleiste auf eine Pose und wähle das Stiftsymbol in der Werkzeugleiste. Der Stift verändert einzelne Pixel des ausgewählten Bildes. Änderungen an der Farbpalette gelten für die gesamte Figur.
4. Öffne oben rechts das Exportmenü und wähle das gewünschte PNG-Format.

## Darstellung

Beim Start erscheint der Pixelfuchs für rund 1,2 Sekunden in der Vorschau. Ein Klick in die Vorschau überspringt die Animation. Mit der macOS-Option „Bewegung reduzieren“ öffnet sich die Werkstatt direkt ohne Pop-up.

![Startanimation der Pixelwerkstatt](docs/start.gif)

Die Seitenleiste und die schwebenden Bedienelemente nutzen das native Liquid Glass von macOS. Die Systemeinstellungen für reduzierte Transparenz und Bewegung werden berücksichtigt. Über das Fotosymbol wechselst du zwischen Bergsee, Abendrot und einem Transparenzraster. Die Ansicht beeinflusst nur die Vorschau.

![Abendrot im dunklen Erscheinungsbild](docs/abendrot.png)

![Laufanimationen in acht Richtungen](docs/richtungen.gif)

## Import ins Spiel

Alle Raster beginnen links oben, ohne Rand und ohne Abstand zwischen den Zellen. Jede Zeile enthält acht aufeinanderfolgende Bilder. Stelle die Bildrate in der Spiel-Engine separat ein. Die Vorgaben sind 10 Bilder pro Sekunde für den Lauf und 5 für den Stand. Nutze für die Darstellung einen Nearest-Neighbor-Filter.

| PNG | Maße in Pixeln | Spalten × Zeilen |
| --- | --- | --- |
| Laufen oder Stehen | 256 × 256 | 8 × 8 |
| Laufen und Stehen | 256 × 512 | 8 × 16 |
| Aktuelle Richtung | 256 × 32 | 8 × 1 |
| Einzelbild | 32 × 32 | 1 × 1 |

Die Reihenfolge der Richtungen von oben nach unten ist **S, SW, W, NW, N, NO, O, SO**. Im kombinierten Export enthalten die Zeilen 1–8 den Lauf und 9–16 den Stand. Beide Blöcke folgen derselben Reihenfolge.

## Wie die Generierung funktioniert

- `Sources/Design.swift` verwendet Apples Foundation Models für einen strukturierten Entwurf mit Figurentyp, Kleidung, Farben, Frisur und Ausrüstung.
- `Sources/pixels.js` gleicht explizite Wünsche mit dem Entwurf ab, kombiniert Pixelformen und berechnet die Bewegungsphasen. Alle 128 Bilder basieren auf demselben Entwurf. Westliche Ansichten werden gespiegelt, wodurch Gegenstände die Seite wechseln können.
- `Sources/App.swift`, `Sources/Library.swift` und `Sources/Stage.swift` bilden die native SwiftUI-Oberfläche. `Sources/Studio.swift` steuert Bearbeitung, KI und den lokalen Verlauf.
- `Sources/Renderer.swift` führt den gemeinsamen Pixelcode mit JavaScriptCore aus und schreibt die PNGs. Die Mac-App benötigt keine WebView.
- `Sources/index.html` und `Sources/studio.js` bilden weiterhin die eigenständige Browser-Demo mit dem bisherigen Design.

Die Werkstatt ist für zweibeinige Charaktere mit 18 Grundtypen und einer festen Auswahl an Ausrüstung ausgelegt. Unbekannte Formen und Gegenstände werden angenähert. Besonders gut funktionieren kurze Beschreibungen mit einem klaren Motiv und einem Gegenstand.

## Lokale Daten

Die App sendet keine Prompts an einen externen Dienst. Sie speichert die letzten zwölf Entwürfe einschließlich Prompts, Farbpaletten und Pixeländerungen in `~/Library/Application Support/Pixelwerkstatt/figuren.json`. Ältere Entwürfe fallen aus dem Verlauf. Exportiere wichtige Figuren rechtzeitig. Die PNG-Dateien enthalten nur die gezeichneten Bilder.

## Tests

Mit Node.js 22 oder neuer kannst du unabhängig von der Mac-App die Farberkennung sowie Bildanzahl, Rastergröße, Paletten und Bewegungsphasen aller 18 Grundtypen prüfen.

```bash
node tests/renderer.cjs
```
