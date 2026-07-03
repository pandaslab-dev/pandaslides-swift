import SwiftUI

struct LayerListView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)
        let elements = store.selectedSlide?.design.elements.sorted { $0.zIndex > $1.zIndex } ?? []

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Layers")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                layerButton("Add Text", icon: "textformat") {
                    store.addTextLayer()
                }
                layerButton("Add Shape", icon: "rectangle") {
                    store.addShapeLayer()
                }
            }

            VStack(spacing: 1) {
                ForEach(elements) { element in
                    layerRow(element: element, theme: theme)
                }
            }
            .background(theme.separator)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            HStack(spacing: 6) {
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
                    store.bringSelectedElementForward()
                } label: {
                    Image(systemName: "arrow.up.to.line.compact")
                }
                .help("Bring forward")

                Button {
                    store.sendSelectedElementBackward()
                } label: {
                    Image(systemName: "arrow.down.to.line.compact")
                }
                .help("Send backward")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private func layerRow(element: SlideElement, theme: PandaTheme) -> some View {
        let isSelected = store.selectedElementID == element.id

        return HStack(spacing: 8) {
            Image(systemName: iconName(for: element.kind))
                .frame(width: 18)
                .foregroundStyle(isSelected ? theme.accent : theme.secondaryText)

            Text(element.name)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .lineLimit(1)
                .foregroundStyle(theme.primaryText)

            Spacer()

            Button {
                store.selectElement(element.id)
                store.updateSelectedElement { element in
                    element.visible.toggle()
                }
            } label: {
                Image(systemName: element.visible ? "eye" : "eye.slash")
            }
            .buttonStyle(.plain)
            .help(element.visible ? "Hide layer" : "Show layer")

            Button {
                store.selectElement(element.id)
                store.updateSelectedElement { element in
                    element.locked.toggle()
                }
            } label: {
                Image(systemName: element.locked ? "lock" : "lock.open")
            }
            .buttonStyle(.plain)
            .help(element.locked ? "Unlock layer" : "Lock layer")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(isSelected ? theme.selection : theme.panelSecondaryBackground)
        .contentShape(Rectangle())
        .onTapGesture {
            store.selectElement(element.id)
        }
    }

    private func layerButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .help(title)
    }

    private func iconName(for kind: SlideElementKind) -> String {
        switch kind {
        case .text: "textformat"
        case .scriptureText: "text.quote"
        case .songLyricText: "music.note"
        case .image: "photo"
        case .shape: "rectangle"
        case .lowerThird: "rectangle.bottomthird.inset.filled"
        }
    }
}
