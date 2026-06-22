# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

jzintMacUI is a native macOS frontend for the jzIntv Intellivision emulator. It embeds the jzIntv C emulation core directly (compiled as a library, not a subprocess) and wraps it in a SwiftUI application with Metal rendering, AVAudioEngine audio, and virtual on-screen controllers. Licensed GPL v2 (required by jzIntv embedding).

See `PRD.md` for the full product requirements, phased implementation plan, and architecture diagrams.

## Build Commands

```bash
swift build              # Build all targets
swift test               # Run all tests (38 tests across 6 suites)
swift test --filter EmulatorBridgeTests   # Run one test suite
swift test --filter "InputMapper Tests"   # Run by suite name
swift test --filter "Arrow up maps"       # Run single test by name
```

The C target suppresses many warnings via `-Wno-*` flags in Package.swift — this is intentional for the legacy jzIntv code.

## Architecture (Three Layers)

```
SwiftUI (jzintMacUI)  →  Swift Bridge (EmulatorBridge)  →  C Core (CEmulatorCore)
    Views/ViewModels         Protocols + Impl                jzIntv source + backends/
```

### CEmulatorCore (C target)
- `Sources/CEmulatorCore/jzintv/` — jzIntv source as a git submodule. **Do not modify these files.**
- `Sources/CEmulatorCore/backends/` — Custom platform backends replacing SDL:
  - `gfx_bridge.c` — Converts 8bpp indexed framebuffer to RGBA8888, fires callback
  - `snd_bridge.c` — Delivers PCM samples via callback instead of SDL audio
  - `event_bridge.c` — Lock-free input queue; Swift calls `emu_inject_input("PD0L_KP1", 1)`
  - `plat_bridge.c`, `joy_bridge.c`, `mouse_bridge.c`, `stubs.c` — No-op replacements
  - `emu_core.c` — Lifecycle: delegates to `jzintv_entry_point()`, exposes `intv.do_exit/do_pause/do_reset`
- `Sources/CEmulatorCore/include/` — Public API (`emulator_core.h`) and SDL shim headers
  - `include/SDL/` — Shim providing SDL 1.2 keysym constants (SDLK_*) without real SDL
  - `include/module.modulemap` — Only exposes `emulator_core.h` to Swift

**Key constraint:** C function pointer callbacks cannot capture Swift closures. Global statics (`EmulatorBridge.sharedFrameBuffer`, `.sharedAudioBridge`) are used as the bridge.

### EmulatorBridge (Swift target)
Protocol-based wrappers for testability via dependency injection:
- `EmulatorBridge` — Lifecycle (start/stop/pause/reset), runs emulation on a dedicated `Thread`
- `FrameBuffer` — Double-buffered RGBA pixel transfer with NSLock
- `AudioBridge` — Ring buffer → AVAudioSourceNode → AVAudioEngine
- `InputMapper` — macOS virtual key codes → jzIntv event name strings
- `ROMLoader` — BIOS auto-detection, ROM validation, BIN+CFG pairing

### jzintMacUI (SwiftUI app target)
- `EmulatorViewModel` — `@Observable`, orchestrates bridge + input + ROM loading
- `ContentView` — Game display + status bar + drag-and-drop
- `EmulatorDisplayView` — Metal renderer (MTKView via NSViewRepresentable), inline shaders
- `KeyCaptureNSView` — Raw NSEvent keyboard capture including modifier keys

## Input System

All input flows as **string event names** through the jzIntv event system:
- Keypad: `PD0L_KP1`..`PD0L_KP9`, `PD0L_KP0`, `PD0L_KPC` (Clear), `PD0L_KPE` (Enter)
- Disc: `PD0L_J_N`, `PD0L_J_NNE`, `PD0L_J_NE`, ... (16 directions)
- Action: `PD0L_A_T` (Top), `PD0L_A_L` (Lower-Left), `PD0L_A_R` (Lower-Right)
- Player 2: Replace `PD0L` with `PD0R`

## Testing

Uses **Swift Testing** framework (`@Test`, `@Suite`, `#expect`), not XCTest. Tests are in `Tests/` with one directory per target. All protocols have mock-friendly interfaces for DI.

## Adding/Excluding jzIntv Source Files

When the jzIntv submodule has files that shouldn't compile (standalone tools, platform-specific code, non-source files), add them to the `exclude:` list in Package.swift. The `backends/jzintv_all.h` umbrella header is force-included (`-include jzintv_all.h`) to provide correct header include order — jzIntv headers have implicit ordering dependencies.

## Current Status

**Phase 1 (Foundation/MVP) is complete.** Phase 2 (Virtual Controllers), Phase 3 (ROM Management & Settings), and Phase 4 (Gamepad & Polish) are defined in PRD.md.
