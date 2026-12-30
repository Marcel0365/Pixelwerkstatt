# Pixelwerkstatt

**Deutsch** · [English](README.en.md)

[![Release](https://img.shields.io/github/v/release/Marcel0365/Pixelwerkstatt?style=for-the-badge&color=087DBB)](https://github.com/Marcel0365/Pixelwerkstatt/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Marcel0365/Pixelwerkstatt/total?style=for-the-badge&color=238659)](https://github.com/Marcel0365/Pixelwerkstatt/releases)
[![Issues](https://img.shields.io/github/issues/Marcel0365/Pixelwerkstatt?style=for-the-badge&color=996800)](https://github.com/Marcel0365/Pixelwerkstatt/issues)
[![Swift 6](https://img.shields.io/badge/Swift-6-C54422?style=for-the-badge&logo=swift&logoColor=white)](https://github.com/Marcel0365/Pixelwerkstatt/tree/main/Sources)

Eine lokale Mac-App für animierte Spielfiguren. Beschreibe eine Figur auf Deutsch oder Englisch und probiere sie in acht Richtungen aus. Die Werkstatt erzeugt 32 × 32 Pixel große Einzelbilder und exportiert transparente PNG-Sprite-Sheets.

**[Pixelwerkstatt für macOS herunterladen (ZIP)](https://github.com/Marcel0365/Pixelwerkstatt/releases/latest/download/Pixelwerkstatt-macOS-arm64.zip)** · [Alle Releases](https://github.com/Marcel0365/Pixelwerkstatt/releases)

![Die native Mac-Oberfläche mit der Beispielfigur Fino](docs/werkstatt.png)

## Installation

Du brauchst einen **Mac mit Apple Silicon und macOS 26 oder neuer**. Für den Download ist kein Xcode erforderlich.

1. Lade die ZIP-Datei oben herunter und entpacke sie.
2. Ziehe `Pixelwerkstatt.app` in den Ordner **Programme** und öffne die App.
3. Für Textwünsche aktiviere Apple Intelligence in den Systemeinstellungen. Den Fotoimport und die Pixelwerkzeuge kannst du auch ohne Apple Intelligence nutzen.

Die App ist lokal signiert und wurde von Apple nicht notarisiert. macOS kann den ersten Start blockieren. Beachte dazu [Apples Hinweise zum sicheren Öffnen von Apps](https://support.apple.com/de-de/102445).

## Aus dem Quellcode bauen

Für den eigenen Build empfehlen wir Xcode 27. Mit Xcode 26.6 ist der Swift-Compiler beim Kompilieren der Oberfläche abgestürzt. Öffne das Terminal im Projektordner und führe die folgenden Befehle aus.

```bash
./build.sh
open build/Pixelwerkstatt.app
```

Das Skript kompiliert die SwiftUI-App, kopiert den Pixelrenderer und die Hintergründe und signiert die App lokal. Es lädt keine Pakete herunter. Du brauchst keinen API-Schlüssel. Wenn du nur `Sources/index.html` im Browser öffnest, kannst du die Beispielfigur bearbeiten und exportieren. Der Fotoimport, die KI und der gespeicherte Verlauf stehen in der Mac-App zur Verfügung.

## Sprache wählen

Die App folgt der Sprache von macOS. Unter **Systemeinstellungen → Allgemein → Sprache & Region → Apps** kannst du für Pixelwerkstatt Deutsch oder Englisch festlegen. Starte die App anschließend neu. Deine gespeicherten Beschreibungen bleiben in der ursprünglichen Sprache.

Die Browser-Demo übernimmt die Browsersprache. Oben kannst du während der Bearbeitung zwischen Deutsch und Englisch wechseln.

## Deine erste Figur

> Eine Katzenhexe mit schwarzem Fell, lila Robe, blauem Umhang und goldenem Zauberstab

1. Klicke auf **Generieren** oder drücke **⌘ + Eingabe**. Erneutes Generieren ergibt eine Variante.
2. Wähle **Laufen** oder **Stehen**. Klicke neben der Wiedergabe auf die aktuelle Richtung, um alle acht Ansichten zu sehen. Mit Fokus auf der Vorschau kannst du auch die Pfeiltasten oder WASD verwenden. Halte zwei Tasten für Diagonalen.
3. Klicke in der Bildleiste auf eine Pose und wähle das Stiftsymbol in der Werkzeugleiste. Der Stift verändert einzelne Pixel des ausgewählten Bildes. Änderungen an der Farbpalette gelten für die gesamte Figur.
4. Öffne oben rechts das Exportmenü und wähle das gewünschte PNG-Format.

## Vom Foto zur Spielfigur

1. Wähle in der Mac-App **Aus Foto …** oder klicke daneben auf das Zwischenablage-Symbol, um ein kopiertes Bild einzufügen. Am besten eignet sich ein helles Porträt mit einem Gesicht von vorn und sichtbaren Schultern. Bei Gruppenfotos schneide zuerst eine Person aus.
2. Vergleiche das Foto mit der Vorschau und passe Frisur, Bart und Brille an. Apple Vision findet das Gesicht. Die App schätzt Farben für Haut, Haare und Oberteil aus Bildbereichen rund um die Augen und unter dem Gesicht. Licht, Hintergrund und Bildausschnitt beeinflussen die Farben. Du kannst sie später in der Palette ändern.
3. Optional kannst du mit Apple Intelligence ein Outfit wie „Blaue Rüstung und goldener Schild“ beschreiben. Klicke auf **Vorschau aktualisieren**. Ein leeres Feld stellt beim Aktualisieren das ursprüngliche Outfit wieder her.
4. Klicke auf **Figur übernehmen**. Deine Figur erscheint mit allen acht Richtungen und beiden Animationen in der Werkstatt.

Die Fotofunktion erzeugt einen stilisierten menschlichen Avatar mit 32 × 32 Pixeln. Für die Grundfigur genügt die lokale Bildanalyse ohne Apple Intelligence. Nur die optionale Outfit-Beschreibung geht an das lokale Sprachmodell. Die App speichert weder das Foto noch den Dateipfad oder die erkannten Gesichtspunkte im Verlauf. Sie speichert nach der Übernahme den Figurenentwurf einschließlich Farben und gewählter Merkmale sowie die Beschreibung.

## Acht Laufrichtungen

Der Fuchs läuft in dieser Vorschau nacheinander in alle acht Richtungen. Der Pfeil zeigt die aktuelle Richtung. Wiese, Pfeil und Schatten sind nur in der Vorschau zu sehen. Beim PNG-Export bleibt der Hintergrund transparent.

![Fino läuft abwechselnd in alle acht Richtungen](docs/richtungen.gif)

## Darstellung

Beim Start erscheint der Pixelfuchs für rund 1,2 Sekunden in der Vorschau. Ein Klick in die Vorschau überspringt die Animation. Mit der macOS-Option „Bewegung reduzieren“ öffnet sich die Werkstatt direkt ohne Pop-up.

![Startanimation der Pixelwerkstatt](docs/start.gif)

Die Seitenleiste und die schwebenden Bedienelemente nutzen das native Liquid Glass von macOS. Die Systemeinstellungen für reduzierte Transparenz und Bewegung werden berücksichtigt. Über das Fotosymbol wechselst du zwischen Bergsee, Abendrot und einem Transparenzraster. Die Ansicht beeinflusst nur die Vorschau.

![Abendrot im dunklen Erscheinungsbild](docs/abendrot.png)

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
- `Sources/index.html` und `Sources/studio.js` bilden weiterhin die eigenständige Browser-Demo mit Sprachwahl.

Die Werkstatt ist für zweibeinige Charaktere mit 18 Grundtypen und einer festen Auswahl an Ausrüstung ausgelegt. Unbekannte Formen und Gegenstände werden angenähert. Besonders gut funktionieren kurze Beschreibungen mit einem klaren Motiv und einem Gegenstand.

## Lokale Daten

Die App sendet keine Prompts an einen externen Dienst. Sie speichert die letzten zwölf Entwürfe einschließlich Prompts, Farbpaletten und Pixeländerungen in `~/Library/Application Support/Pixelwerkstatt/figuren.json`. Ältere Entwürfe fallen aus dem Verlauf. Exportiere wichtige Figuren rechtzeitig. Die PNG-Dateien enthalten nur die gezeichneten Bilder.

## Tests und GitHub Actions

[![Pixelwerkstatt CI](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml)

Mit Node.js 22 oder neuer kannst du unabhängig von der Mac-App die Farberkennung sowie Bildanzahl, Rastergröße, Paletten und Bewegungsphasen aller 18 Grundtypen prüfen.

```bash
node tests/renderer.cjs
```

Auf dem Mac prüfst du anschließend die gebaute App, beide Sprachen, die Zeichenwerkzeuge, den Verlauf und den PNG-Export mit temporären Beispieldaten.

```bash
./build.sh
./tests/macos.sh
```

[GitHub Actions](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml) führt die Prüfungen bei Pushes auf `main` und Pull Requests gegen `main` aus. Du kannst den Workflow auch manuell starten. Nach einem erfolgreichen Mac-Build auf `main` findest du die ZIP-Datei für Apple Silicon 14 Tage lang unter **Artifacts** im jeweiligen Lauf. Die Entwicklungsversion ist lokal signiert und wurde von Apple nicht notarisiert.
