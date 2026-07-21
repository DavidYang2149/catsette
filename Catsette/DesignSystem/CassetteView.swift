import SwiftUI

struct CassetteView: View {
    var title: String
    var side: String = "A"
    var image: UIImage?
    var progress: Double = 0
    var isMoving = false
    var seed = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotation = 0.0

    private var accent: Color {
        [CatsetteColor.coral, CatsetteColor.mint, CatsetteColor.mustard][abs(seed) % 3]
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(CatsetteColor.tapeBeige)
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(CatsetteColor.ink.opacity(0.65), lineWidth: 2))
                .shadow(color: CatsetteColor.ink.opacity(0.18), radius: 8, y: 8)

            VStack(spacing: 12) {
                HStack {
                    Text("CATSETTE")
                        .font(.system(.caption, design: .monospaced, weight: .black))
                    Spacer()
                    Text("SIDE \(side)")
                        .font(.system(.caption2, design: .monospaced, weight: .bold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(accent, in: Capsule())
                }
                .foregroundStyle(CatsetteColor.ink)

                HStack(spacing: 12) {
                    cover
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title.isEmpty ? "제목 없는 기억" : title)
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .lineLimit(2)
                        Rectangle().fill(CatsetteColor.ink.opacity(0.28)).frame(height: 1)
                        Text("MEMORY TAPE  ·  60")
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                    }
                    .foregroundStyle(CatsetteColor.ink)
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 8))

                HStack(spacing: 26) {
                    reel(filled: 1 - progress)
                    Capsule().fill(CatsetteColor.ink.opacity(0.76)).frame(width: 54, height: 6)
                    reel(filled: progress)
                }
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(CatsetteColor.ink.opacity(0.12), in: Capsule())

                HStack {
                    screw; Spacer(); Text("HIGH FIDELITY MEMORY").font(.system(size: 8, design: .monospaced)); Spacer(); screw
                }
                .foregroundStyle(CatsetteColor.ink.opacity(0.75))
            }
            .padding(18)
        }
        .aspectRatio(1.52, contentMode: .fit)
        .onAppear { updateMotion() }
        .onChange(of: isMoving) { _, _ in updateMotion() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), 카세트 Side \(side)")
    }

    @ViewBuilder private var cover: some View {
        Group {
            if let image { Image(uiImage: image).resizable().scaledToFill() }
            else { ZStack { accent.opacity(0.45); Image(systemName: "photo").foregroundStyle(CatsetteColor.ink.opacity(0.55)) } }
        }
        .frame(width: 72, height: 55).clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func reel(filled: Double) -> some View {
        ZStack {
            Circle().fill(CatsetteColor.ink.opacity(0.82)).frame(width: 50, height: 50)
            Circle().fill(CatsetteColor.cream).frame(width: 31 + 8 * filled, height: 31 + 8 * filled)
            ForEach(0..<6) { index in
                Capsule().fill(CatsetteColor.ink).frame(width: 4, height: 14).offset(y: -10).rotationEffect(.degrees(Double(index) * 60))
            }
            Circle().fill(accent).frame(width: 9, height: 9)
        }
        .rotationEffect(.degrees(rotation))
    }

    private var screw: some View {
        ZStack { Circle().fill(CatsetteColor.ink.opacity(0.55)).frame(width: 10, height: 10); Rectangle().fill(CatsetteColor.cream).frame(width: 7, height: 1) }
    }

    private func updateMotion() {
        guard isMoving, !reduceMotion else { rotation = 0; return }
        withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) { rotation = 360 }
    }
}
