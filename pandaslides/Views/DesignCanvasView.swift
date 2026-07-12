import AppKit
import SwiftUI

/// The editable slide canvas. Elements can be selected, dragged with
/// center snapping, resized from any corner, and text can be edited in
/// place with a double-click.
struct DesignCanvasView: View {
    @EnvironmentObject private var store: WorkspaceStore

    @State private var dragStartFrame: CanvasFrame?
    @State private var resizeStartFrame: CanvasFrame?
    @State private var showVerticalCenterGuide = false
    @State private var showHorizontalCenterGuide = false
    @State private var editingElementID: String?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            canvasArea
        }
        .background(Color(nsColor: .underPageBackgroundColor))
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            if let slide = store.selectedSlide {
                Text(slide.title.isEmpty ? "Untitled" : slide.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                if let section = store.flattenedSlides.first(where: { $0.slide.id == slide.id }) {
                    Text(section.serviceItemTitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                Text("No Slide")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("1920 \u{00D7} 1080")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.tertiary)

            Toggle(isOn: safeAreaBinding) {
                Image(systemName: "grid")
            }
            .toggleStyle(.button)
            .buttonStyle(.borderless)
            .controlSize(.small)
            .help("Show title-safe guides")
            .disabled(store.selectedSlide == nil)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.bar)
    }

    private var safeAreaBinding: Binding<Bool> {
        Binding(
            get: { store.selectedSlide?.design.safeAreaEnabled ?? false },
            set: { value in
                store.updateSelectedSlide { slide in
                    slide.design.safeAreaEnabled = value
                }
            }
        )
    }

    // MARK: - Canvas

    private var canvasArea: some View {
        GeometryReader { proxy in
            if let slide = store.selectedSlide {
                let canvasSize = slide.design.canvasSize
                let rect = CGRect.fitted(
                    container: proxy.size,
                    aspectRatio: canvasSize.width / canvasSize.height,
                    inset: 28
                )
                let scale = rect.width / canvasSize.width

                ZStack {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            endTextEditing()
                            store.selectElement(nil)
                        }

                    SlideRendererView(slide: slide, showSafeArea: true)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .shadow(color: .black.opacity(0.28), radius: 16, y: 8)

                    interactiveOverlay(slide: slide, rect: rect, scale: scale)
                }
            } else {
                emptyState
            }
        }
        .onChange(of: store.selectedSlideID) {
            endTextEditing()
        }
        .onChange(of: store.selectedElementID) { _, newValue in
            if editingElementID != nil && editingElementID != newValue {
                endTextEditing()
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Slide Selected", systemImage: "rectangle.on.rectangle.slash")
        } description: {
            Text("Choose a slide in the rundown, or add one to get started.")
        } actions: {
            Button("Add Slide") {
                store.addSlide()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Interaction overlay

    private func interactiveOverlay(slide: Slide, rect: CGRect, scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            if showVerticalCenterGuide {
                Rectangle()
                    .fill(Color.accentColor.opacity(0.75))
                    .frame(width: 1, height: rect.height)
                    .position(x: rect.width / 2, y: rect.height / 2)
            }

            if showHorizontalCenterGuide {
                Rectangle()
                    .fill(Color.accentColor.opacity(0.75))
                    .frame(width: rect.width, height: 1)
                    .position(x: rect.width / 2, y: rect.height / 2)
            }

            ForEach(slide.design.orderedElements.filter(\.visible)) { element in
                elementOverlay(element: element, canvas: slide.design.canvasSize, scale: scale)
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
        .clipped()
    }

    @ViewBuilder
    private func elementOverlay(element: SlideElement, canvas: CanvasSize, scale: Double) -> some View {
        let isSelected = store.selectedElementID == element.id
        let isEditing = editingElementID == element.id && element.text != nil

        ZStack(alignment: .topLeading) {
            if isEditing, let text = element.text {
                CanvasTextEditor(
                    elementID: element.id,
                    text: text,
                    scale: scale,
                    onEnd: endTextEditing
                )
            } else if !element.locked {
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        beginTextEditing(element)
                    }
                    .onTapGesture {
                        store.selectElement(element.id)
                    }
                    .gesture(dragGesture(element: element, canvas: canvas, scale: scale))
            }

            if isSelected && !isEditing {
                selectionChrome(element: element, canvas: canvas, scale: scale)
            }
        }
        .frame(width: element.frame.width * scale, height: element.frame.height * scale)
        .position(x: element.frame.midX * scale, y: element.frame.midY * scale)
    }

    private func selectionChrome(element: SlideElement, canvas: CanvasSize, scale: Double) -> some View {
        let width = element.frame.width * scale
        let height = element.frame.height * scale

        return ZStack(alignment: .topLeading) {
            Rectangle()
                .strokeBorder(
                    element.locked ? Color.secondary : Color.accentColor,
                    style: StrokeStyle(lineWidth: 1.5, dash: element.locked ? [4, 4] : [])
                )
                .frame(width: width, height: height)
                .allowsHitTesting(false)

            if element.locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(3)
                    .background(Color.secondary, in: Circle())
                    .offset(x: width - 8, y: -8)
            } else {
                ForEach(ResizeCorner.allCases, id: \.self) { corner in
                    resizeHandle(corner: corner, element: element, canvas: canvas, scale: scale)
                        .position(corner.position(width: width, height: height))
                }
            }
        }
    }

    private func resizeHandle(corner: ResizeCorner, element: SlideElement, canvas: CanvasSize, scale: Double) -> some View {
        Rectangle()
            .fill(Color.white)
            .frame(width: 8, height: 8)
            .overlay {
                Rectangle().strokeBorder(Color.accentColor, lineWidth: 1.5)
            }
            .contentShape(Rectangle().inset(by: -4))
            .onHover { hovering in
                if hovering {
                    corner.cursor.set()
                } else {
                    NSCursor.arrow.set()
                }
            }
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if resizeStartFrame == nil {
                            resizeStartFrame = element.frame
                        }
                        guard let start = resizeStartFrame else {
                            return
                        }
                        let frame = corner.resized(
                            start,
                            dx: value.translation.width / scale,
                            dy: value.translation.height / scale
                        )
                        store.updateElement(element.id, token: "element-frame-\(element.id)") { element in
                            element.frame = frame
                        }
                    }
                    .onEnded { _ in
                        resizeStartFrame = nil
                        store.endContinuousEdit()
                    }
            )
    }

    private func dragGesture(element: SlideElement, canvas: CanvasSize, scale: Double) -> some Gesture {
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
                store.updateElement(element.id, token: "element-frame-\(element.id)") { element in
                    element.frame = frame
                }
            }
            .onEnded { _ in
                dragStartFrame = nil
                showVerticalCenterGuide = false
                showHorizontalCenterGuide = false
                store.endContinuousEdit()
            }
    }

    private func applyCenterSnap(to frame: inout CanvasFrame, canvas: CanvasSize) {
        let threshold = 14.0

        if abs(frame.midX - canvas.width / 2) < threshold {
            frame.x = canvas.width / 2 - frame.width / 2
            showVerticalCenterGuide = true
        } else {
            showVerticalCenterGuide = false
        }

        if abs(frame.midY - canvas.height / 2) < threshold {
            frame.y = canvas.height / 2 - frame.height / 2
            showHorizontalCenterGuide = true
        } else {
            showHorizontalCenterGuide = false
        }
    }

    private func beginTextEditing(_ element: SlideElement) {
        guard element.text != nil else {
            return
        }
        store.selectElement(element.id)
        editingElementID = element.id
    }

    private func endTextEditing() {
        guard editingElementID != nil else {
            return
        }
        editingElementID = nil
        store.endContinuousEdit()
    }
}

