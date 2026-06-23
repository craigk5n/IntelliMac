import SwiftUI

/// Sidebar view showing the ROM library with search and directory management.
struct ROMBrowserView: View {
    @Bindable var viewModel: ROMBrowserViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search ROMs...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)

            Divider()

            // ROM list
            if viewModel.filteredROMs.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    if viewModel.roms.isEmpty {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("No ROMs found")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Button("Add ROM Folder...") {
                            viewModel.addDirectory()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    } else {
                        Text("No matches for \"\(viewModel.searchText)\"")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                List(viewModel.filteredROMs, selection: $viewModel.selectedROM) { rom in
                    ROMListRow(rom: rom,
                               isSelected: viewModel.selectedROM == rom,
                               isPlaying: viewModel.playingROM == rom)
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) {
                            viewModel.loadROM(rom)
                        }
                        .onTapGesture(count: 1) {
                            viewModel.selectedROM = rom
                        }
                }
                .listStyle(.plain)
            }

            Divider()

            // Play button
            if viewModel.selectedROM != nil {
                Button {
                    viewModel.loadSelectedROM()
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Play")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .disabled(viewModel.selectedROM == viewModel.playingROM)
            }

            // Bottom toolbar
            HStack {
                Text("\(viewModel.filteredROMs.count) games")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    viewModel.addDirectory()
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .buttonStyle(.plain)
                .help("Add ROM Directory")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
    }
}

/// A single row in the ROM list.
struct ROMListRow: View {
    let rom: ROMFile
    var isSelected: Bool = false
    var isPlaying: Bool = false

    var body: some View {
        HStack {
            Image(systemName: isPlaying ? "play.fill" : "cpu")
                .foregroundColor(isPlaying ? .green : .accentColor)
                .frame(width: 20)
            Text(rom.displayName)
                .font(.system(size: 12, weight: isPlaying ? .semibold : .regular))
                .lineLimit(1)
        }
        .padding(.vertical, 2)
    }
}
