# PRD: jzintMacUI — macOS Frontend for jzIntv Intellivision Emulator

## 1. Overview

**Product**: jzintMacUI — a native macOS application that embeds the jzIntv Intellivision emulator core, providing a SwiftUI-based interface with virtual on-screen controllers, ROM management, and keyboard/mouse input.

**License**: GPL v2 (required by jzIntv embedding).

**Target Users**: Intellivision enthusiasts on macOS. Intended for both personal use and public distribution.

**Minimum macOS Version**: macOS 13 (Ventura) — required for modern SwiftUI features.

---

## 2. Architecture

### 2.1 Embedding Strategy

The app embeds jzIntv's C source code directly as a static library, compiled into the application binary. This follows the pattern established by [jzIntvImGui](https://github.com/jenergy/jzIntvImGui). The jzIntv source already supports this via the `USE_AS_BACKEND` compile flag, which renames `main()` to `jzintv_entry_point()`.

**Why not wrap the binary?** jzIntv's `--gui-mode` only supports 3 stdin commands (pause, quit, reset). It cannot receive controller input via stdin. Embedding is the only viable path for virtual controller support.

### 2.2 Module Architecture

```
┌─────────────────────────────────────────────────────┐
│                   jzintMacUI App                     │
│  ┌───────────┐  ┌──────────┐  ┌──────────────────┐  │
│  │  SwiftUI  │  │ ViewModels│  │   Services       │  │
│  │  Views    │◄─┤(Observable)◄─┤(protocols)       │  │
│  └───────────┘  └──────────┘  └────────┬─────────┘  │
│                                        │             │
│  ┌─────────────────────────────────────┴──────────┐  │
│  │            EmulatorBridge (Swift)               │  │
│  │  - Thread management                           │  │
│  │  - Framebuffer double-buffering                │  │
│  │  - Audio ring buffer                           │  │
│  │  - Input event translation                     │  │
│  └─────────────────────┬──────────────────────────┘  │
│                        │ C function calls             │
│  ┌─────────────────────┴──────────────────────────┐  │
│  │          CEmulatorCore (C library)             │  │
│  │  jzIntv source with custom platform backends:  │  │
│  │  - gfx_metal.c  (replaces gfx_sdl2.c)         │  │
│  │  - snd_bridge.c (replaces snd_sdl.c)           │  │
│  │  - event_bridge.c (replaces event_sdl.c)       │  │
│  │  - plat_bridge.c (replaces plat_sdl.c)         │  │
│  └────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────┘
```

### 2.3 Project Structure

