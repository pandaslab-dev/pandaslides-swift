import SwiftUI

struct PreferencesView: View {
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        VStack(alignment: .leading, spacing: 18) {
            Text("PandaSlides Settings")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.primaryText)

            VStack(alignment: .leading, spacing: 10) {
                Text("Appearance")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.secondaryText)
                    .textCase(.uppercase)

                Picker("Appearance", selection: Binding(
                    get: { AppAppearance(rawValue: appAppearanceRaw) ?? .system },
                    set: { appAppearanceRaw = $0.rawValue }
                )) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.title).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)

                Text("Stage window chrome follows this preference. Slide output keeps the slide design colors exactly.")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.mutedText)
            }
            .padding(12)
            .background(theme.panelSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(theme.border.opacity(0.7), lineWidth: 1)
            }

            Spacer()
        }
        .padding(20)
        .frame(width: 430, height: 230)
        .background(theme.panelBackground)
    }
}
