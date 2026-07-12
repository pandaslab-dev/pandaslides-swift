import SwiftUI

/// Sidebar listing every section and slide in service order.
/// Clicking a slide selects and queues it; Go Live sends the queued slide out.
struct RundownView: View {
    @EnvironmentObject private var store: WorkspaceStore

    var body: some View {
        VStack(spacing: 0) {
            rundownList
            Divider()
            footer
        }
    }

    private var rundownList: some View {
        List(selection: selectedSlideBinding) {
            ForEach(store.project.serviceItems) { item in
                Section {
                    ForEach(item.slides) { slide in
                        RundownSlideRow(
                            slide: slide,
                            isQueued: slide.id == store.queuedSlideID,
                            isLive: slide.id == store.liveSlideID
                        )
                        .tag(slide.id)
                        .contextMenu {
                            slideContextMenu(slide: slide)
                        }
                    }
                    .onMove { offsets, target in
                        store.moveSlides(inSection: item.id, fromOffsets: offsets, toOffset: target)
                    }
                } header: {
                    RundownSectionHeader(item: item)
                }
            }
        }
        .listStyle(.sidebar)
        .overlay {
            if store.project.serviceItems.isEmpty {
                ContentUnavailableView {
                    Label("Empty Rundown", systemImage: "list.bullet.rectangle")
                } description: {
                    Text("Add a section to start building the service.")
                } actions: {
                    Button("Add Section") {
                        store.addServiceItem()
                    }
                }
            }
        }
    }

    private var selectedSlideBinding: Binding<String?> {
        Binding(
            get: { store.selectedSlideID },
            set: { newValue in
                if let newValue, newValue != store.selectedSlideID {
                    store.selectSlide(newValue)
                }
            }
        )
    }

    @ViewBuilder
    private func slideContextMenu(slide: Slide) -> some View {
        Button("Go Live") {
            store.queueSlide(slide.id)
            store.goLive()
        }
        Button("Queue") {
            store.queueSlide(slide.id)
        }
        Divider()
        Button("Duplicate") {
            store.duplicateSlide(slide.id)
        }
        Button("Move Up") {
            store.moveSlide(slide.id, delta: -1)
        }
        Button("Move Down") {
            store.moveSlide(slide.id, delta: 1)
        }
        Divider()
        Button("Delete", role: .destructive) {
            store.deleteSlide(slide.id)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Menu {
                Button("New Slide", systemImage: "rectangle.badge.plus") {
                    store.addSlide()
                }
                Menu("New Section") {
                    ForEach(ServiceItemType.allCases) { type in
                        Button(type.title, systemImage: type.iconName) {
                            store.addServiceItem(type: type)
                        }
                    }
                }
                Divider()
                Button("Import Song Lyrics\u{2026}", systemImage: "music.note.list") {
                    store.isSongImportPresented = true
                }
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.borderless)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Add slides, sections, or import lyrics")

            Spacer()

            Text(slideCountLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(.bar)
    }

    private var slideCountLabel: String {
        let count = store.flattenedSlides.count
        return count == 1 ? "1 slide" : "\(count) slides"
    }
}

private struct RundownSectionHeader: View {
    @EnvironmentObject private var store: WorkspaceStore
    var item: ServiceItem
    @FocusState private var isRenaming: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: item.type.iconName)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 14)

            TextField("Section", text: Binding(
                get: { item.title },
                set: { store.renameServiceItem(item.id, title: $0) }
            ))
            .textFieldStyle(.plain)
            .font(.system(size: 11, weight: .semibold))
            .focused($isRenaming)
            .onSubmit {
                isRenaming = false
                store.endContinuousEdit()
            }

            Spacer(minLength: 0)

            Text("\(item.slides.count)")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.tertiary)
                .monospacedDigit()
        }
        .contextMenu {
            Button("Rename") {
                isRenaming = true
            }
            Button("Add Slide") {
                store.addSlide(toSection: item.id)
            }
            Button("Duplicate Section") {
                store.duplicateServiceItem(item.id)
            }
            Divider()
            Button("Move Up") {
                store.moveServiceItem(item.id, delta: -1)
            }
            Button("Move Down") {
                store.moveServiceItem(item.id, delta: 1)
            }
            Divider()
            Button("Delete Section", role: .destructive) {
                store.deleteServiceItem(item.id)
            }
        }
    }
}

private struct RundownSlideRow: View {
    var slide: Slide
    var isQueued: Bool
    var isLive: Bool

    var body: some View {
        HStack(spacing: 9) {
            SlideRendererView(slide: slide)
                .frame(width: 58, height: 33)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(borderColor, lineWidth: isLive || isQueued ? 1.5 : 1)
                }
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 2) {
                Text(slide.title.isEmpty ? "Untitled" : slide.title)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)

                if !slide.body.isEmpty {
                    Text(slide.body.replacingOccurrences(of: "\n", with: " \u{00B7} "))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if isLive {
                StatusDot(color: PandaColor.live, label: "LIVE")
            } else if isQueued {
                StatusDot(color: PandaColor.queued, label: "Q")
            }
        }
        .padding(.vertical, 2)
    }

    private var borderColor: Color {
        if isLive {
            PandaColor.live
        } else if isQueued {
            PandaColor.queued
        } else {
            Color.primary.opacity(0.12)
        }
    }
}

struct StatusDot: View {
    var color: Color
    var label: String

    var body: some View {
        Text(label)
            .font(.system(size: 8.5, weight: .heavy))
            .kerning(0.4)
            .foregroundStyle(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 2.5)
            .background(color, in: Capsule())
    }
}

/// Sheet for pasting lyrics and splitting them into a song section.
struct SongImportSheet: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.dismiss) private var dismiss
    @State private var songTitle = ""
    @State private var lyrics = ""

    private var sections: [SongSection] {
        SongImportService.parseSections(from: lyrics)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Import Song Lyrics")
                .font(.title3.weight(.semibold))

            TextField("Song title", text: $songTitle)
                .textFieldStyle(.roundedBorder)

            Text("Paste lyrics below. Blank lines start a new slide, and headings like [Verse 1] or Chorus: become slide titles.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            TextEditor(text: $lyrics)
                .font(.system(.body, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(6)
                .frame(minHeight: 260)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.separator)
                }

            HStack {
                Text(previewLabel)
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Import") {
                    store.importSong(title: songTitle, lyrics: lyrics)
                    songTitle = ""
                    lyrics = ""
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(sections.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 560)
    }

    private var previewLabel: String {
        let count = sections.count
        switch count {
        case 0: return "No slides yet"
        case 1: return "1 slide will be created"
        default: return "\(count) slides will be created"
        }
    }
}