```
jzintMacUI/
├── Package.swift
├── PRD.md
├── CLAUDE.md
├── Sources/
│   ├── CEmulatorCore/                # C target: jzIntv source + custom backends
│   │   ├── include/
│   │   │   ├── emulator_core.h       # Public API: init, step, input, shutdown
│   │   │   └── module.modulemap
│   │   ├── jzintv/                   # jzIntv source (git submodule)
│   │   │   ├── cp1600/               # CPU emulation
│   │   │   ├── stic/                 # Video chip (STIC)
│   │   │   ├── ay8910/               # Sound chip (PSG)
│   │   │   ├── ivoice/               # Intellivoice
│   │   │   ├── pads/                 # Controller pad state
│   │   │   ├── periph/               # Peripheral bus
│   │   │   ├── mem/                  # Memory subsystem
│   │   │   ├── icart/                # Cartridge loading
│   │   │   ├── cfg/                  # Configuration / machine assembly
│   │   │   ├── bincfg/               # BIN+CFG parser
│   │   │   ├── jlp/                  # JLP flash/acceleration
│   │   │   ├── speed/                # Rate control
│   │   │   ├── serializer/           # State serialization
│   │   │   ├── event/                # Event subsystem (core)
│   │   │   ├── gfx/                  # Graphics (core, not SDL)
│   │   │   ├── snd/                  # Sound (core, not SDL)
│   │   │   └── debug/                # Debugger
│   │   └── backends/                 # Custom platform backends
│   │       ├── gfx_bridge.c          # Framebuffer output to shared buffer
│   │       ├── snd_bridge.c          # Audio output to ring buffer
│   │       ├── event_bridge.c        # Input from Swift via event_enqueue_custom()
│   │       └── plat_bridge.c         # Timing, init (no SDL)
│   ├── EmulatorBridge/               # Swift target: Swift-friendly wrapper
│   │   ├── EmulatorBridge.swift       # Main bridge class (protocol-based)
│   │   ├── EmulatorThread.swift       # Dedicated emulation thread
│   │   ├── FrameBuffer.swift          # Double-buffered frame management
│   │   ├── AudioBridge.swift          # AVAudioEngine + ring buffer
│   │   ├── InputMapper.swift          # Keyboard/mouse -> jzIntv event names
│   │   └── ROMLoader.swift            # ROM file discovery and loading
│   └── jzintMacUI/                   # SwiftUI app target
│       ├── App/
│       │   └── jzintMacUIApp.swift
│       ├── Views/
│       │   ├── ContentView.swift          # Main layout
│       │   ├── EmulatorDisplayView.swift   # Metal renderer (NSViewRepresentable)
│       │   ├── ControllerView.swift        # Virtual controller (composite)
│       │   ├── DiscPadView.swift           # 16-direction disc input
│       │   ├── KeypadView.swift            # 12-button numeric keypad
│       │   ├── ActionButtonsView.swift     # 3 side action buttons
│       │   ├── OverlayView.swift           # Keypad overlay image display
│       │   ├── KeyboardHintView.swift       # Keyboard mapping hints on overlay
│       │   ├── ROMBrowserView.swift         # ROM library browser
│       │   └── SettingsView.swift           # Preferences
│       ├── ViewModels/
│       │   ├── EmulatorViewModel.swift
│       │   ├── ControllerViewModel.swift
│       │   ├── ROMBrowserViewModel.swift
│       │   └── SettingsViewModel.swift
│       ├── Models/
│       │   ├── ROMFile.swift               # ROM metadata
│       │   ├── ControllerState.swift        # Current input state
│       │   ├── KeyboardMapping.swift        # Key -> event mapping
│       │   └── AppSettings.swift            # Persisted settings
│       ├── Services/
│       │   ├── ROMDiscoveryService.swift    # Scan directories for ROMs
│       │   ├── OverlayService.swift         # Load/manage overlay images
│       │   ├── KeyMappingService.swift      # Keyboard remapping logic
│       │   └── SettingsService.swift        # UserDefaults wrapper
│       └── Rendering/
│           ├── MetalRenderer.swift          # MTKView setup + texture upload
│           └── Shaders.metal                # Vertex/fragment shaders
├── Tests/
│   ├── CEmulatorCoreTests/
│   │   └── EmulatorCoreTests.swift     # C API tests via Swift
│   ├── EmulatorBridgeTests/
│   │   ├── EmulatorBridgeTests.swift
│   │   ├── InputMapperTests.swift
│   │   ├── FrameBufferTests.swift
│   │   ├── AudioBridgeTests.swift
│   │   └── ROMLoaderTests.swift
│   ├── jzintMacUITests/
│   │   ├── ViewModelTests/
│   │   │   ├── EmulatorViewModelTests.swift
│   │   │   ├── ControllerViewModelTests.swift
│   │   │   ├── ROMBrowserViewModelTests.swift
│   │   │   └── SettingsViewModelTests.swift
│   │   ├── ServiceTests/
│   │   │   ├── ROMDiscoveryServiceTests.swift
│   │   │   ├── OverlayServiceTests.swift
│   │   │   ├── KeyMappingServiceTests.swift
│   │   │   └── SettingsServiceTests.swift
│   │   └── ViewTests/
│   │       ├── ControllerViewTests.swift
│   │       ├── KeypadViewTests.swift
│   │       ├── DiscPadViewTests.swift
│   │       └── ROMBrowserViewTests.swift
│   └── jzintMacUIUITests/
│       ├── LaunchTests.swift
│       ├── ROMBrowserUITests.swift
│       ├── ControllerUITests.swift
│       └── SettingsUITests.swift
└── Resources/
    ├── Assets.xcassets
    ├── generic_overlay.png              # Default blank keypad overlay
    └── default_keymappings.json         # Default keyboard -> controller map
```

### 2.4 Key Technical Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| UI Framework | SwiftUI | Modern, declarative, distribution-ready, good for virtual controller layout |
| C Integration | SPM C target | Clean separation, works with Xcode and CLI, no bridging header needed |
| Rendering | Metal via MTKView | Native macOS GPU rendering; jzIntv produces 160x200 8bpp framebuffer, uploaded as MTLTexture |
| Audio | AVAudioSourceNode + ring buffer | Low-latency audio callback; jzIntv's `snd_fill()` provides sint16 PCM |
| Emulation threading | Dedicated Thread | Tight emulation loop needs consistent scheduling; GCD thread pool is unsuitable |
| Framebuffer sync | Double-buffering with atomic swap | Emulator writes buffer A while Metal reads buffer B; swap each frame |
| Testing | Swift Testing + XCUITest + ViewInspector | Modern defaults; protocol-based DI enables full mock injection |
| State management | @Observable ViewModels | SwiftUI-native, testable, clear data flow |

### 2.5 jzIntv Platform Backend Replacements

These jzIntv source files are replaced with custom implementations:

| Original (SDL) | Replacement | Purpose |
|----------------|-------------|---------|
| `gfx/gfx_sdl2.c` | `backends/gfx_bridge.c` | Write 160x200x8bpp pixels to shared buffer instead of SDL texture |
| `snd/snd_sdl.c` | `backends/snd_bridge.c` | Push PCM samples to lock-free ring buffer instead of SDL audio |
| `event/event_sdl.c` | `backends/event_bridge.c` | Expose `event_enqueue_custom(press_status, event_name)` for Swift to call |
| `plat/plat_sdl.c` | `backends/plat_bridge.c` | Use `plat_lib.c` (already exists) + mach_absolute_time for timing |
| `joy/joy_sdl.c` | stub | No-op initially; Phase 4 adds Game Controller framework |

### 2.6 Intellivision Controller Anatomy

Each controller has three input groups. The virtual controller UI must faithfully represent all of them:

