<p align="center">
  <img src="package/icon.png" width="112" alt="Plasma Audio Wave Visualizer icon">
</p>

<h1 align="center">Plasma Audio Wave Visualizer</h1>


<p align="center">
  <a href="https://muddyblack.github.io/audio-wave-visualizer/">
    <img src="https://img.shields.io/badge/Interactive_Studio-Try_Online-success?style=for-the-badge" alt="Try Interactive Studio" />
  </a>
  <a href="https://www.opendesktop.org/p/2359422/">
    <img src="https://img.shields.io/badge/KDE_Store-Download-1d99f3?style=for-the-badge&logo=kde&logoColor=white" alt="KDE Store Download" />
  </a>
  <a href="docs/gallery.md">
    <img src="https://img.shields.io/badge/Preset_Gallery-See_Every_Look-7928ca?style=for-the-badge" alt="See Every Preset" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/KDE_Plasma-6.0%2B-1d99f3?style=for-the-badge&logo=kde&logoColor=white" alt="KDE Plasma 6.0+" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=for-the-badge" alt="License: GPL-3.0" />
  </a>
  <a href="https://www.opendesktop.org/p/2359422/">
    <img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapi.pling.com%2Focs%2Fv1%2Fcontent%2Fdata%3Fsearch%3Daudio%2Bwave%2Bvisualizer%26format%3Djson&query=%24.data%5B0%5D.downloads&label=Downloads&style=for-the-badge&color=1d99f3&logo=kde&logoColor=white" alt="KDE Store Downloads" />
  </a>
  <a href="https://github.com/Muddyblack/audio-wave-visualizer/releases">
    <img src="https://img.shields.io/github/downloads/Muddyblack/audio-wave-visualizer/total?style=for-the-badge&logo=github&logoColor=white&label=GitHub%20Downloads&color=blue" alt="GitHub Downloads" />
  </a>
  <img src="https://img.shields.io/badge/Started-May_2026-9c27b0?style=for-the-badge" alt="Project started May 2026" />
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#gallery">Gallery</a> ·
  <a href="#make-it-yours">Settings Studio</a> ·
  <a href="#requirements">Requirements</a> ·
  <a href="#install">Install</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#support">Support</a>
</p>

<p align="center">
  <img src="docs/readme/demo.svg" width="760" alt="Animated preview of the audio visualizer">
</p>

The widget follows system audio with [cava][cava] and shows album artwork, track information, and playback controls from MPRIS players. Choose a ready-made look or tune one in the built-in settings studio.

The panel pill defaults to a music-reactive mini visualizer. Enable **Layout → Track text → Scroll long titles** to scroll overflowing pill text; Reduced motion keeps it still.

Track info groups selected fields into Song, Credits, Release and Playback sections. Tooltip gives a compact preview; Drawer opens a wider panel below the widget. Flip opens after hovering over the cover or song title for 350 ms, leaving playback controls and seeking unaffected. The info button remains available as a click backup; disable “Show flip info button” for hover-only. Leave the widget, press Escape or click × to return. Long details scroll, and volume stays with the playback controls. Choose Essentials, Credits or All details in one click, or Customize to select fields by group. Surprise me and daily looks preserve the track-info setup.

**Online track information is off by default.** Enable it in the settings studio’s Track info tab to send song title, artist, album and length to MusicBrainz and the artist name to English Wikipedia. Recording matches can add songwriters, composers, producers, performers, arrangers, version notes and ISRCs. Label, country and edition date appear only when a specific release is identified. **Apple catalog fallback has a separate default-off switch**: when enabled alongside online information, unmatched titles and artists can be sent to Apple’s public music catalog for album, genre, date and track details. Choose which fields to display. Player metadata takes priority; ambiguous matches are not guessed. Source links identify the catalog used. Results are cached locally for 24 hours, separately by song and provider setting. Shared appearance presets cannot enable either online setting.

