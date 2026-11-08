import SwiftUI

/// The navy 56 pt capsule used for Start trip and Start sailing.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.navy.opacity(configuration.isPressed ? 0.85 : 1), in: Capsule())
            .shadow(color: Color.navy.opacity(0.25), radius: 12, y: 6)
    }
}

extension View {
    /// Pins content to the bottom edge: a scroll-edge bar on iOS 26, a material bar before.
    @ViewBuilder
    func pinnedBottomBar(@ViewBuilder _ content: () -> some View) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .bottom) {
                content()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        } else {
            safeAreaInset(edge: .bottom) {
                content()
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                    .background(.bar)
            }
        }
    }
}

/// A small rounded square with a white symbol, used as a row icon.
struct IconTile: View {
    let systemImage: String
    let color: Color

    var body: some View {
        Image(systemName: systemImage)
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityHidden(true)
    }
}