```
┌─────────────────────────────────┐
│         DIRECTIONAL DISC        │  16 directions: N, NNE, NE, ENE,
│        ┌───────────┐            │  E, ESE, SE, SSE, S, SSW, SW,
│        │     N     │            │  WSW, W, WNW, NW, NNW
│        │  NW   NE  │            │
│        │ W   ●   E │            │  jzIntv events: PD0x_J_N, PD0x_J_NE, etc.
│        │  SW   SE  │            │
│        │     S     │            │
│        └───────────┘            │
│                                 │
│         NUMERIC KEYPAD          │  12 buttons in 4x3 grid
│     ┌─────┬─────┬─────┐        │
│     │  1  │  2  │  3  │        │  jzIntv events: PD0x_KP1 through PD0x_KP9,
│     ├─────┼─────┼─────┤        │  PD0x_KPC (Clear), PD0x_KP0, PD0x_KPE (Enter)
│     │  4  │  5  │  6  │        │
│     ├─────┼─────┼─────┤        │
│     │  7  │  8  │  9  │        │
│     ├─────┼─────┼─────┤        │
│     │Clear│  0  │Enter│        │
│     └─────┴─────┴─────┘        │
│                                 │
│  ACTION BUTTONS (both sides)    │  3 logical buttons:
│  ┌─┐                     ┌─┐   │  - Top (T): PD0x_A_T
│  │T│                     │T│   │  - Lower-Left (L): PD0x_A_L
│  ├─┤                     ├─┤   │  - Lower-Right (R): PD0x_A_R
│  │L│                     │R│   │
│  └─┘                     └─┘   │  x = L (player 1) or R (player 2)
└─────────────────────────────────┘
```

---

## 3. Features & Requirements

### 3.1 Emulator Core Integration

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| CORE-1 | Embed jzIntv C source as SPM C target | `import CEmulatorCore` compiles; `jzintv_entry_point()` callable from Swift | P0 |
| CORE-2 | Custom gfx backend writes framebuffer to shared buffer | 160x200 8bpp pixel data available in Swift after each frame | P0 |
| CORE-3 | Custom snd backend pushes PCM to ring buffer | sint16 PCM samples flow from C to AVAudioSourceNode without glitches | P0 |
| CORE-4 | Custom event backend accepts input injection | `event_enqueue_custom(1, "PD0L_KP1")` triggers keypad 1 press in emulator | P0 |
| CORE-5 | Emulation runs on dedicated background thread | UI remains responsive at 60fps during emulation | P0 |
| CORE-6 | Pause/resume emulation | Calling pause stops the emulation loop; resume restarts it | P0 |
| CORE-7 | Reset emulation | Reset restores initial machine state without reloading ROM | P0 |
| CORE-8 | Clean shutdown | Emulator thread stops, audio stops, all C resources freed, no leaks | P0 |

### 3.2 Display & Rendering

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| DISP-1 | Render jzIntv framebuffer via Metal | MTKView displays 160x200 content scaled to view size, correct colors | P0 |
| DISP-2 | Maintain correct aspect ratio (160:200 = 4:5, but NTSC displays at ~4:3) | Black bars fill unused space; no stretching | P0 |
| DISP-3 | Window resizing | Game display scales smoothly with window resize | P0 |
| DISP-4 | Fullscreen mode | Toggle fullscreen via menu item, keyboard shortcut (Cmd+F), or toolbar button | P1 |
| DISP-5 | Integer scaling option | Setting to restrict scaling to integer multiples (1x, 2x, 3x, 4x) | P2 |
| DISP-6 | Pixel filtering option | Toggle between nearest-neighbor (sharp) and bilinear (smooth) scaling | P2 |

### 3.3 Virtual Controller

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| CTRL-1 | Display virtual controller panel alongside game display | Controller visible in main window; does not overlap game display | P0 |
| CTRL-2 | Toggle between 1-controller and 2-controller mode | Menu/toolbar toggle; UI adapts layout to show 1 or 2 controllers | P0 |
| CTRL-3 | Clickable numeric keypad (12 buttons) | Mouse click on button sends corresponding PD0x_KPy event; visual press feedback | P0 |
| CTRL-4 | Clickable directional disc | Mouse interaction sends disc direction events; supports all 16 directions | P0 |
| CTRL-5 | Clickable action buttons (3 per controller) | Mouse click sends PD0x_A_T/L/R events; visual press feedback | P0 |
| CTRL-6 | Button press/release semantics | Mouse-down sends press event; mouse-up sends release event (not toggle) | P0 |
| CTRL-7 | Controller 2 maps to PD0R events | Second controller sends PD0R_* events | P0 |
| CTRL-8 | Visual feedback on button press | Pressed buttons show highlighted/depressed state | P1 |
| CTRL-9 | Disc direction indicator | Visual indicator shows current disc direction while pressed | P1 |
| CTRL-10 | Controller panel can be hidden | Toggle visibility of controller panel to maximize game display area | P2 |

### 3.4 Keyboard Input

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| KBD-1 | Default keyboard mapping for Player 1 | Arrow keys = disc (4 directions); number row = keypad; Shift/Ctrl/Alt = action buttons | P0 |
| KBD-2 | Default keyboard mapping for Player 2 | Second set of keys for Player 2 (e.g., WASD = disc, numpad = keypad) | P1 |
| KBD-3 | Keyboard presses reflected on virtual controller | When user presses a mapped key, the corresponding virtual button shows as pressed | P1 |
| KBD-4 | 16-direction disc via keyboard | Key combinations or additional keys provide all 16 disc directions | P1 |
| KBD-5 | Custom keyboard remapping | Settings UI to rebind any key to any controller event | P2 |
| KBD-6 | Persist custom key mappings | Key mappings saved to disk; survive app restart | P2 |
| KBD-7 | Reset to default key mappings | Button in settings to restore defaults | P2 |
| KBD-8 | Emulator hotkeys | Pause (Esc), Reset (Cmd+R), Quit (Cmd+Q) as non-remappable hotkeys | P0 |

