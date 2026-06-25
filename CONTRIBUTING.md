# Contributing to IntelliMac

Thanks for your interest in improving IntelliMac! This document covers how to build, test, and submit changes.

## Getting started

IntelliMac uses a git submodule for the jzIntv source, so clone recursively:

```bash
git clone --recursive https://github.com/craigk5n/IntelliMac.git
cd IntelliMac
swift build
swift test
```

Already cloned without `--recursive`? Run `git submodule update --init --recursive`.

You'll also need the Intellivision BIOS ROMs (`exec.bin`, `grom.bin`) to run anything — see the [README](README.md#bios-setup). These are **not** distributed with the project.

## Project layout

IntelliMac has three layers — SwiftUI app (`IntelliMac`) → Swift bridge (`EmulatorBridge`) → C core (`CEmulatorCore`). See [CLAUDE.md](CLAUDE.md) for an architecture overview and [PRD.md](PRD.md) for the product plan.

## Ground rules

- **Do not modify files under `Sources/CEmulatorCore/jzintv/`.** That's the upstream jzIntv submodule. Platform-specific changes belong in `Sources/CEmulatorCore/backends/`, and files that shouldn't compile go in the `exclude:` list in `Package.swift`.
- **Match the surrounding code.** Follow the existing naming, formatting, and comment density in the file you're editing rather than introducing a new style.
- **Keep the bridge testable.** New services and external boundaries should be protocol-based so they can be mocked, consistent with the existing `EmulatorBridge`, `FrameBuffer`, `ROMLoader`, etc.
- **No copyrighted content.** Never commit ROMs, BIOS files, or original overlay artwork.

## Testing

Tests use the [Swift Testing](https://developer.apple.com/documentation/testing) framework (`@Test`, `@Suite`, `#expect`), not XCTest.

```bash
swift test                                 # run everything
swift test --filter EmulatorBridgeTests    # one target
swift test --filter "InputMapper Tests"    # one suite by name
swift test --filter "Arrow up maps"        # one test by name
```

Please add or update tests for any behavior change, and make sure `swift build` and `swift test` both pass before opening a PR.

## Submitting changes

1. Fork the repo and create a topic branch off `main`.
2. Make your change, with tests where it makes sense.
3. Ensure `swift build` and `swift test` pass.
4. Open a pull request and fill out the PR template.

Keep PRs focused on a single logical change — it makes review much faster.

## License of contributions

IntelliMac is licensed under the **GNU General Public License v2** (required by embedding jzIntv). By contributing, you agree that your contributions are licensed under the same GPL v2 terms. See [LICENSE](LICENSE).