/// A corner of the selection rectangle that can be dragged to resize.
private enum ResizeCorner: CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    var isLeft: Bool { self == .topLeft || self == .bottomLeft }
    var isTop: Bool { self == .topLeft || self == .topRight }

    func position(width: Double, height: Double) -> CGPoint {
        CGPoint(x: isLeft ? 0 : width, y: isTop ? 0 : height)
    }

    var cursor: NSCursor {
        switch self {
        case .topLeft: .frameResize(position: .topLeft, directions: .all)
        case .topRight: .frameResize(position: .topRight, directions: .all)
        case .bottomLeft: .frameResize(position: .bottomLeft, directions: .all)
        case .bottomRight: .frameResize(position: .bottomRight, directions: .all)
        }
    }

    /// Resizes `start` by a drag translation, keeping the opposite corner fixed.
    func resized(_ start: CanvasFrame, dx: Double, dy: Double) -> CanvasFrame {
        let anchorX = isLeft ? start.x + start.width : start.x
        let anchorY = isTop ? start.y + start.height : start.y
        let movingX = (isLeft ? start.x : start.x + start.width) + dx
        let movingY = (isTop ? start.y : start.y + start.height) + dy

        var width = abs(anchorX - movingX)
        var height = abs(anchorY - movingY)
        width = max(width, CanvasFrame.minWidth)
        height = max(height, CanvasFrame.minHeight)

        let towardLeft = movingX < anchorX
        let towardTop = movingY < anchorY

        return CanvasFrame(
            x: towardLeft ? anchorX - width : anchorX,
            y: towardTop ? anchorY - height : anchorY,
            width: width,
            height: height
        )
    }
}

/// In-place text editor matching the rendered element's typography.
private struct CanvasTextEditor: View {
    @EnvironmentObject private var store: WorkspaceStore
    var elementID: String
    var text: TextElementProperties
    var scale: Double
    var onEnd: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        TextEditor(text: Binding(
            get: { store.selectedSlide?.design.elements.first(where: { $0.id == elementID })?.text?.text ?? text.text },
            set: { value in
                store.updateElement(elementID, token: "element-text-\(elementID)") { element in
                    element.text?.text = value
                }
            }
        ))
        .font(.custom(text.fontFamily, size: text.fontSize * scale).weight(text.weight.swiftUI))
        .foregroundStyle(text.textColor.swiftUIColor)
        .multilineTextAlignment(text.alignment.swiftUI)
        .lineSpacing(max(0, (text.lineHeight - 1) * text.fontSize * scale))
        .scrollContentBackground(.hidden)
        .scrollDisabled(true)
        .padding(max(4, text.padding * scale * 0.55))
        .background(Color.black.opacity(0.55))
        .overlay {
            Rectangle().strokeBorder(Color.accentColor, lineWidth: 1.5)
        }
        .focused($isFocused)
        .onAppear {
            isFocused = true
        }
        .onExitCommand {
            onEnd()
        }
        .onChange(of: isFocused) { _, focused in
            if !focused {
                onEnd()
            }
        }
    }
}