### 3.5 Overlay Support

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| OVL-1 | Display overlay image on virtual keypad | Overlay image renders on top of/behind the 12-button keypad grid | P1 |
| OVL-2 | Generic default overlay | App includes a blank/generic overlay showing button numbers | P1 |
| OVL-3 | User-supplied overlay images | User can add overlay images (PNG/JPEG) to a designated directory | P1 |
| OVL-4 | Per-ROM overlay association | User can associate a specific overlay image with a specific ROM | P2 |
| OVL-5 | Overlay auto-detection | If overlay filename matches ROM filename, associate automatically | P2 |
| OVL-6 | Keyboard hint overlay | Toggle to show keyboard key labels on each keypad button alongside overlay | P2 |
| OVL-7 | Keyboard hint preference | Keyboard hint toggle state persists across app launches | P2 |

### 3.6 ROM Management

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| ROM-1 | Open ROM via file dialog | File > Open menu item; supports .rom, .bin, .int, .itv file types | P0 |
| ROM-2 | Auto-detect BIOS ROMs | Scan known paths for exec.bin and grom.bin: `~/programs/jzintv-*/bin/`, `~/.jzintv/` | P0 |
| ROM-3 | Manual BIOS path configuration | Settings field to specify exec.bin/grom.bin location; overrides auto-detect | P0 |
| ROM-4 | ROM library browser | Scan a configured directory for ROMs; display list with filenames | P1 |
| ROM-5 | ROM search/filter | Text field to filter ROM list by name | P2 |
| ROM-6 | Recent ROMs list | File > Open Recent menu with last 10 ROMs | P1 |
| ROM-7 | Drag-and-drop ROM loading | Drag .rom/.bin file onto app window to load | P2 |
| ROM-8 | ROM directory configuration | Settings field to add/remove ROM scan directories | P1 |
| ROM-9 | BIN+CFG pairing | When loading a .bin file, automatically look for matching .cfg file | P0 |

### 3.7 Application Chrome

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| APP-1 | Native macOS menu bar | Standard File, Edit, Emulation, View, Window, Help menus | P0 |
| APP-2 | Emulation menu | Pause/Resume, Reset, Stop items with keyboard shortcuts | P0 |
| APP-3 | View menu | Toggle controller panel, toggle overlay, fullscreen, controller count | P1 |
| APP-4 | Settings window | Preferences accessible via Cmd+, | P1 |
| APP-5 | About window | App name, version, jzIntv version, GPL notice | P1 |
| APP-6 | Toolbar | Play/Pause, Reset, Open ROM, Controller toggle in window toolbar | P2 |

### 3.8 Physical Gamepad Support (Future)

| ID | Requirement | Acceptance Criteria | Priority |
|----|-------------|-------------------|----------|
| PAD-1 | Detect USB/Bluetooth gamepads via Game Controller framework | Connected controllers appear in settings | P3 |
| PAD-2 | Map gamepad buttons to Intellivision controller | D-pad/stick = disc, face buttons = action buttons, triggers = keypad shortcuts | P3 |
| PAD-3 | Custom gamepad mapping | Settings UI for gamepad button remapping | P3 |
| PAD-4 | Multiple gamepad support | Two gamepads = two Intellivision controllers | P3 |

---

## 4. Phased Implementation Plan

### Phase 1: Foundation (MVP)
**Goal**: Load a ROM, display video, play audio, accept keyboard input. Minimum playable emulator.

| Task | Dependencies | Deliverables | Test Coverage |
|------|-------------|-------------|---------------|
| 1.1 Set up SPM project structure | None | Package.swift compiles with all three targets | Build succeeds |
| 1.2 Import jzIntv source as C target | 1.1 | jzIntv C files compile as `CEmulatorCore`; `USE_AS_BACKEND` defined | Build succeeds; `jzintv_entry_point` symbol exists |
| 1.3 Implement gfx_bridge.c | 1.2 | Framebuffer written to shared memory buffer each frame | Unit test: buffer contains non-zero pixel data after frame step |
| 1.4 Implement snd_bridge.c | 1.2 | PCM samples written to ring buffer | Unit test: ring buffer fills with audio data during emulation |
| 1.5 Implement event_bridge.c | 1.2 | `event_enqueue_custom()` exposed and callable | Unit test: enqueued event changes pad state |
| 1.6 Implement plat_bridge.c | 1.2 | Timing via mach_absolute_time; no SDL dependency | Unit test: timing functions return monotonically increasing values |
| 1.7 EmulatorBridge Swift wrapper | 1.3, 1.4, 1.5, 1.6 | `EmulatorBridge` class: init, loadROM, start, pause, resume, stop | Unit tests with mock core protocol |
| 1.8 EmulatorThread | 1.7 | Dedicated thread running emulation loop | Test: thread starts/stops cleanly; frame callback fires |
| 1.9 FrameBuffer double-buffering | 1.3 | Swift reads latest frame without tearing | Test: concurrent read/write produces valid frames |
| 1.10 Metal renderer | 1.9 | MTKView displays framebuffer as scaled texture | Visual test: colored pixels appear on screen |
| 1.11 Audio output | 1.4 | AVAudioSourceNode plays emulator audio | Audible test: sound plays without crackling |
| 1.12 Keyboard input (default mapping) | 1.5 | Arrow keys, number row, modifier keys send events to emulator | Test: key press generates correct event name |
| 1.13 ROM loading via Open dialog | 1.7 | File > Open loads ROM; emulation starts | Test: ROM loads; emulator state is Running |
| 1.14 BIOS auto-detection | 1.7 | Finds exec.bin/grom.bin in known paths | Test: finds BIOS in test directory |
| 1.15 Basic menu bar | None | File (Open, Quit), Emulation (Pause, Reset) menus | UI test: menu items exist and are clickable |
| 1.16 BIN+CFG pairing | 1.13 | Loading .bin automatically finds .cfg | Test: .bin load with adjacent .cfg succeeds |

