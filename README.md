<p align="center">
  <img src="docs/images/IntelliMac-logo.png" alt="IntelliMac" width="420">
</p>

<p align="center">
  A native macOS frontend for the <a href="http://spatula-city.org/~im14u2c/intv/">jzIntv</a> Intellivision emulator.
</p>

<p align="center">
  <a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue" alt="Platform: macOS 14+"></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-5.9-orange" alt="Swift 5.9"></a>
  <a href="#license"><img src="https://img.shields.io/badge/license-GPL%20v2-green" alt="License: GPL v2"></a>
</p>

IntelliMac embeds the jzIntv C emulation core directly (compiled in, not run as a subprocess) and wraps it in a SwiftUI application with Metal rendering, AVAudioEngine audio, virtual on-screen controllers, and a searchable ROM library.

<p align="center">
  <img src="docs/images/screenshot-4-tris.png" alt="IntelliMac running 4-tris with the on-screen controller" width="640">
</p>

> **Why embed instead of wrapping the binary?** jzIntv's `--gui-mode` only accepts three stdin commands (pause, quit, reset) and cannot receive controller input over stdin. Embedding the core is the only viable path to virtual controllers and low-latency input.

> **Built with Claude Code.** Most of this project was "vibe coded" with [Claude Code](https://claude.com/claude-code) — Anthropic's agentic coding tool — with a human steering the design and reviewing changes.

## Features

- **Embedded jzIntv core** — full-speed Intellivision emulation with no external process
- **Metal rendering** — the 8bpp indexed framebuffer is converted to RGBA and drawn via an `MTKView`
- **AVAudioEngine audio** — PCM samples delivered through a ring buffer to an `AVAudioSourceNode`
- **Virtual controllers** — on-screen keypad, directional disc (16 directions), and action buttons for one or two players
- **Per-game controller overlays** — supply your own keypad overlay images; associations are remembered per ROM
- **ROM library** — scan folders for ROMs, search, and mark favorites
- **Keyboard & mouse input** — play with the physical keyboard or click the on-screen controller
- **Drag-and-drop** — drop a ROM onto the window to load it

## Requirements

- macOS 14 (Sonoma) or later
- Xcode 15+ / Swift 5.9 toolchain
- Intellivision BIOS ROMs (`exec.bin` and `grom.bin`) — **not included**, see [BIOS setup](#bios-setup)
- Game ROMs in `.rom`, `.bin`, `.int`, or `.itv` format (`.bin` files may be paired with a `.cfg`)

## Building from source

This project uses a git submodule for the jzIntv source, so clone recursively:

```bash
git clone --recursive https://github.com/craigk5n/IntelliMac.git
cd IntelliMac
swift build
```

Already cloned without `--recursive`? Initialize the submodule:

```bash
git submodule update --init --recursive
```

Then build and run:

```bash
swift build            # build all targets
swift run IntelliMac   # launch the app
```

## BIOS setup

The Intellivision BIOS ROMs are copyrighted and are not distributed with IntelliMac. You must supply `exec.bin` and `grom.bin` yourself. On launch, IntelliMac auto-detects them in common jzIntv install locations, including:

- `~/programs/jzintv*/bin`
- `~/.jzintv` and `~/.jzintv/rom`
- `/usr/local/share/jzintv/rom`

Place both files in one of those directories and they'll be picked up automatically.

## Controls

Click the on-screen controller, or use the keyboard:

| Input            | Player 1 (left)        | Player 2 (right)        |
| ---------------- | ---------------------- | ----------------------- |
| Directional disc | Arrow keys             | `W` `A` `S` `D`         |
| Keypad 0–9       | Top-row number keys    | Numeric keypad 0–9      |
| Clear            | `-` (minus)            | Keypad `-`              |
| Enter            | `=` (equals)           | Keypad Enter            |
| Top action       | Space (or Shift)       | Right Shift             |
| Lower-left       | Control                | Right Control           |
| Lower-right      | Option                 | Right Option            |

## Controller overlays

Original Mattel keypad overlay artwork is copyrighted, so no overlays ship with the app. You can add your own PNG/JPEG images: set an overlay while a game is loaded and IntelliMac associates it with that ROM. Overlay files and associations live under `~/Library/Application Support/IntelliMac/`.

## Testing

```bash
swift test                                 # run the full suite (70 tests, 10 suites)
swift test --filter EmulatorBridgeTests    # one target
swift test --filter "InputMapper Tests"    # one suite by name
swift test --filter "Arrow up maps"        # a single test by name
```

Tests use the **Swift Testing** framework (`@Test`, `@Suite`, `#expect`). All bridge protocols expose mock-friendly interfaces for dependency injection.

## Architecture

IntelliMac is organized into three layers:

```
SwiftUI (IntelliMac)  →  Swift Bridge (EmulatorBridge)  →  C Core (CEmulatorCore)
    Views/ViewModels         Protocols + Impl                jzIntv source + backends/
```

- **CEmulatorCore** — the jzIntv source (git submodule) plus custom C backends that replace SDL with callback-based graphics, sound, and input bridges.
- **EmulatorBridge** — protocol-based Swift wrappers (`EmulatorBridge`, `FrameBuffer`, `AudioBridge`, `InputMapper`, `ROMLoader`) that run emulation on a dedicated thread and marshal data across the C boundary.
- **IntelliMac** — the SwiftUI app: `@Observable` view models, services (ROM discovery, overlays), and views including the Metal display and virtual controllers.

All controller input flows as jzIntv **event-name strings** (e.g. `PD0L_KP1`, `PD0L_D_N`, `PD0R_A_T`).

See [`CLAUDE.md`](CLAUDE.md) for a detailed architecture guide and [`PRD.md`](PRD.md) for the full product requirements and phased plan.

## License

IntelliMac is licensed under the **GNU General Public License v2**, as required by embedding the jzIntv core.

jzIntv is © Joseph Zbiciak and contributors. The Intellivision BIOS and original overlay artwork are property of their respective rights holders and are not distributed with this project.

## Acknowledgements

- [jzIntv](http://spatula-city.org/~im14u2c/intv/) by Joseph Zbiciak — the emulation core that makes this possible.
- [Claude Code](https://claude.com/claude-code) by Anthropic — most of the implementation was vibe coded with it.
