import SwiftUI

/// Layer stack for the selected slide, frontmost first.
/// Rendered as a section inside the inspector form.
struct LayerListSection: View {
    @EnvironmentObject private var store: WorkspaceStore

    var body: some View {
        Section("Layers") {
            let elements = store.selectedSlide?.design.orderedElements.reversed() ?? []

            if elements.isEmpty {
                Text("No layers on this slide.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(elements)) { element in
                    LayerRow(element: element, isSelected: store.selectedElementID == element.id)
                }
            }

            HStack(spacing: 4) {
                Button {
                    store.duplicateSelectedElement()
                } label: {
                    Image(systemName: "plus.square.on.square")
                }
                .help("Duplicate layer")

                Button {
                    store.deleteSelectedElement()
                } label: {
                    Image(systemName: "trash")
                }
                .help("Delete layer")

                Spacer()

                Button {
                    store.moveSelectedElement(forward: true)
                } label: {
                    Image(systemName: "square.2.layers.3d.top.filled")
                }
                .help("Bring forward")

                Button {
                    store.moveSelectedElement(forward: false)
                } label: {
                    Image(systemName: "square.2.layers.3d.bottom.filled")
                }
                .help("Send backward")
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
            .disabled(store.selectedElement == nil)
        }
    }
}

private struct LayerRow: View {
    @EnvironmentObject private var store: WorkspaceStore
    var element: SlideElement
    var isSelected: Bool
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.system(size: 11))
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                .frame(width: 16)

            Text(element.name)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .lineLimit(1)
                .foregroundStyle(element.visible ? .primary : .secondary)

            Spacer(minLength: 4)

            if isHovered || !element.visible {
                toggleButton(
                    systemImage: element.visible ? "eye" : "eye.slash",
                    help: element.visible ? "Hide layer" : "Show layer"
                ) {
                    store.updateElement(element.id) { $0.visible.toggle() }
                }
            }

            if isHovered || element.locked {
                toggleButton(
                    systemImage: element.locked ? "lock.fill" : "lock.open",
                    help: element.locked ? "Unlock layer" : "Lock layer"
                ) {
                    store.updateElement(element.id) { $0.locked.toggle() }
                }
            }
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 6)
        .contentShape(Rectangle())
        .background(
            isSelected ? Color.accentColor.opacity(0.16) : .clear,
            in: RoundedRectangle(cornerRadius: 5)
        )
        .onTapGesture {
            store.selectElement(element.id)
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private func toggleButton(systemImage: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 10.5))
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
        .help(help)
    }

    private var iconName: String {
        switch element.kind {
        case .text: "textformat"
        case .scriptureText: "text.quote"
        case .songLyricText: "music.note"
        case .image: "photo"
        case .shape: "rectangle"
        case .lowerThird: "rectangle.bottomthird.inset.filled"
        }
    }
}