**Phase 1 exit criteria**: User can open a ROM, see the game, hear audio, and play using the keyboard.

### Phase 2: Virtual Controllers
**Goal**: On-screen clickable controller with overlay support.

| Task | Dependencies | Deliverables | Test Coverage |
|------|-------------|-------------|---------------|
| 2.1 ControllerView layout | Phase 1 | SwiftUI view showing disc, keypad, action buttons | ViewInspector: all subviews present |
| 2.2 Keypad button interaction | 2.1 | Click sends PD0L_KPx press/release events | Test: mouseDown/mouseUp generate correct event pair |
| 2.3 Disc pad interaction | 2.1 | Click/drag on disc sends direction events; 16-direction support | Test: click at angle θ maps to correct direction |
| 2.4 Action button interaction | 2.1 | Click sends PD0L_A_T/L/R events | Test: each button generates correct event |
| 2.5 Visual press feedback | 2.2, 2.3, 2.4 | Buttons highlight on press; disc shows direction indicator | ViewInspector: pressed state changes appearance |
| 2.6 Keyboard reflected on controller | 2.1 | Key presses highlight corresponding virtual button | Test: key event updates ControllerState; view reflects state |
| 2.7 Two-controller toggle | 2.1 | Toggle shows/hides second controller; second sends PD0R_* events | Test: toggle changes controller count; P2 events use PD0R prefix |
| 2.8 Generic overlay | 2.1 | Default overlay with button numbers displayed on keypad | ViewInspector: overlay image present |
| 2.9 User overlay loading | 2.8 | Load PNG/JPEG from overlay directory; display on keypad | Test: valid image loads; invalid image falls back to generic |
| 2.10 Per-ROM overlay association | 2.9 | Associate overlay with ROM in settings | Test: association persists; correct overlay loads for ROM |
| 2.11 Overlay auto-detection | 2.9 | Match overlay filename to ROM filename | Test: "Astrosmash.png" matches "Astrosmash.bin" |
| 2.12 Keyboard hint overlay | 2.8 | Show key labels on keypad buttons | ViewInspector: hint labels present when enabled |
| 2.13 Keyboard hint toggle/preference | 2.12 | Toggle on/off; persists across launches | Test: setting persists in UserDefaults |

**Phase 2 exit criteria**: User can play using mouse clicks on virtual controller. Overlays display. Keyboard input reflected visually.

### Phase 3: ROM Management & Settings
**Goal**: Full ROM library, keyboard remapping, display options.

| Task | Dependencies | Deliverables | Test Coverage |
|------|-------------|-------------|---------------|
| 3.1 ROM directory scanning | Phase 1 | ROMDiscoveryService scans configured directories | Test: finds .rom, .bin, .int, .itv files; ignores others |
| 3.2 ROM browser view | 3.1 | List view with ROM names, click to load | ViewInspector: list populated; UI test: click loads ROM |
| 3.3 ROM search/filter | 3.2 | Text field filters list in real time | Test: filter "astro" shows "Astrosmash" |
| 3.4 Recent ROMs | Phase 1 | File > Open Recent menu | Test: loading ROM adds to recents; max 10 items |
| 3.5 Drag-and-drop ROM loading | Phase 1 | Drop .rom/.bin on window to load | UI test: drop event triggers ROM load |
| 3.6 ROM directory configuration | 3.1 | Settings UI to add/remove scan directories | Test: adding directory triggers rescan |
| 3.7 BIOS path override | Phase 1 | Settings field for exec.bin/grom.bin paths | Test: manual path overrides auto-detect |
| 3.8 Keyboard remapping UI | Phase 1 | Settings panel showing current mappings; click to rebind | Test: rebinding key updates mapping; new key sends correct event |
| 3.9 Persist key mappings | 3.8 | Save to JSON file; load on launch | Test: mappings survive app restart |
| 3.10 Reset key mappings | 3.8 | Button restores default mappings | Test: reset replaces custom with defaults |
| 3.11 Window resize / aspect ratio | Phase 1 | Game display scales within window; correct aspect ratio maintained | Test: resize triggers layout update; aspect ratio preserved |
| 3.12 Fullscreen mode | 3.11 | Cmd+F toggles fullscreen | UI test: fullscreen toggles; game fills screen |
| 3.13 Integer scaling option | 3.11 | Setting to snap to integer multiples | Test: scaling factor is integer when enabled |
| 3.14 Pixel filtering option | 3.11 | Toggle nearest-neighbor vs bilinear | Test: MTLSamplerDescriptor minFilter changes |
| 3.15 Settings persistence | 3.6, 3.7, 3.8 | All settings saved via SettingsService | Test: all settings round-trip through save/load |
| 3.16 About window | None | Version, credits, GPL notice | UI test: window opens with expected content |

