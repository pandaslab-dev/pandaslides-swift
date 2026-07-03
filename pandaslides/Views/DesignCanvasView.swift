import SwiftUI

struct DesignCanvasView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var dragStartFrame: CanvasFrame?
    @State private var resizeStartFrame: CanvasFrame?
    @State private var showVerticalCenterGuide = false
    @State private var showHorizontalCenterGuide = false
    @State private var editingElementID: String?

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        VStack(spacing: 0) {
            canvasHeader(theme: theme)

            GeometryReader { proxy in
                let slide = store.selectedSlide
                let canvasSize = slide?.design.canvasSize ?? .widescreen
                let rect = fittedRect(container: proxy.size, aspectRatio: canvasSize.width / canvasSize.height)
                let scale = rect.width / canvasSize.width

                ZStack {
                    theme.canvasBackground

                    SlideRendererView(
                        slide: slide,
                        showSafeArea: true,
                        selectedElementID: store.selectedElementID
                    )
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.45 : 0.18), radius: 18, x: 0, y: 10)

                    if let slide {
                        interactiveOverlay(slide: slide, rect: rect, scale: scale, theme: theme)
                    } else {
                        emptyCanvasState(theme: theme)
                    }
                }
            }
        }
        .background(theme.appBackground)
    }

    private func canvasHeader(theme: PandaTheme) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.selectedSlide?.title ?? "No Slide")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.primaryText)
                Text("1920 x 1080  |  16:9 canvas")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.mutedText)
            }

            Spacer()

            Button {
                store.addTextLayer()
            } label: {
                Label("Text", systemImage: "textformat")
            }
            .buttonStyle(.bordered)

            Button {
                store.addTextLayer(kind: .songLyricText)
            } label: {
                Label("Lyric", systemImage: "music.note")
            }
            .buttonStyle(.bordered)

            Button {
                store.addImageLayerWithPanel()
            } label: {
                Label("Image", systemImage: "photo")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func interactiveOverlay(slide: Slide, rect: CGRect, scale: Double, theme: PandaTheme) -> some View {
        ZStack(alignment: .topLeading) {
            if showVerticalCenterGuide {
                Rectangle()
                    .fill(theme.accent.opacity(0.72))
                    .frame(width: 1, height: rect.height)
                    .position(x: rect.width / 2, y: rect.height / 2)
            }

            if showHorizontalCenterGuide {
                Rectangle()
                    .fill(theme.accent.opacity(0.72))
                    .frame(width: rect.width, height: 1)
                    .position(x: rect.width / 2, y: rect.height / 2)
            }

            ForEach(slide.design.elements.filter { !$0.locked }.sorted(by: { $0.zIndex < $1.zIndex })) { element in
                elementHitArea(
                    element: element,
                    canvas: slide.design.canvasSize,
                    scale: scale,
                    theme: theme
                )
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
        .onChange(of: store.selectedSlideID) { _, _ in
            editingElementID = nil
        }
    }

    private func elementHitArea(element: SlideElement, canvas: CanvasSize, scale: Double, theme: PandaTheme) -> some View {
        let isSelected = store.selectedElementID == element.id
        let isEditing = editingElementID == element.id && element.text != nil

        return ZStack(alignment: .topLeading) {
            if isEditing, let text = element.text {
                CanvasTextLayerEditor(
                    text: text,
                    scale: scale,
                    theme: theme,
                    textValue: Binding(
                        get: { store.selectedElement?.text?.text ?? text.text },
                        set: { value in
                            store.updateSelectedElement { element in
                                element.text?.text = value
                            }
                        }
                    ),
                    isEditing: Binding(
                        get: { editingElementID == element.id },
                        set: { active in
                            editingElementID = active ? element.id : nil
                        }
                    )
                )
            } else {
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .frame(width: element.frame.width * scale, height: element.frame.height * scale)
                    .overlay {
                        if isSelected {
                            Rectangle()
                                .stroke(theme.accent, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        }
                    }
                    .onTapGesture {
                        store.selectElement(element.id)
                    }
                    .onTapGesture(count: 2) {
                        if element.text != nil {
                            store.selectElement(element.id)
                            editingElementID = element.id
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                if dragStartFrame == nil {
                                    dragStartFrame = element.frame
                                    store.selectElement(element.id)
                                }

                                guard var frame = dragStartFrame?.offsetBy(
                                    dx: value.translation.width / scale,
                                    dy: value.translation.height / scale
                                ) else {
                                    return
                                }

                                applyCenterSnap(to: &frame, canvas: canvas)
                                store.updateSelectedElement { element in
                                    element.frame = frame
                                }
                            }
                            .onEnded { _ in
                                dragStartFrame = nil
                                showVerticalCenterGuide = false
                                showHorizontalCenterGuide = false
                            }
                    )
            }

            if isSelected {
                resizeHandle(element: element, canvas: canvas, scale: scale, theme: theme)
            }
        }
        .frame(width: element.frame.width * scale, height: element.frame.height * scale)
        .position(x: element.frame.midX * scale, y: element.frame.midY * scale)
    }

    private func emptyCanvasState(theme: PandaTheme) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "rectangle.on.rectangle.slash")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(theme.mutedText)
            Text("Blank project")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.primaryText)
            Text("Add a slide from the rundown to begin.")
                .font(.system(size: 12))
                .foregroundStyle(theme.mutedText)
        }
        .padding(18)
        .background(theme.panelSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(theme.border.opacity(0.7), lineWidth: 1)
        }
    }

    private func resizeHandle(element: SlideElement, canvas: CanvasSize, scale: Double, theme: PandaTheme) -> some View {
        Circle()
            .fill(theme.accent)
            .frame(width: 12, height: 12)
            .overlay(Circle().stroke(theme.appBackground, lineWidth: 1))
            .position(x: element.frame.width * scale, y: element.frame.height * scale)
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if resizeStartFrame == nil {
                            resizeStartFrame = element.frame
                            store.selectElement(element.id)
                        }

                        guard var frame = resizeStartFrame?.resizedBy(
                            dw: value.translation.width / scale,
                            dh: value.translation.height / scale
                        ) else {
                            return
                        }

                        frame.width = min(frame.width, canvas.width - frame.x)
                        frame.height = min(frame.height, canvas.height - frame.y)

                        store.updateSelectedElement { element in
                            element.frame = frame
                        }
                    }
                    .onEnded { _ in
                        resizeStartFrame = nil
                    }
            )
    }

    private func applyCenterSnap(to frame: inout CanvasFrame, canvas: CanvasSize) {
        let threshold = 18.0
        let canvasMidX = canvas.width / 2
        let canvasMidY = canvas.height / 2

        if abs(frame.midX - canvasMidX) < threshold {
            frame.x = canvasMidX - frame.width / 2
            showVerticalCenterGuide = true
        } else {
            showVerticalCenterGuide = false
        }

        if abs(frame.midY - canvasMidY) < threshold {
            frame.y = canvasMidY - frame.height / 2
            showHorizontalCenterGuide = true
        } else {
            showHorizontalCenterGuide = false
        }
    }

    private func fittedRect(container: CGSize, aspectRatio: Double) -> CGRect {
        guard container.width > 0, container.height > 0 else {
            return .zero
        }

        let available = CGSize(width: max(0, container.width - 48), height: max(0, container.height - 48))
        let containerRatio = available.width / available.height
        let width: Double
        let height: Double

        if containerRatio > aspectRatio {
            height = available.height
            width = height * aspectRatio
        } else {
            width = available.width
            height = width / aspectRatio
        }

        return CGRect(
            x: (container.width - width) / 2,
            y: (container.height - height) / 2,
            width: width,
            height: height
        )
    }
}

private struct CanvasTextLayerEditor: View {
    var text: TextElementProperties
    var scale: Double
    var theme: PandaTheme
    @Binding var textValue: String
    @Binding var isEditing: Bool
    @FocusState private var isFocused: Bool

    var body: some View {
        TextEditor(text: $textValue)
            .font(.custom(text.fontFamily, size: text.fontSize * scale).weight(text.weight.swiftUI))
            .foregroundStyle(text.textColor.swiftUIColor)
            .multilineTextAlignment(text.alignment.swiftUI)
            .lineSpacing(max(0, (text.lineHeight - 1) * text.fontSize * scale))
            .scrollContentBackground(.hidden)
            .padding(max(4, text.padding * scale * 0.55))
            .background((text.backgroundFill?.swiftUIColor ?? theme.inputBackground).opacity(text.backgroundFill == nil ? 0.92 : 1))
            .overlay {
                Rectangle()
                    .stroke(theme.accent, lineWidth: 2)
            }
            .focused($isFocused)
            .onAppear {
                isFocused = true
            }
            .onExitCommand {
                isEditing = false
            }
    }
}
