# Pixelwerkstatt

[Deutsch](README.md) · **English**

[![Release](https://img.shields.io/github/v/release/Marcel0365/Pixelwerkstatt?style=for-the-badge&color=087DBB)](https://github.com/Marcel0365/Pixelwerkstatt/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Marcel0365/Pixelwerkstatt/total?style=for-the-badge&color=238659)](https://github.com/Marcel0365/Pixelwerkstatt/releases)
[![Issues](https://img.shields.io/github/issues/Marcel0365/Pixelwerkstatt?style=for-the-badge&color=996800)](https://github.com/Marcel0365/Pixelwerkstatt/issues)
[![Swift 6](https://img.shields.io/badge/Swift-6-C54422?style=for-the-badge&logo=swift&logoColor=white)](https://github.com/Marcel0365/Pixelwerkstatt/tree/main/Sources)

Create animated game characters on your Mac. Describe a character in English or German, try all eight directions and export the 32 × 32 pixel frames as transparent PNG sprite sheets.

**[Download Pixelwerkstatt for macOS (ZIP)](https://github.com/Marcel0365/Pixelwerkstatt/releases/latest/download/Pixelwerkstatt-macOS-arm64.zip)** · [All releases](https://github.com/Marcel0365/Pixelwerkstatt/releases)

![Fino in the native Mac editor](docs/werkstatt-en.png)

## Installation

You need **a Mac with Apple silicon and macOS 26 or later**. The download works without Xcode.

1. Download the ZIP file above and unzip it.
2. Drag `Pixelwerkstatt.app` to **Applications** and open it.
3. For text prompts, enable Apple Intelligence in System Settings. You can import photos and edit pixels without Apple Intelligence.

The app is ad hoc signed and has not been notarized by Apple. macOS may block the first launch. See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

## Building from source

We recommend Xcode 27 for local builds. The Swift compiler in Xcode 26.6 crashed while compiling the interface. Open Terminal in the project folder and run these commands.

```bash
./build.sh
open build/Pixelwerkstatt.app
```

The script compiles the SwiftUI app, copies the renderer and backgrounds, and signs the app locally. It downloads no dependencies. You can use it without an API key. To try editing and exporting the example character in a browser, open `Sources/index.html`. Photo import, AI generation and saved history are available in the Mac app.

## Choosing a language

The app follows your macOS language. To set a preference for Pixelwerkstatt, go to **System Settings → General → Language & Region → Apps**, select English or German and reopen the app. Saved prompts stay in their original language.

The browser demo starts in your browser’s language. You can switch between English and German at the top of the page while editing.

## Your first character

> A cat witch with black fur, a purple robe, a blue cape and a golden wand

1. Click **Generate** or press **⌘ + Return**. Generate again for a variation.
2. Choose **Run** or **Idle**. Click the current direction beside the playback controls to see all eight views. With the preview focused, use the arrow keys or WASD. Hold two keys for diagonals.
3. Select a pose in the frame strip and click the pencil in the toolbar. Drawing changes just that frame. Palette changes apply to the whole character.
4. Open the export menu in the upper right and choose a PNG format.

## From photo to character

1. Choose **From Photo…** in the Mac app or click the clipboard icon beside it to paste an image. Use a well-lit, front-facing portrait with one face and visible shoulders. Crop group photos to one person first.
2. Compare the preview to the original and adjust the hairstyle, beard and glasses. Apple Vision locates the face. The app estimates skin, hair and shirt colors from areas around the eyes and below the face. Lighting, background and framing affect the result. You can adjust the palette later.
3. With Apple Intelligence, you can optionally describe an outfit such as “Blue armor and a golden shield”. Click **Update Preview**. Clear the field and update again to restore the original outfit.
4. Click **Add Character** to bring your character into the editor with all eight directions and both animations.

The result is a stylized 32 × 32 human avatar. The initial character uses local image analysis and works without Apple Intelligence. Only the optional outfit description goes to the on-device language model. The app keeps the photo, file path and detected facial landmarks out of history. Once you add the character, it saves the sprite design, including colors and selected features, along with the description.

## Eight directions

Watch Fino run in all eight directions, one at a time. The arrow points in the current direction. The grass, arrow and shadow appear only in this preview. Exported sprites have transparent backgrounds.

![Fino running in all eight directions](docs/richtungen.gif)

## Appearance

The pixel fox pops up for about 1.2 seconds at launch. Click the preview to skip the animation. With Reduce Motion enabled in macOS, the editor opens immediately.

![Pixelwerkstatt launch animation](docs/start.gif)

The sidebar and floating controls use native macOS Liquid Glass. The app respects Reduce Transparency and Reduce Motion. Use the photo icon to switch between Mountain Lake, Sunset and a transparency grid. These settings affect the preview only.

![Sunset in Dark Mode](docs/abendrot-en.png)

## Importing sprites into a game

Each grid starts at the top left with no margins or gaps. Each row contains eight frames in playback order. Set the frame rate in your game engine. The defaults are 10 frames per second for running and 5 for idle. Use nearest-neighbor filtering to keep the pixels sharp.

| PNG | Size in pixels | Columns × rows |
| --- | --- | --- |
| Run or Idle | 256 × 256 | 8 × 8 |
| Run and Idle | 256 × 512 | 8 × 16 |
| Current Direction | 256 × 32 | 8 × 1 |
| Single Frame | 32 × 32 | 1 × 1 |

Directions from top to bottom are **S, SW, W, NW, N, NE, E, SE**. The combined sheet contains the run cycle in rows 1–8 and idle in rows 9–16. Both use the same direction order.

## How generation works

- `Sources/Design.swift` uses Apple’s Foundation Models framework to describe a character’s type, clothing, colors, hair and equipment.
- `Sources/pixels.js` applies explicit prompt details to the design, combines pixel shapes and calculates motion for all 128 frames. West-facing views are mirrored, so items can switch sides.
- `Sources/App.swift`, `Sources/Library.swift` and `Sources/Stage.swift` implement the native SwiftUI interface. `Sources/Studio.swift` manages edits, generation and local history.
- `Sources/Renderer.swift` runs the shared renderer with JavaScriptCore and writes PNG files. The native app runs without a WebView.
- `Sources/index.html` and `Sources/studio.js` provide the standalone browser demo with a language selector.

Pixelwerkstatt supports two-legged characters based on 18 types and a fixed set of equipment. It approximates unfamiliar shapes and objects. Short prompts with one main character and one item work well.

## Local data

Prompts stay on your Mac. The app saves the last twelve designs, including prompts, palettes and pixel edits, in `~/Library/Application Support/Pixelwerkstatt/figuren.json`. Export important designs before they drop out of history. PNG files contain only the images.

## Tests and GitHub Actions

[![Pixelwerkstatt CI](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml)

With Node.js 22 or later, run the renderer tests independently of the Mac app. They check prompt colors, frame counts, grid dimensions, palettes and movement across all 18 character types.

```bash
node tests/renderer.cjs
```

On macOS, build the app and check the bundle, both languages, drawing tools, history and PNG export using temporary sample data.

```bash
./build.sh
./tests/macos.sh
```

[GitHub Actions](https://github.com/Marcel0365/Pixelwerkstatt/actions/workflows/ci.yml) runs the checks on pushes to `main` and pull requests targeting `main`. You can also start the workflow manually. After a successful Mac build on `main`, the Apple silicon ZIP is available under **Artifacts** in that run for 14 days. This development build is ad hoc signed and has not been notarized by Apple.