[![vid](docs/readme/video_thumbnail.png)](https://youtu.be/ytHqeP4cBgA)

## Features

- **Dozens of ready-made presets:** Choose from cards, artwork backgrounds, posters, compact strips, panel icons, and more.
- **Scenes:** The spectrum as a city skyline, a record sliding out of its sleeve, a cassette that winds with the song, needle meters, a title that moves with the sound, and a station flap board.
- **Hide when paused:** Let the widget disappear while music is paused and come back when it plays.
- **Locks:** Keep the parts you like, such as the cover, title or colours, while you try presets, Surprise me or daily looks.
- **Many audio visualizers:** Waves, bars, particles, rings, and other styles react to system audio captured by [cava][cava].
- **Visualizer only:** Choose the Visualizer only preset for transparent Neon Terrain, or select Arrangement → Visualizer only with any effect. Resize and position the widget on your desktop to complement your wallpaper.
- **Live settings studio:** Preview changes as you customize layouts, colors, visualizers, progress bars, artwork, and motion.
- **Make and share presets:** Save your own looks and exchange them as JSON with the Plasma, Quickshell, and browser studios.
- **Custom QML styles:** Import your own visualizers and progress bars from trusted local QML files.
- **Album art and track details:** Show cover art, title, artist, playback time, and an optional artwork backdrop.
- **Playback controls:** Play, pause, skip tracks, and seek through MPRIS players when supported.
- **Lyrics and karaoke:** Show a synced line on the card or switch to a lyrics-only view, with local files and optional online lookup.
- **Plasma and Hyprland:** Use the widget on KDE Plasma 6 or with Quickshell on Hyprland.

## Gallery

Real captures of the actual QML widget with sample playback. See [every preset in the gallery](docs/gallery.md).

<details open>
  <summary><b>Cards</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-cards.png" width="848" alt="Classic, Glass Classic, Cover Art, and Neon Night presets">
  </p>
</details>

<details open>
  <summary><b>Scenes</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-scenes.png" width="848" alt="Skyline, Big type, Tape, Flap board, Sleeve, and Needles presets">
  </p>
</details>

<details>
  <summary><b>Surfaces & Players</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-surfaces.png" width="848" alt="Solid, CD, Vinyl, and Arcade player presets">
  </p>
</details>

<details>
  <summary><b>Stacked Glass</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-stacked.png" width="848" alt="Liquid Glass, Quiet Glass, Album Atmosphere, and Lyrics Card presets">
  </p>
</details>

<details>
  <summary><b>Posters & Heroes</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-posters.png" width="848" alt="Poster, Hanging bars, Stalactites, and Hero Wave presets">
  </p>
</details>

<details>
  <summary><b>Orbits & Lyrics</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-orbits.png" width="848" alt="Orbit, Halo, Sunburst, Dot Halo, Circular Spectrum, and Lyrics only presets">
  </p>
</details>

<details>
  <summary><b>Slim & Minimal</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-minimal.png" width="848" alt="Slim Strip, Mirrored Minimal, Compact, Silk Ribbon, and Visualizer only presets">
  </p>
</details>

<details>
  <summary><b>Panel Layouts</b></summary>
  <br/>
  <p align="center">
    <img src="docs/readme/sheet-panels.png" width="848" alt="Panel Pill, Ribbon Pill, Bar Icon, and Orbit Icon presets">
  </p>
</details>

## Make it yours

Pick from many visualizers, change the layout and colours, add lyrics, and preview changes as you go. You can save your own presets and share them as JSON between the widget and the [browser studio](https://muddyblack.github.io/audio-wave-visualizer/).

<p align="center">
  <img src="docs/readme/studio_with_preview.png" width="780" alt="Settings studio with preset cards and live widget preview">
</p>

In a Plasma panel, **Behaviour → Panel placement → Display → Automatic** shows the selected card directly when the widget has enough width and height, including in large side panels. Small panels fall back to the pill or icon; **Pill / icon** keeps that compact presentation at any size. **Automatic** orientation turns the pill along a side panel and rotates a full card when that lets it fit. Choose **Upright**, **Rotate left**, or **Rotate right** under **Behaviour → Panel placement** to override it. Popups stay upright. **Panel pill** and **Card / popup** have separate designs and live previews. Choose Hover, Click or Both under Layout to open the compact widget's popup, and add playback controls under Buttons. **Apply** saves both designs. Desktop widgets keep their usual editor.

**Use popup look / Use pill look** copies the other design’s colours, artwork and effect styles into the selected design. The pill enables the copied visualizer and progress styles. Each view keeps its layout and playback controls. Apply saves the copy; Discard restores the previous designs. Export still shares the selected look as JSON v1, including after syncing. Legacy preset imports remain supported.

Use the pin button in the popup card’s bottom-right corner to keep it open above other windows, even after clicking elsewhere. Click the pin again or press Escape to close it.

Glass and liquid popups support **Blur behind card** under **Card / popup → Appearance → Card**. Plasma supplies KWin with a rounded mask while its theme frame and shadow are hidden. KWin’s Blur effect controls the actual strength; the wallpaper slider adjusts the preview. New popup designs enable this by default; saved choices are preserved. This uses Plasma’s internal SVG background item, with a borderless fallback if that item is unavailable. A shell helper keeps one small mask file per widget in the session runtime directory, updated only when its geometry changes. No C++ plugin, compilation or extra packages are needed.

The studio is built into both the Plasma and Quickshell settings. The browser version lets you explore the same looks before installing. See [how preset sharing works](docs/sharing-presets.md).

## Requirements

- KDE Plasma **6.0+** (or Quickshell for Hyprland)
- [`cava`][cava] — the audio bar generator
- A running PipeWire or PulseAudio server (the widget auto-detects which one cava can capture from)
- `flock` (from `util-linux`) and `pkill` (from `procps`) — standard on virtually every Linux distro

[cava]: https://github.com/karlstav/cava

## Install

Full setup options and configuration details are in the [installation guide](docs/installation.md).

### KDE Plasma

<details open>
  <summary><b>Manual (any distro)</b></summary>

```bash
git clone https://github.com/Muddyblack/audio-wave-visualizer.git
cd audio-wave-visualizer
kpackagetool6 -t Plasma/Applet -i package
# or, to update an existing install:
kpackagetool6 -t Plasma/Applet -u package
```

Then add the widget from Plasma's **Add Widgets** panel.

To remove:

```bash
kpackagetool6 -t Plasma/Applet -r org.muddyblack.plasmaAudioVisualizer
```

</details>

<details>
  <summary><b>NixOS (flake)</b></summary>

```nix
# flake.nix
{
  inputs.audio-wave.url = "github:Muddyblack/audio-wave-visualizer";

  outputs = { self, nixpkgs, audio-wave, ... }: {
    nixosConfigurations.mybox = nixpkgs.lib.nixosSystem {
      modules = [
        ({ pkgs, ... }: {
          environment.systemPackages = [
            audio-wave.packages.${pkgs.system}.default
            pkgs.cava
          ];
        })
      ];
    };
  }
}
```

</details>

<details>
  <summary><b>Package as <code>.plasmoid</code> (for the KDE Store)</b></summary>

```bash
make pack
# produces plasma-audio-visualizer-<version>.plasmoid
```

</details>

### Hyprland / Quickshell

From this checkout, run:

```bash
make view-hyprland
```

The widget appears on your desktop. **Right-click it for Settings** and press **Ctrl+C** in the terminal to stop it. The launcher also works alongside Caelestia. See the [installation guide](docs/installation.md#hyprland--quickshell) for login startup, monitor placement, NixOS, and settings access when the widget is hidden.

### Windows (working, not yet tested on real Windows)

A PySide6-based overlay app that renders the same visualizer, with WASAPI
loopback capture in place of cava — see [docs/windows.md](docs/windows.md) for
how it is hosted, how to run it (`make run-windows`) and exactly what has and
has not been verified. There is no settings UI on Windows yet, and the
always-on-bottom window behaviour has only been reasoned about, not run on a
Windows machine. Microsoft Store distribution is still planned, not built.

## How it works

For a detailed explanation of the architecture and data flow, see the [Architecture Documentation](docs/workflow.md).

In short: a small shell helper (`feeder.sh`) runs `cava` in the background and writes each changed frame to `$XDG_RUNTIME_DIR/audio-wave-widget/`. The QML side reads it in-process at the configured frame rate, drops to 2 FPS after a few seconds of silence, and stops polling while the widget is hidden.

Waveforms and Orbit rings use bounded fragment-shader families on supported scene graphs, with Canvas fallbacks for software sessions. Particle state advances on the audio clock. Software covers use a static crop/mask fallback. After editing a shader, run `make shaders`.

Regression tests (synthetic audio, no desktop or sound server needed): `nix develop --command python3 tests/run.py`.

Check Python lint and formatting with `make lint-python`; apply formatting with `make format-python`. Ruff is also available in `nix develop`, or directly through `nix run .#ruff -- check .` and `nix run .#ruff -- format .`. The Ruff workflow runs both checks on pull requests and pushes, using the version pinned by `flake.lock`.

## Help and project docs

- [Installation, configuration, and troubleshooting](docs/installation.md)
- [Full preset gallery](docs/gallery.md)
- [Lyrics and karaoke](docs/lyrics.md)
- [Custom visualizers](docs/custom-visualizers.md)
- [Architecture and development workflow](docs/workflow.md)

## Support

If you enjoyed it feel free to show appreciation with a github star or some coin :)

<p align="center">
  <a href="https://github.com/sponsors/muddyblack">
    <img src="https://img.shields.io/badge/Sponsors-24292e?style=for-the-badge&logo=github-sponsors&logoColor=ea4aaa" alt="GitHub Sponsors" />
  </a>
  <a href="https://ko-fi.com/muddyblack">
    <img src="https://img.shields.io/badge/Ko--fi-468ee5?style=for-the-badge&logo=ko-fi&logoColor=white" alt="Ko-fi" />
  </a>
  <a href="https://buymeacoffee.com/muddyblack">
    <img src="https://img.shields.io/badge/Buy_Me_a_Coffee-FF813F?style=for-the-badge&logo=buy-me-a-coffee&logoColor=white" alt="Buy Me a Coffee" />
  </a>
</p>

## Credits

- [cava][cava] provides audio capture for the visualizers.
- [LRCLIB](https://lrclib.net/) provides optional synced lyrics.
- [lumaribbon](https://github.com/Lucenx9/lumaribbon) inspired visual ideas and studio concepts.

Thanks to the creators and contributors of these projects. This project is licensed under [GPL-3.0](LICENSE).