**Phase 3 exit criteria**: Full ROM library management. Customizable keyboard mappings. Display scaling options including fullscreen.

### Phase 4: Polish & Gamepad Support
**Goal**: Physical gamepad input, UI polish, distribution readiness.

| Task | Dependencies | Deliverables | Test Coverage |
|------|-------------|-------------|---------------|
| 4.1 Game Controller framework integration | Phase 1 | Detect connected USB/Bluetooth controllers | Test: mock controller detected |
| 4.2 Gamepad-to-Intellivision mapping | 4.1 | D-pad/stick = disc; face buttons = action; overlay for keypad | Test: gamepad input generates correct events |
| 4.3 Custom gamepad mapping | 4.2 | Settings UI for gamepad remapping | Test: custom mapping persists and applies |
| 4.4 Two-gamepad support | 4.2 | Two physical controllers = two Intellivision controllers | Test: second gamepad sends PD0R events |
| 4.5 Controller panel hide/show | Phase 2 | Toggle controller panel visibility | UI test: panel hides; game display expands |
| 4.6 Toolbar | Phase 1 | Play/Pause, Reset, Open, Controller toggle buttons | UI test: toolbar buttons trigger correct actions |
| 4.7 App icon | None | macOS app icon | Asset catalog contains icon |
| 4.8 Code signing & notarization | All | Signed, notarized .app bundle | App launches without Gatekeeper warning |
| 4.9 DMG distribution | 4.8 | DMG installer with drag-to-Applications | DMG mounts; app copies and launches |
| 4.10 Player 2 keyboard mapping | Phase 1 | WASD + numpad for Player 2 | Test: P2 keys generate PD0R events |

**Phase 4 exit criteria**: Physical gamepads supported. App distributable as signed DMG.

---

## 5. Testing Strategy

### 5.1 Principles

- **Test-Driven Development**: Write tests before implementation for every feature.
- **Protocol-based dependency injection**: Every service and external dependency accessed through a protocol. Mock implementations provided for all protocols.
- **AI agent optimized**: Tests are self-contained, deterministic, and require no manual setup. Test names describe the behavior being tested in plain English.
- **No global mutable state**: All state flows through injected dependencies. No singletons.

### 5.2 Testing Layers

```
Layer              Framework          What it tests                    Target coverage
─────────────────────────────────────────────────────────────────────────────────────
C Core API         Swift Testing      C functions via Swift imports     90%+
EmulatorBridge     Swift Testing      Thread mgmt, buffers, mapping    95%+
ViewModels         Swift Testing      State transitions, logic         95%+
Services           Swift Testing      ROM discovery, settings, overlays 95%+
Views              ViewInspector      View hierarchy, state binding    80%+
Integration        Swift Testing      Multi-layer interactions         80%+
UI Automation      XCUITest           User workflows end-to-end        Key flows
```

### 5.3 Protocol Definitions for Testability

Every external boundary gets a protocol. AI agents can generate mock implementations from these protocols alone.

```swift
// MARK: - Core Protocols

protocol EmulatorCoreProtocol {
    func loadROM(path: String, biosPath: String) throws
    func start()
    func pause()
    func resume()
    func reset()
    func stop()
    func sendInput(event: String, pressed: Bool)
    var state: EmulatorState { get }  // .idle, .running, .paused, .error
    var delegate: EmulatorCoreDelegate? { get set }
}

protocol EmulatorCoreDelegate: AnyObject {
    func emulatorCore(_ core: EmulatorCoreProtocol, didRenderFrame buffer: UnsafeBufferPointer<UInt8>)
    func emulatorCore(_ core: EmulatorCoreProtocol, didProduceAudio samples: UnsafeBufferPointer<Int16>, count: Int)
    func emulatorCore(_ core: EmulatorCoreProtocol, didChangeState state: EmulatorState)
}

protocol FrameBufferProtocol {
    func writeFrame(_ pixels: UnsafeBufferPointer<UInt8>)
    func readFrame() -> UnsafeBufferPointer<UInt8>?
}

protocol AudioOutputProtocol {
    func start(sampleRate: Double) throws
    func stop()
    func enqueue(samples: UnsafeBufferPointer<Int16>, count: Int)
}

protocol InputMapperProtocol {
    func eventName(for key: KeyEquivalent, modifiers: EventModifiers) -> String?
    func setMapping(key: KeyEquivalent, modifiers: EventModifiers, event: String)
    func resetToDefaults()
    var currentMappings: [KeyMapping] { get }
}

protocol ROMDiscoveryServiceProtocol {
    func scanDirectories(_ paths: [URL]) -> [ROMFile]
    func findBIOSFiles() -> BIOSPaths?
}

protocol OverlayServiceProtocol {
    func loadOverlay(for rom: ROMFile) -> NSImage?
    func setOverlay(image: URL, for rom: ROMFile)
    func overlayDirectoryURL() -> URL
}

protocol SettingsServiceProtocol {
    var romDirectories: [URL] { get set }
    var biosPath: BIOSPaths? { get set }
    var showKeyboardHints: Bool { get set }
    var controllerCount: Int { get set }
    var pixelFiltering: PixelFiltering { get set }
    var useIntegerScaling: Bool { get set }
    var keyMappings: [KeyMapping] { get set }
}
```

### 5.4 Test Naming Convention

