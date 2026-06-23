import SwiftUI

/// Sidebar view showing the ROM library with search, favorites, and directory management.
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
                ScrollViewReader { proxy in
                    List {
                        // Favorites section
                        if !viewModel.favoritedROMs.isEmpty {
                            Section("Favorites") {
                                ForEach(viewModel.favoritedROMs) { rom in
                                    romRow(rom)
                                }
                            }
                        }

                        // All games section
                        Section(viewModel.favoritedROMs.isEmpty ? "Games" : "All Games") {
                            ForEach(viewModel.unfavoritedROMs) { rom in
                                romRow(rom)
                            }
                        }
                    }
                    .listStyle(.sidebar)
                }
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

    private func romRow(_ rom: ROMFile) -> some View {
        HStack {
            // Playing indicator or chip icon
            Image(systemName: viewModel.playingROM == rom ? "play.fill" : "cpu")
                .foregroundColor(viewModel.playingROM == rom ? .green : .accentColor)
                .frame(width: 16)

            // ROM name
            Text(rom.displayName)
                .font(.system(size: 12, weight: viewModel.playingROM == rom ? .semibold : .regular))
                .lineLimit(1)

            Spacer()

            // Favorite star
            Button {
                viewModel.toggleFavorite(rom)
            } label: {
                let isFav = viewModel.isFavorite(rom)
                let isSelected = viewModel.selectedROM == rom
                Image(systemName: isFav ? "star.fill" : "star")
                    .foregroundColor(isFav ? .yellow : (isSelected ? .white.opacity(0.5) : .gray.opacity(0.4)))
                    .font(.system(size: 11))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .listRowBackground(
            viewModel.selectedROM == rom
                ? Color.accentColor
                : (viewModel.playingROM == rom ? Color.green.opacity(0.1) : Color.clear)
        )
        .foregroundColor(viewModel.selectedROM == rom ? .white : .primary)
        .onTapGesture(count: 2) {
            viewModel.loadROM(rom)
        }
        .onTapGesture(count: 1) {
            viewModel.selectedROM = rom
        }
    }
}
