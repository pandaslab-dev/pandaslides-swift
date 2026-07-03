import SwiftUI

struct RundownView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var songTitle = ""
    @State private var pastedLyrics = """
    [Verse 1]
    Line one
    Line two

    [Chorus]
    Line one
    Line two
    """

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        VStack(spacing: 0) {
            header(theme: theme)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(store.project.serviceItems.sorted { $0.orderIndex < $1.orderIndex }) { item in
                        serviceItemView(item, theme: theme)
                    }
                }
                .padding(10)
            }

            footer(theme: theme)
        }
        .background(theme.panelBackground)
        .sheet(isPresented: $store.isSongImportPresented) {
            songImportSheet(theme: theme)
        }
    }

    private func header(theme: PandaTheme) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("Rundown")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.primaryText)
                Spacer()
                Button {
                    store.addServiceItem()
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .help("Add section")

                Button {
                    store.isSongImportPresented = true
                } label: {
                    Image(systemName: "music.note.list")
                }
                .help("Paste song lyrics")
            }

            HStack(spacing: 6) {
                Button {
                    store.addSlide()
                } label: {
                    Label("Slide", systemImage: "plus.rectangle.on.rectangle")
                }

                Button {
                    store.duplicateSelectedSlide()
                } label: {
                    Image(systemName: "plus.square.on.square")
                }
                .help("Duplicate selected slide")

                Button {
                    store.deleteSelectedSlide()
                } label: {
                    Image(systemName: "trash")
                }
                .help("Delete selected slide")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(10)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func serviceItemView(_ item: ServiceItem, theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: iconName(for: item.type))
                    .foregroundStyle(theme.accent)
                    .frame(width: 18)

                TextField("Section", text: Binding(
                    get: { item.title },
                    set: { title in
                        store.updateServiceItem(item.id) { item in
                            item.title = title
                        }
                    }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.primaryText)

                Spacer()

                if store.selectedServiceItemID == item.id {
                    Button {
                        store.moveSelectedServiceItem(delta: -1)
                    } label: {
                        Image(systemName: "chevron.up")
                    }
                    .buttonStyle(.plain)
                    .help("Move section up")

                    Button {
                        store.moveSelectedServiceItem(delta: 1)
                    } label: {
                        Image(systemName: "chevron.down")
                    }
                    .buttonStyle(.plain)
                    .help("Move section down")
                }
            }

            ForEach(item.slides.sorted { $0.orderIndex < $1.orderIndex }) { slide in
                slideRow(slide: slide, item: item, theme: theme)
            }
        }
        .padding(8)
        .background(item.id == store.selectedServiceItemID ? theme.panelSecondaryBackground : theme.panelBackground)
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay {
            RoundedRectangle(cornerRadius: 7)
                .stroke(theme.border.opacity(item.id == store.selectedServiceItemID ? 0.9 : 0.45), lineWidth: 1)
        }
    }

    private func slideRow(slide: Slide, item: ServiceItem, theme: PandaTheme) -> some View {
        let selected = slide.id == store.selectedSlideID
        let queued = slide.id == store.queuedSlideID
        let live = slide.id == store.liveSlideID

        return Button {
            store.selectedServiceItemID = item.id
            store.selectSlide(slide.id, queue: true)
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Text("\(slide.orderIndex + 1)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.mutedText)
                    .frame(width: 20, alignment: .trailing)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(slide.title.isEmpty ? "Untitled" : slide.title)
                            .font(.system(size: 12, weight: selected ? .semibold : .regular))
                            .foregroundStyle(theme.primaryText)
                            .lineLimit(1)

                        if live {
                            statusPill("LIVE", color: theme.live)
                        }

                        if queued && !live {
                            statusPill("Q", color: theme.accent)
                        }
                    }

                    Text(slide.body.replacingOccurrences(of: "\n", with: " / "))
                        .font(.system(size: 11))
                        .foregroundStyle(theme.mutedText)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 6)
            .background(selected ? theme.selection : theme.controlBackground.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Go Live") {
                store.queueSlide(slide.id)
                store.goLive()
            }
            Button("Duplicate") {
                store.selectSlide(slide.id, queue: true)
                store.duplicateSelectedSlide()
            }
            Button("Delete") {
                store.selectSlide(slide.id, queue: true)
                store.deleteSelectedSlide()
            }
        }
    }

    private func footer(theme: PandaTheme) -> some View {
        HStack(spacing: 8) {
            Button {
                store.moveSelectedSlide(delta: -1)
            } label: {
                Image(systemName: "arrow.up")
            }
            .help("Move slide up")

            Button {
                store.moveSelectedSlide(delta: 1)
            } label: {
                Image(systemName: "arrow.down")
            }
            .help("Move slide down")

            Spacer()

            Button {
                store.deleteSelectedServiceItem()
            } label: {
                Image(systemName: "folder.badge.minus")
            }
            .help("Delete selected section")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .padding(10)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .top) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func songImportSheet(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Paste Song Lyrics")
                .font(.system(size: 18, weight: .semibold))

            TextField("Song title", text: $songTitle)
                .textFieldStyle(.roundedBorder)

            TextEditor(text: $pastedLyrics)
                .font(.system(.body, design: .monospaced))
                .frame(width: 560, height: 340)
                .scrollContentBackground(.hidden)
                .background(theme.inputBackground)
                .clipShape(RoundedRectangle(cornerRadius: 7))

            HStack {
                Spacer()
                Button("Cancel") {
                    store.isSongImportPresented = false
                }
                Button("Import Song") {
                    store.importSong(title: songTitle, lyrics: pastedLyrics)
                    store.isSongImportPresented = false
                    songTitle = ""
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(minWidth: 600)
        .background(theme.panelBackground)
    }

    private func statusPill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func iconName(for type: ServiceItemType) -> String {
        switch type {
        case .welcome: "hand.wave"
        case .song: "music.note"
        case .scripture: "text.book.closed"
        case .message: "mic"
        case .announcement: "megaphone"
        case .closing: "figure.walk.departure"
        case .custom: "square.stack.3d.up"
        }
    }
}