Tests use the pattern: `test_<unit>_<scenario>_<expectedResult>`

```swift
@Test func test_inputMapper_arrowKeyUp_returnsPD0L_J_N() { ... }
@Test func test_romDiscovery_directoryWithMixedFiles_returnsOnlyROMFiles() { ... }
@Test func test_controllerViewModel_keypadButtonPressed_sendsEventAndUpdatesState() { ... }
@Test func test_emulatorBridge_loadROMWithMissingBIOS_throwsBIOSNotFoundError() { ... }
```

### 5.5 Test Data & Fixtures

- **Mock BIOS files**: Zero-filled files named exec.bin/grom.bin for path-detection tests (not for emulation).
- **Test ROM**: A minimal valid .rom file (or crafted byte sequence) for load-path tests.
- **Test overlay images**: Small PNG files for overlay loading tests.
- **All test fixtures live in `Tests/Fixtures/`**.

### 5.6 What NOT to Unit Test

- Metal shader output (visual verification only)
- Actual audio playback (verify samples reach the ring buffer, not speaker output)
- jzIntv core emulation correctness (that's jzIntv's responsibility)
- Exact pixel colors of the virtual controller (test structure, not aesthetics)

---

## 6. Data Flow Diagrams

### 6.1 Frame Rendering Pipeline

```
jzIntv STIC tick
    → stic.disp[] (160x200 4bpp indexed)
    → gfx_bridge.c copies to shared buffer (160x200 8bpp with palette applied)
    → EmulatorBridge.FrameBuffer.writeFrame() (atomic buffer swap)
    → MetalRenderer reads FrameBuffer.readFrame()
    → texture.replace(region:...) uploads to MTLTexture
    → Fragment shader samples texture → drawable → screen
```

### 6.2 Audio Pipeline

```
jzIntv PSG/Intellivoice tick
    → snd_bridge.c snd_fill() callback produces sint16 PCM
    → Writes to lock-free ring buffer
    → AVAudioSourceNode render callback reads from ring buffer
    → AVAudioEngine → speakers
```

### 6.3 Input Pipeline (Keyboard)

```
macOS key event (NSEvent)
    → SwiftUI .onKeyPress / NSEvent monitor
    → InputMapper.eventName(for:modifiers:) → "PD0L_KP1"
    → ControllerViewModel updates ControllerState (for visual feedback)
    → EmulatorBridge.sendInput(event: "PD0L_KP1", pressed: true)
    → event_enqueue_custom(1, "PD0L_KP1") [C call]
    → jzIntv event queue → pad_t state update
```

### 6.4 Input Pipeline (Mouse Click on Virtual Controller)

```
Mouse click on KeypadView button "5"
    → SwiftUI gesture handler
    → ControllerViewModel.keypadPressed(button: .five, player: .one)
    → Updates ControllerState (visual feedback)
    → EmulatorBridge.sendInput(event: "PD0L_KP5", pressed: true)
    → event_enqueue_custom(1, "PD0L_KP5") [C call]
    → jzIntv event queue → pad_t state update
```

---

## 7. jzIntv Event Name Reference

Complete list of event names used for input injection via `event_enqueue_custom()`:

### Per-Controller Events (x = L for Player 1, R for Player 2)

**Keypad (12 buttons)**:
`PD0x_KP1`, `PD0x_KP2`, `PD0x_KP3`, `PD0x_KP4`, `PD0x_KP5`, `PD0x_KP6`, `PD0x_KP7`, `PD0x_KP8`, `PD0x_KP9`, `PD0x_KP0`, `PD0x_KPC` (Clear), `PD0x_KPE` (Enter)

**Directional Disc (16 directions)**:
`PD0x_J_N`, `PD0x_J_NNE`, `PD0x_J_NE`, `PD0x_J_ENE`, `PD0x_J_E`, `PD0x_J_ESE`, `PD0x_J_SE`, `PD0x_J_SSE`, `PD0x_J_S`, `PD0x_J_SSW`, `PD0x_J_SW`, `PD0x_J_WSW`, `PD0x_J_W`, `PD0x_J_WNW`, `PD0x_J_NW`, `PD0x_J_NNW`

**Action Buttons (3 buttons)**:
`PD0x_A_T` (Top), `PD0x_A_L` (Lower-Left), `PD0x_A_R` (Lower-Right)

---

## 8. Default Keyboard Mapping

### Player 1 (PD0L)

| Key(s) | Controller Input | Event |
|--------|-----------------|-------|
| ↑ | Disc North | PD0L_J_N |
| ↓ | Disc South | PD0L_J_S |
| ← | Disc West | PD0L_J_W |
| → | Disc East | PD0L_J_E |
| ↑+→ | Disc NE | PD0L_J_NE |
| ↑+← | Disc NW | PD0L_J_NW |
| ↓+→ | Disc SE | PD0L_J_SE |
| ↓+← | Disc SW | PD0L_J_SW |
| 1 | Keypad 1 | PD0L_KP1 |
| 2 | Keypad 2 | PD0L_KP2 |
| 3 | Keypad 3 | PD0L_KP3 |
| 4 | Keypad 4 | PD0L_KP4 |
| 5 | Keypad 5 | PD0L_KP5 |
| 6 | Keypad 6 | PD0L_KP6 |
| 7 | Keypad 7 | PD0L_KP7 |
| 8 | Keypad 8 | PD0L_KP8 |
| 9 | Keypad 9 | PD0L_KP9 |
| 0 | Keypad 0 | PD0L_KP0 |
| - | Keypad Clear | PD0L_KPC |
| = | Keypad Enter | PD0L_KPE |
| Left Shift | Action Top | PD0L_A_T |
| Left Control | Action Lower-Left | PD0L_A_L |
| Left Option | Action Lower-Right | PD0L_A_R |

