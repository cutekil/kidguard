import SwiftUI

struct ConfirmationView: View {
    let onConfirm: () -> Void
    let onDecline: () -> Void

    var body: some View {
        ZStack {
            // Soft gradient background
            LinearGradient(
                colors: [Color(hex: "#E8F4FD"), Color(hex: "#F0E8FD")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Hero icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [Color(hex: "#4A90D9"), Color(hex: "#9B59B6")],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 96, height: 96)
                        .shadow(color: .blue.opacity(0.3), radius: 16, y: 8)

                    Image(systemName: "eye.fill")
                        .font(.system(size: 42, weight: .medium))
                        .foregroundColor(.white)
                }
                .padding(.bottom, 20)

                // App name
                Text("KidGuard")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(Color(hex: "#2C3E50"))

                Text("Safe Watching for Ages 3–9")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Color(hex: "#7F8C8D"))
                    .padding(.bottom, 28)

                // Main question (verbatim as requested)
                Text("Are you sure you want to\nstream this Mac to another Mac?")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Color(hex: "#2C3E50"))
                    .padding(.bottom, 12)

                // Friendly explanation
                HStack(spacing: 8) {
                    Image(systemName: "shield.checkered")
                        .foregroundColor(Color(hex: "#27AE60"))
                    Text("Your parent will be able to see your\nscreen and camera to keep you safe 🛡️")
                        .font(.system(size: 13, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundColor(Color(hex: "#566573"))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)

                // Buttons
                HStack(spacing: 14) {
                    Button("No Thanks") { onDecline() }
                        .buttonStyle(KGSecondaryButton())

                    Button("Yes, connect! ✅") { onConfirm() }
                        .buttonStyle(KGPrimaryButton())
                }
            }
            .padding(.vertical, 40)
            .padding(.horizontal, 48)
        }
        .frame(width: 420)
    }
}

// MARK: - Button styles

struct KGPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 22)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(configuration.isPressed
                          ? Color(hex: "#2980B9")
                          : Color(hex: "#3498DB"))
                    .shadow(color: .blue.opacity(0.4), radius: configuration.isPressed ? 2 : 8, y: 3)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct KGSecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundColor(Color(hex: "#566573"))
            .padding(.horizontal, 22)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: "#ECF0F1"))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Hex color helper

extension Color {
    init(hex: String) {
        let h = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8)  & 0xFF) / 255
        let b = Double( rgb        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
