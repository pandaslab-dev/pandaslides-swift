import SwiftUI

/// Right-hand inspector: slide, background, layer stack, and properties
/// for the selected layer.
struct InspectorView: View {
    @EnvironmentObject private var store: WorkspaceStore

    var body: some View {
        Form {
            if store.selectedSlide != nil {
                slideSection
                backgroundSection
                LayerListSection()
                layerSections
            } else {
                Section {
                    Text("Select a slide to edit its design.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Slide

    private var slideSection: some View {
        Section("Slide") {
            TextField("Title", text: Binding(
                get: { store.selectedSlide?.title ?? "" },
                set: { store.renameSelectedSlide($0) }
            ))
            .onSubmit {
                store.endContinuousEdit()
            }

            Picker("Template", selection: Binding(
                get: { store.selectedSlide?.design.themeId ?? "" },
                set: { store.applyTemplateToSelectedSlide($0) }
            )) {
                if currentTemplateID.isEmpty {
                    Text("Custom").tag("")
                }
                ForEach(ProjectTemplates.templates) { template in
                    Text(template.name).tag(template.id)
                }
            }
        }
    }

    private var currentTemplateID: String {
        store.selectedSlide?.design.themeId ?? ""
    }

    // MARK: - Background

    private var backgroundSection: some View {
        Section("Background") {
            Picker("Style", selection: Binding(
                get: { store.selectedSlide?.design.background.kind ?? .solid },
                set: { kind in
                    store.updateSelectedSlide { slide in
                        slide.design.background.kind = kind
                        if kind == .gradient, slide.design.background.gradient == nil {
                            slide.design.background.gradient = GradientBackground(
                                startColor: .darkCanvas,
                                endColor: .charcoal,
                                direction: .diagonal
                            )
                        }
                    }
                }
            )) {
                ForEach(SlideBackgroundKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }

            switch store.selectedSlide?.design.background.kind {
            case .solid:
                ColorPicker("Color", selection: backgroundColorBinding(
                    get: { $0.solidColor },
                    set: { $0.solidColor = $1 }
                ))

            case .gradient:
                ColorPicker("Start", selection: backgroundColorBinding(
                    get: { $0.gradient?.startColor ?? .darkCanvas },
                    set: { $0.gradient?.startColor = $1 }
                ))
                ColorPicker("End", selection: backgroundColorBinding(
                    get: { $0.gradient?.endColor ?? .charcoal },
                    set: { $0.gradient?.endColor = $1 }
                ))
                Picker("Direction", selection: Binding(
                    get: { store.selectedSlide?.design.background.gradient?.direction ?? .diagonal },
                    set: { direction in
                        store.updateSelectedSlide { slide in
                            slide.design.background.gradient?.direction = direction
                        }
                    }
                )) {
                    ForEach(GradientDirection.allCases) { direction in
                        Text(direction.title).tag(direction)
                    }
                }

            case .image:
                LabeledContent("Image") {
                    Button(store.selectedSlide?.design.background.image == nil ? "Choose\u{2026}" : "Replace\u{2026}") {
                        store.setBackgroundImageWithPanel()
                    }
                }
                sliderRow(
                    "Blur",
                    value: backgroundValueBinding(token: "background-blur", get: \.blurAmount, set: { $0.blurAmount = $1 }),
                    in: 0...40,
                    format: .number.precision(.fractionLength(0))
                )

            default:
                EmptyView()
            }

            sliderRow(
                "Dim",
                value: backgroundValueBinding(token: "background-dim", get: \.dimAmount, set: { $0.dimAmount = $1 }),
                in: 0...0.8,
                format: .percent.precision(.fractionLength(0))
            )
        }
    }

    private func backgroundColorBinding(
        get: @escaping (SlideBackground) -> RGBAColor,
        set: @escaping (inout SlideBackground, RGBAColor) -> Void
    ) -> Binding<Color> {
        Binding(
            get: {
                guard let background = store.selectedSlide?.design.background else {
                    return .black
                }
                return get(background).swiftUIColor
            },
            set: { color in
                store.updateSelectedSlide(token: "background-color") { slide in
                    set(&slide.design.background, RGBAColor(color: color))
                }
            }
        )
    }

    private func backgroundValueBinding(
        token: String,
        get: @escaping (SlideBackground) -> Double,
        set: @escaping (inout SlideBackground, Double) -> Void
    ) -> Binding<Double> {
        Binding(
            get: { get(store.selectedSlide?.design.background ?? .minimalDark) },
            set: { value in
                store.updateSelectedSlide(token: token) { slide in
                    set(&slide.design.background, value)
                }
            }
        )
    }

    // MARK: - Selected layer

    @ViewBuilder
    private var layerSections: some View {
        if let element = store.selectedElement {
            arrangeSection(element: element)

            if let text = element.text {
                textSection(element: element, text: text)
            }

            if let shape = element.shape {
                shapeSection(element: element, shape: shape)
            }

            if let lowerThird = element.lowerThird {
                lowerThirdSection(element: element, lowerThird: lowerThird)
            }

            if element.kind == .image {
                imageSection(element: element)
            }
        }
    }

    private func arrangeSection(element: SlideElement) -> some View {
        Section("Layer") {
            TextField("Name", text: elementBinding(element: element, 
                token: "element-name-\(element.id)",
                get: { $0.name },
                set: { $0.name = $1 }
            ))
            .onSubmit {
                store.endContinuousEdit()
            }

            LabeledContent("Position") {
                HStack(spacing: 6) {
                    numericField("X", value: frameBinding(\.x, element: element))
                    numericField("Y", value: frameBinding(\.y, element: element))
                }
            }

            LabeledContent("Size") {
                HStack(spacing: 6) {
                    numericField("W", value: frameBinding(\.width, element: element, minimum: CanvasFrame.minWidth))
                    numericField("H", value: frameBinding(\.height, element: element, minimum: CanvasFrame.minHeight))
                }
            }

            sliderRow(
                "Opacity",
                value: elementBinding(element: element, token: "element-opacity-\(element.id)", get: { $0.opacity }, set: { $0.opacity = $1 }),
                in: 0...1,
                format: .percent.precision(.fractionLength(0))
            )

            Toggle("Visible", isOn: elementBinding(element: element, get: { $0.visible }, set: { $0.visible = $1 }))
            Toggle("Locked", isOn: elementBinding(element: element, get: { $0.locked }, set: { $0.locked = $1 }))
        }
    }

    private func textSection(element: SlideElement, text: TextElementProperties) -> some View {
        Section("Text") {
            TextEditor(text: elementBinding(element: element, 
                token: "element-text-\(element.id)",
                get: { $0.text?.text ?? "" },
                set: { $0.text?.text = $1 }
            ))
            .font(.system(size: 12.5))
            .frame(minHeight: 64, maxHeight: 120)
            .scrollContentBackground(.hidden)
            .padding(4)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
            .overlay {
                RoundedRectangle(cornerRadius: 6).strokeBorder(.separator)
            }

            Picker("Font", selection: elementBinding(element: element, 
                get: { $0.text?.fontFamily ?? "" },
                set: { $0.text?.fontFamily = $1 }
            )) {
                ForEach(fontFamilies(including: text.fontFamily), id: \.self) { family in
                    Text(family).tag(family)
                }
            }

            LabeledContent("Size") {
                HStack(spacing: 6) {
                    numericField("Size", value: elementBinding(element: element, 
                        token: "element-fontsize-\(element.id)",
                        get: { $0.text?.fontSize ?? 12 },
                        set: { $0.text?.fontSize = max(8, $1) }
                    ))
                    Stepper(
                        "",
                        value: elementBinding(element: element, 
                            token: "element-fontsize-\(element.id)",
                            get: { $0.text?.fontSize ?? 12 },
                            set: { $0.text?.fontSize = max(8, $1) }
                        ),
                        in: 8...300,
                        step: 2
                    )
                    .labelsHidden()
                }
            }

            Picker("Weight", selection: elementBinding(element: element, 
                get: { $0.text?.weight ?? .regular },
                set: { $0.text?.weight = $1 }
            )) {
                ForEach(TextFontWeight.allCases) { weight in
                    Text(weight.title).tag(weight)
                }
            }

            ColorPicker("Color", selection: elementBinding(element: element, 
                token: "element-textcolor-\(element.id)",
                get: { $0.text?.textColor.swiftUIColor ?? .white },
                set: { $0.text?.textColor = RGBAColor(color: $1) }
            ))

            Picker("Alignment", selection: elementBinding(element: element, 
                get: { $0.text?.alignment ?? .center },
                set: { $0.text?.alignment = $1 }
            )) {
                ForEach(TextAlignmentValue.allCases) { alignment in
                    Image(systemName: alignment.iconName).tag(alignment)
                }
            }
            .pickerStyle(.segmented)

            sliderRow(
                "Line",
                value: elementBinding(element: element, 
                    token: "element-lineheight-\(element.id)",
                    get: { $0.text?.lineHeight ?? 1 },
                    set: { $0.text?.lineHeight = $1 }
                ),
                in: 0.85...1.8,
                format: .number.precision(.fractionLength(2))
            )

            sliderRow(
                "Tracking",
                value: elementBinding(element: element, 
                    token: "element-tracking-\(element.id)",
                    get: { $0.text?.characterSpacing ?? 0 },
                    set: { $0.text?.characterSpacing = $1 }
                ),
                in: -3...12,
                format: .number.precision(.fractionLength(1))
            )

            Toggle("Uppercase", isOn: elementBinding(element: element, 
                get: { $0.text?.uppercase ?? false },
                set: { $0.text?.uppercase = $1 }
            ))

            Toggle("Shadow", isOn: elementBinding(element: element, 
                get: { $0.text?.shadow != nil },
                set: { $0.text?.shadow = $1 ? .soft : nil }
            ))
        }
    }

    private func shapeSection(element: SlideElement, shape: ShapeProperties) -> some View {
        Section("Shape") {
            Picker("Kind", selection: elementBinding(element: element, 
                get: { $0.shape?.kind ?? .rectangle },
                set: { $0.shape?.kind = $1 }
            )) {
                ForEach(ShapeKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }

            ColorPicker("Fill", selection: elementBinding(element: element, 
                token: "element-fill-\(element.id)",
                get: { $0.shape?.fill.swiftUIColor ?? .black },
                set: { $0.shape?.fill = RGBAColor(color: $1) }
            ))

            sliderRow(
                "Radius",
                value: elementBinding(element: element, 
                    token: "element-radius-\(element.id)",
                    get: { $0.shape?.cornerRadius ?? 0 },
                    set: { $0.shape?.cornerRadius = $1 }
                ),
                in: 0...120,
                format: .number.precision(.fractionLength(0))
            )
        }
    }

    private func lowerThirdSection(element: SlideElement, lowerThird: LowerThirdProperties) -> some View {
        Section("Lower Third") {
            TextField("Title", text: elementBinding(element: element, 
                token: "element-lt-title-\(element.id)",
                get: { $0.lowerThird?.title ?? "" },
                set: { $0.lowerThird?.title = $1 }
            ))
            TextField("Subtitle", text: elementBinding(element: element, 
                token: "element-lt-subtitle-\(element.id)",
                get: { $0.lowerThird?.subtitle ?? "" },
                set: { $0.lowerThird?.subtitle = $1 }
            ))
            ColorPicker("Fill", selection: elementBinding(element: element, 
                token: "element-lt-fill-\(element.id)",
                get: { $0.lowerThird?.fill.swiftUIColor ?? .black },
                set: { $0.lowerThird?.fill = RGBAColor(color: $1) }
            ))
            ColorPicker("Accent", selection: elementBinding(element: element, 
                token: "element-lt-accent-\(element.id)",
                get: { $0.lowerThird?.accent.swiftUIColor ?? .orange },
                set: { $0.lowerThird?.accent = RGBAColor(color: $1) }
            ))
        }
    }

    private func imageSection(element: SlideElement) -> some View {
        Section("Image") {
            LabeledContent(element.image?.name ?? "No image") {
                Button("Replace\u{2026}") {
                    replaceImage(for: element)
                }
            }
        }
    }

    private func replaceImage(for element: SlideElement) {
        let panel = NSOpenPanel.pandaImageOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        do {
            let media = try ProjectFileService.media(from: url)
            store.updateElement(element.id) { element in
                element.image = media
                element.name = media.name
            }
        } catch {
            store.errorMessage = error.localizedDescription
        }
    }

    // MARK: - Binding helpers

    private func elementBinding<Value>(
        element: SlideElement,
        token: String? = nil,
        get: @escaping (SlideElement) -> Value,
        set: @escaping (inout SlideElement, Value) -> Void
    ) -> Binding<Value> where Value: Equatable {
        Binding(
            // Falls back to the captured element if selection clears mid-update.
            get: { get(store.selectedElement ?? element) },
            set: { value in
                store.updateElement(element.id, token: token) { element in
                    set(&element, value)
                }
            }
        )
    }

    private func frameBinding(
        _ keyPath: WritableKeyPath<CanvasFrame, Double>,
        element: SlideElement,
        minimum: Double = -10_000
    ) -> Binding<Double> {
        Binding(
            get: { store.selectedElement?.frame[keyPath: keyPath] ?? 0 },
            set: { value in
                store.updateElement(element.id, token: "element-frame-\(element.id)") { element in
                    element.frame[keyPath: keyPath] = max(minimum, value)
                }
            }
        )
    }

    private func numericField(_ label: String, value: Binding<Double>) -> some View {
        TextField(label, value: value, format: .number.precision(.fractionLength(0)))
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .frame(width: 58)
            .onSubmit {
                store.endContinuousEdit()
            }
    }

    private func sliderRow<F: FormatStyle>(
        _ label: String,
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        format: F
    ) -> some View where F.FormatInput == Double, F.FormatOutput == String {
        LabeledContent(label) {
            HStack(spacing: 8) {
                Slider(value: value, in: range) { editing in
                    if !editing {
                        store.endContinuousEdit()
                    }
                }
                Text(format.format(value.wrappedValue))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 38, alignment: .trailing)
            }
        }
    }

    private func fontFamilies(including current: String) -> [String] {
        var families = ["Avenir Next", "Helvetica Neue", "SF Pro Display", "Georgia", "Palatino", "Futura", "Menlo"]
        if !current.isEmpty && !families.contains(current) {
            families.insert(current, at: 0)
        }
        return families
    }
}
