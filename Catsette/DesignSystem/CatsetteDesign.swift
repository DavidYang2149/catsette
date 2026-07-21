import SwiftUI

enum CatsetteColor {
    static let cream = Color(red: 244/255, green: 233/255, blue: 216/255)
    static let ink = Color(red: 37/255, green: 37/255, blue: 42/255)
    static let coral = Color(red: 233/255, green: 120/255, blue: 103/255)
    static let mint = Color(red: 131/255, green: 187/255, blue: 164/255)
    static let mustard = Color(red: 212/255, green: 163/255, blue: 62/255)
    static let tapeBeige = Color(red: 201/255, green: 182/255, blue: 143/255)
}

struct CatsetteButtonStyle: ButtonStyle {
    var color = CatsetteColor.coral
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: CatsetteColor.ink.opacity(configuration.isPressed ? 0 : 0.14), radius: 5, y: configuration.isPressed ? 1 : 5)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}
