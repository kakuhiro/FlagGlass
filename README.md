# FlagGlass

**Always know whether you are about to type in Japanese or English.**

![A faint American flag covers the screen while typing English. After switching, a red circle brightens and settles while typing Japanese, fades during scrolling, and returns.](docs/images/demo.gif)

FlagGlass is a menu bar app for macOS that shows your current input source across the whole screen, faintly enough to work through and large enough to notice without looking for it. No more typing half a sentence in the wrong language and deleting it.

The menu bar icon is too small to notice, and the pop-up macOS shows after a switch is gone by the time you type. FlagGlass stays in your peripheral vision instead.

## Features

- **Three display styles**
  - **Full-Screen Watermark:** a very faint 🇯🇵 or 🇺🇸 flag over the whole screen.
  - **Edge Glow / Glass Frame:** red for Japanese, blue for English, only along the screen edges.
  - **Liquid Glass Floating Badge:** a small glass capsule in the corner you choose. It can be combined with either of the other styles.
- **Out of the way while you scroll:** the watermark fades as you scroll through a page. It returns a few seconds after you stop, or at once when you press a key or click.
- **Switch Pulse:** the overlay brightens for 0.35 seconds when the language changes, then fades back.
- **Separate opacity for each language**, from 0% to 25%. Set English to 0% and Japanese to 5% to see only the Japanese flag.
- **Dark Mode support:** white areas are toned down automatically, and *Red Circle Only* leaves out the white field of the Japanese flag.
- **Excluded apps:** the overlay disappears while a photo viewer, video player or any other app you pick is in front.
- **Multiple displays:** show the overlay on all displays, the main one, or the active one. Plugging in or removing a display is handled automatically.
- **Click-through:** the overlay never takes a click or keyboard focus, and follows you across Spaces and full-screen apps.
- **Sharp at any size:** flags are drawn as vectors, without image files.

## Display styles

| | Japanese | English |
| --- | --- | --- |
| **Full-Screen Watermark** | ![A faint red circle behind a document](docs/images/watermark-japanese.png) | ![A faint American flag behind a document](docs/images/watermark-english.png) |
| **Edge Glow** | ![A red glow along the screen edges](docs/images/edge-japanese.png) | ![A blue glow along the screen edges](docs/images/edge-english.png) |
| **Floating Badge** | ![A glass capsule with the Japanese flag in the top right corner](docs/images/badge-japanese.png) | ![A glass capsule with the American flag in the top right corner](docs/images/badge-english.png) |

The images show FlagGlass with its default settings over a sample document. In the animation, the flag returns sooner after scrolling than it does by default.

## Zero permissions

FlagGlass asks for **no** Accessibility, Input Monitoring or Screen Recording access, and makes no network connections.

| What it needs to know | How it finds out |
| --- | --- |
| The selected input source | Text Input Sources (`TISCopyCurrentKeyboardInputSource`) |
| When it changes | `kTISNotifySelectedKeyboardInputSourceChanged` |
| The app in front | `NSWorkspace.didActivateApplicationNotification` |
| Whether you are scrolling or typing | Seconds since the last key press, click and scroll (`CGEventSource`) |

It can see *which* input source is selected and *when* you last pressed a key, never which key or what you type.

## Requirements

- macOS 14 or later. Liquid Glass needs macOS 26 (Tahoe) or later; earlier versions use a similar material.
- To build: Swift 6 or later, from Xcode or just the Command Line Tools (`xcode-select --install`).

## Install

Build the app, then move it to your Applications folder:

```bash
git clone https://github.com/kakuhiro/FlagGlass.git
cd FlagGlass
./scripts/build_app.sh
mv dist/FlagGlass.app /Applications/
open /Applications/FlagGlass.app
```

A flag appears in the menu bar; there is no Dock icon. To start FlagGlass automatically, turn on **Settings → General → Launch at login**. Move the app to its final location first, because macOS remembers where it was.

The script signs the app ad hoc, which is fine on the Mac that built it. To share the app with others, sign it with a Developer ID and notarize it.

## Usage

Click the menu bar icon to see the current input source, pause the overlay, or change the opacity of either language. While you drag an opacity slider, that language is previewed on screen. Everything else is in **Settings**:

| Tab | Contents |
| --- | --- |
| Display | Style, badge corner, displays, window level |
| Appearance | Opacity, Scrolling, Dark Mode, Switch Pulse |
| Apps | Apps that hide the overlay |
| General | Launch at login, menu bar icon, live input source ID |

**Tips**

- If the watermark still gets in the way of text, try *Edge Glow / Glass Frame*, which leaves the center of the screen clear.
- If the overlay gets in the way of full-screen video or games, set the window level to *Floating* or exclude that app.
- The overlay is part of your screen, so it shows up in screenshots and screen sharing. Pause it or exclude your presentation app first.

## Supported input sources

| Input source | Treated as |
| --- | --- |
| Apple Japanese, Google Japanese Input, ATOK, AquaSKK, macSKK, azooKey (kana modes) | Japanese |
| The alphanumeric modes of those input methods (`Roman`, `Alphanumeric`, `ASCII`, …) | English |
| English keyboard layouts (U.S., ABC, British, Dvorak, …) | English |
| Everything else | No flag |

Full-width alphanumeric modes also count as English. If a source is detected as the wrong language, open **Settings → General**, which shows its ID live, and choose the right language under **Treat as**.

## Development

```bash
swift build                # debug build
swift run FlagGlass        # run without a bundle (Launch at login is unavailable)
swift test                 # unit tests
./scripts/build_app.sh     # dist/FlagGlass.app
```

`build_app.sh` reads `VERSION`, `BUILD_NUMBER`, `BUNDLE_ID` and `CODESIGN_IDENTITY` from the environment.

```
Sources/
  FlagGlass/App/        Entry point, menu bar item, Settings scene
  FlagGlassKit/
    Models/             Settings, options, overlay intensity
    Core/               Input source, frontmost app, scrolling, windows, pulse, login item
    Views/              Flags, overlay styles, popover, Settings
Tests/FlagGlassKitTests/
scripts/                App bundle script and Info.plist
```

<details>
<summary>Notes for building with only the Command Line Tools</summary>

- `@State` and other SwiftUI macros are avoided on purpose. In recent SDKs their compiler plugin ships only with Xcode.
- Swift 6.4 may print `ld: warning: search path … not found`. It does so for any package, including an empty one, and it is harmless.
- If `swift test` reports that the `TestingMacros` plugin was not found, pass its location:

  ```bash
  swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
  ```

- `FLAGGLASS_NO_LIQUID_GLASS=1 swift build` compiles the fallback used with SDKs older than macOS 26.

</details>

## License

FlagGlass is available under the [MIT License](LICENSE).