### Player 2 (PD0R)

| Key(s) | Controller Input | Event |
|--------|-----------------|-------|
| W | Disc North | PD0R_J_N |
| S | Disc South | PD0R_J_S |
| A | Disc West | PD0R_J_W |
| D | Disc East | PD0R_J_E |
| Numpad 1 | Keypad 1 | PD0R_KP1 |
| Numpad 2 | Keypad 2 | PD0R_KP2 |
| ... | ... | ... |
| Numpad 0 | Keypad 0 | PD0R_KP0 |
| Right Shift | Action Top | PD0R_A_T |
| Right Control | Action Lower-Left | PD0R_A_L |
| Right Option | Action Lower-Right | PD0R_A_R |

### Emulator Controls (non-remappable)

| Key | Action |
|-----|--------|
| Escape | Pause/Resume |
| Cmd+R | Reset |
| Cmd+Q | Quit |
| Cmd+O | Open ROM |
| Cmd+F | Toggle Fullscreen |

---

## 9. Settings Persistence

Settings stored via `UserDefaults` with a `SettingsService` wrapper:

| Setting | Type | Default |
|---------|------|---------|
| `romDirectories` | `[URL]` | `[]` |
| `biosExecPath` | `URL?` | Auto-detected |
| `biosGromPath` | `URL?` | Auto-detected |
| `showKeyboardHints` | `Bool` | `true` |
| `controllerCount` | `Int` | `1` |
| `pixelFiltering` | `enum` | `.nearestNeighbor` |
| `useIntegerScaling` | `Bool` | `false` |
| `recentROMs` | `[URL]` | `[]` |

Keyboard mappings stored separately in `~/Library/Application Support/jzintMacUI/keymappings.json`.
Overlay associations stored in `~/Library/Application Support/jzintMacUI/overlays.json`.

---

## 10. Non-Requirements & Constraints

| Item | Notes |
|------|-------|
| Save states | jzIntv does not support emulator save states. JLP cart-level saves work automatically. |
| Netplay | Out of scope. |
| Cheat codes | Out of scope. |
| ECS keyboard | Out of scope for initial release. |
| Bundled ROMs | Not legal. User must supply their own ROMs and BIOS files. |
| Bundled overlays | Not legal. User supplies their own. Generic overlay included. |
| Cross-platform | macOS only. |
| Intel Mac support | Nice-to-have; primary target is Apple Silicon. Universal binary if feasible. |

---

## 11. Dependencies

| Dependency | Version | Purpose |
|-----------|---------|---------|
| jzIntv source | SVN r2110 / GitHub mirror | Emulation core |
| Swift | 5.9+ | App language |
| SwiftUI | macOS 13+ | UI framework |
| Metal | macOS 13+ | GPU rendering |
| AVFoundation | macOS 13+ | Audio output |
| Game Controller | macOS 13+ | Physical gamepad support (Phase 4) |
| ViewInspector | Latest | SwiftUI view testing |
| TPCircularBuffer | Latest | Lock-free audio ring buffer (or custom implementation) |

---

## 12. Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| jzIntv C source may not compile cleanly with modern clang/SPM | Blocks Phase 1 | Budget time for build fixes; reference jzIntvImGui's CMakeLists for known working config |
| SDL removal may have deep tentacles in jzIntv source | Blocks Phase 1 | Map all SDL dependencies upfront; create stub headers if needed |
| 16-direction disc interaction UX may be poor with mouse | Degrades Phase 2 | Prototype disc interaction early; consider drag-based input |
| Audio latency from ring buffer bridging | Degrades Phase 1 | Tune ring buffer size; target 10-20ms latency |
| GPL v2 license may limit distribution channels | Limits Phase 4 | Distribute as DMG from website, not Mac App Store (App Store TOS may conflict with GPL) |
| jzIntv source hasn't been updated since 2020 | Low | Source is stable; Intellivision hardware is fixed; no new features needed from upstream |

---

## 13. Glossary

| Term | Definition |
|------|-----------|
| **jzIntv** | Joe Zbiciak's Intellivision emulator (GPL v2 C codebase) |
| **STIC** | Standard Television Interface Chip (AY-3-8900) — Intellivision video processor |
| **PSG** | Programmable Sound Generator (AY-3-8910) — Intellivision audio chip |
| **CP-1600** | General Instrument 16-bit CPU used in the Intellivision |
| **PD0L / PD0R** | Player Device 0 Left / Right — jzIntv names for controller 1 and 2 |
| **exec.bin** | Intellivision Executive ROM (BIOS) — required to run games |
| **grom.bin** | Intellivision Graphics ROM — required to run games |
| **Overlay** | Plastic insert that slides over the Intellivision keypad to label buttons per-game |
| **BIN+CFG** | ROM format: raw binary (.bin) paired with memory map config (.cfg) |
| **JLP** | Jean-Luc Project — enhanced cartridge format with flash saves and acceleration |
| **ECS** | Entertainment Computer System — Intellivision expansion with keyboard and extra ports |
