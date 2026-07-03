import SwiftUI

struct InspectorView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme

    private let fontFamilies = ["Avenir Next", "Helvetica Neue", "SF Pro Display", "Georgia", "Menlo"]

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        VStack(spacing: 0) {
            HStack {
                Text("Inspector")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.primaryText)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(theme.panelHeaderBackground)
            .overlay(alignment: .bottom) {
                Rectangle().fill(theme.separator).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    slideSection(theme: theme)
                    backgroundSection(theme: theme)
                    LayerListView()
                    layerSection(theme: theme)
                }
                .padding(14)
            }
            .background(theme.panelBackground)
        }
    }

    private func slideSection(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            inspectorHeader("Slide")

            TextField("Title", text: Binding(
                get: { store.selectedSlide?.title ?? "" },
                set: { newValue in
                    store.updateSelectedSlide { slide in
                        slide.title = newValue
                        if let titleIndex = slide.design.elements.firstIndex(where: { $0.name.lowercased().contains("title") && $0.text != nil }) {
                            slide.design.elements[titleIndex].text?.text = newValue
                        }
                    }
                }
            ))

            TextEditor(text: Binding(
                get: { store.selectedSlide?.body ?? "" },
                set: { newValue in
                    store.updateSelectedSlide { slide in
                        slide.body = newValue
                        if let textIndex = slide.design.elements.firstIndex(where: { $0.kind == .songLyricText || $0.kind == .scriptureText || $0.name.lowercased().contains("body") }) {
                            slide.design.elements[textIndex].text?.text = newValue
                        }
                    }
                }
            ))
            .frame(minHeight: 72)
            .scrollContentBackground(.hidden)
            .background(theme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            Picker("Template", selection: Binding(
                get: { store.selectedSlide?.design.themeId ?? "centerLyric" },
                set: { store.applyTemplateToSelectedSlide($0) }
            )) {
                ForEach(ProjectTemplates.templates) { template in
                    Text(template.name).tag(template.id)
                }
            }
        }
        .textFieldStyle(.roundedBorder)
        .inspectorBlock(theme: theme)
    }

    private func backgroundSection(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            inspectorHeader("Background")

            Picker("Type", selection: Binding(
                get: { store.selectedSlide?.design.background.kind ?? .solid },
                set: { kind in
                    store.updateSelectedSlide { slide in
                        slide.design.background.kind = kind
                        if kind == .gradient, slide.design.background.gradient == nil {
                            slide.design.background.gradient = GradientBackground(startColor: .darkCanvas, endColor: .charcoal, direction: .diagonal)
                        }
                    }
                }
            )) {
                ForEach(SlideBackgroundKind.allCases) { kind in
                    Text(kind.rawValue.capitalized).tag(kind)
                }
            }

            ColorPicker("Solid", selection: Binding(
                get: { store.selectedSlide?.design.background.solidColor.swiftUIColor ?? .black },
                set: { color in
                    store.updateSelectedSlide { slide in
                        slide.design.background.solidColor = RGBAColor(color: color)
                        if slide.design.background.kind == .solid {
                            slide.design.background.gradient = nil
                        }
                    }
                }
            ))

            if store.selectedSlide?.design.background.kind == .gradient {
                ColorPicker("Start", selection: Binding(
                    get: { store.selectedSlide?.design.background.gradient?.startColor.swiftUIColor ?? .black },
                    set: { color in
                        store.updateSelectedSlide { slide in
                            if slide.design.background.gradient == nil {
                                slide.design.background.gradient = GradientBackground(startColor: .darkCanvas, endColor: .charcoal, direction: .diagonal)
                            }
                            slide.design.background.gradient?.startColor = RGBAColor(color: color)
                        }
                    }
                ))

                ColorPicker("End", selection: Binding(
                    get: { store.selectedSlide?.design.background.gradient?.endColor.swiftUIColor ?? .black },
                    set: { color in
                        store.updateSelectedSlide { slide in
                            if slide.design.background.gradient == nil {
                                slide.design.background.gradient = GradientBackground(startColor: .darkCanvas, endColor: .charcoal, direction: .diagonal)
                            }
                            slide.design.background.gradient?.endColor = RGBAColor(color: color)
                        }
                    }
                ))

                Picker("Direction", selection: Binding(
                    get: { store.selectedSlide?.design.background.gradient?.direction ?? .diagonal },
                    set: { direction in
                        store.updateSelectedSlide { slide in
                            if slide.design.background.gradient == nil {
                                slide.design.background.gradient = GradientBackground(startColor: .darkCanvas, endColor: .charcoal, direction: direction)
                            }
                            slide.design.background.gradient?.direction = direction
                        }
                    }
                )) {
                    ForEach(GradientDirection.allCases) { direction in
                        Text(direction.title).tag(direction)
                    }
                }
            }

            HStack {
                Text("Dim")
                Slider(value: Binding(
                    get: { store.selectedSlide?.design.background.dimAmount ?? 0 },
                    set: { value in
                        store.updateSelectedSlide { slide in
                            slide.design.background.dimAmount = value
                        }
                    }
                ), in: 0...0.8)
            }

            Button {
                store.setBackgroundImageWithPanel()
            } label: {
                Label("Choose Background Image", systemImage: "photo.on.rectangle")
            }
        }
        .inspectorBlock(theme: theme)
    }

    private func layerSection(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            inspectorHeader("Selected Layer")

            if let element = store.selectedElement {
                TextField("Name", text: Binding(
                    get: { element.name },
                    set: { value in
                        store.updateSelectedElement { element in
                            element.name = value
                        }
                    }
                ))

                frameControls(element: element)

                HStack {
                    Text("Opacity")
                    Slider(value: Binding(
                        get: { element.opacity },
                        set: { value in
                            store.updateSelectedElement { element in
                                element.opacity = value
                            }
                        }
                    ), in: 0...1)
                }

                Toggle("Visible", isOn: Binding(
                    get: { element.visible },
                    set: { value in
                        store.updateSelectedElement { element in
                            element.visible = value
                        }
                    }
                ))

                Toggle("Locked", isOn: Binding(
                    get: { element.locked },
                    set: { value in
                        store.updateSelectedElement { element in
                            element.locked = value
                        }
                    }
                ))

                if let text = element.text {
                    textControls(text: text, theme: theme)
                }

                if let shape = element.shape {
                    shapeControls(shape: shape)
                }
            } else {
                Text("Select a layer on the canvas or in the layer list.")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.mutedText)
            }
        }
        .textFieldStyle(.roundedBorder)
        .inspectorBlock(theme: theme)
    }

    private func frameControls(element: SlideElement) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                numericField("X", value: Binding(
                    get: { element.frame.x },
                    set: { value in store.updateSelectedElement { $0.frame.x = value } }
                ))
                numericField("Y", value: Binding(
                    get: { element.frame.y },
                    set: { value in store.updateSelectedElement { $0.frame.y = value } }
                ))
            }
            GridRow {
                numericField("W", value: Binding(
                    get: { element.frame.width },
                    set: { value in store.updateSelectedElement { $0.frame.width = max(80, value) } }
                ))
                numericField("H", value: Binding(
                    get: { element.frame.height },
                    set: { value in store.updateSelectedElement { $0.frame.height = max(48, value) } }
                ))
            }
        }
    }

    private func textControls(text: TextElementProperties, theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            TextEditor(text: Binding(
                get: { text.text },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.text = value
                    }
                }
            ))
            .frame(minHeight: 92)
            .scrollContentBackground(.hidden)
            .background(theme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            Picker("Font", selection: Binding(
                get: { text.fontFamily },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.fontFamily = value
                    }
                }
            )) {
                ForEach(fontFamilies, id: \.self) { family in
                    Text(family).tag(family)
                }
            }

            Stepper(value: Binding(
                get: { text.fontSize },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.fontSize = value
                    }
                }
            ), in: 12...180, step: 2) {
                Text("Size \(Int(text.fontSize))")
            }

            Picker("Weight", selection: Binding(
                get: { text.weight },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.weight = value
                    }
                }
            )) {
                ForEach(TextFontWeight.allCases) { weight in
                    Text(weight.title).tag(weight)
                }
            }

            ColorPicker("Text Color", selection: Binding(
                get: { text.textColor.swiftUIColor },
                set: { color in
                    store.updateSelectedElement { element in
                        element.text?.textColor = RGBAColor(color: color)
                    }
                }
            ))

            HStack(spacing: 6) {
                alignmentButton(.left, icon: "text.alignleft", current: text.alignment, theme: theme)
                alignmentButton(.center, icon: "text.aligncenter", current: text.alignment, theme: theme)
                alignmentButton(.right, icon: "text.alignright", current: text.alignment, theme: theme)
            }

            HStack {
                Text("Line")
                Slider(value: Binding(
                    get: { text.lineHeight },
                    set: { value in
                        store.updateSelectedElement { element in
                            element.text?.lineHeight = value
                        }
                    }
                ), in: 0.85...1.8)
            }

            HStack {
                Text("Tracking")
                Slider(value: Binding(
                    get: { text.characterSpacing },
                    set: { value in
                        store.updateSelectedElement { element in
                            element.text?.characterSpacing = value
                        }
                    }
                ), in: -3...12)
            }

            Toggle("Uppercase", isOn: Binding(
                get: { text.uppercase },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.uppercase = value
                    }
                }
            ))

            Toggle("Shadow", isOn: Binding(
                get: { text.shadow != nil },
                set: { value in
                    store.updateSelectedElement { element in
                        element.text?.shadow = value ? .soft : nil
                    }
                }
            ))
        }
    }

    private func shapeControls(shape: ShapeProperties) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Shape", selection: Binding(
                get: { shape.kind },
                set: { value in
                    store.updateSelectedElement { element in
                        element.shape?.kind = value
                    }
                }
            )) {
                ForEach(ShapeKind.allCases) { kind in
                    Text(kind.rawValue.capitalized).tag(kind)
                }
            }

            ColorPicker("Fill", selection: Binding(
                get: { shape.fill.swiftUIColor },
                set: { color in
                    store.updateSelectedElement { element in
                        element.shape?.fill = RGBAColor(color: color)
                    }
                }
            ))

            Stepper(value: Binding(
                get: { shape.cornerRadius },
                set: { value in
                    store.updateSelectedElement { element in
                        element.shape?.cornerRadius = value
                    }
                }
            ), in: 0...80, step: 2) {
                Text("Radius \(Int(shape.cornerRadius))")
            }
        }
    }

    private func alignmentButton(_ alignment: TextAlignmentValue, icon: String, current: TextAlignmentValue, theme: PandaTheme) -> some View {
        Button {
            store.updateSelectedElement { element in
                element.text?.alignment = alignment
            }
        } label: {
            Image(systemName: icon)
                .frame(width: 28, height: 22)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .background(current == alignment ? theme.accent.opacity(0.22) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private func numericField(_ label: String, value: Binding<Double>) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 14, alignment: .leading)
            TextField(label, value: value, format: .number.precision(.fractionLength(0)))
                .frame(width: 82)
        }
    }

    private func inspectorHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.secondary)
    }
}

private extension View {
    func inspectorBlock(theme: PandaTheme) -> some View {
        self
            .padding(10)
            .background(theme.panelSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(theme.border.opacity(0.7), lineWidth: 1)
            }
    }
}
