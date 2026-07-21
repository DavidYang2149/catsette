import SwiftUI

struct CatMascotView: View {
    var state: CatMascotState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathing = false
    @State private var blinking = false

    var body: some View {
        VStack(spacing: 6) {
            if state == .thinking {
                HStack(spacing: 5) {
                    ForEach(0..<3) { i in Circle().fill(CatsetteColor.mustard).frame(width: CGFloat(5 + i * 2), height: CGFloat(5 + i * 2)) }
                }.offset(x: 38)
            }
            ZStack {
                tail
                bodyShape
                face
                if state == .foundQuestion { Image(systemName: "sparkles").foregroundStyle(CatsetteColor.mustard).offset(x: 48, y: -45) }
                if state == .error { Image(systemName: "scribble.variable").foregroundStyle(CatsetteColor.coral).offset(x: 48, y: -42) }
            }
            .frame(width: 138, height: 112)
            .scaleEffect(breathing ? 1.025 : 0.985, anchor: .bottom)
            .rotationEffect(.degrees(state == .listening ? -3 : state == .thinking ? 3 : 0))
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { breathing = true }
            withAnimation(.linear(duration: 0.12).delay(2).repeatForever(autoreverses: true)) { blinking = true }
        }
        .accessibilityHidden(true)
    }

    private var bodyShape: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 35).fill(CatsetteColor.mint).frame(width: 102, height: 83).offset(y: 14)
            CatEar().fill(CatsetteColor.mint).frame(width: 39, height: 38).offset(x: -33, y: -36)
            CatEar().fill(CatsetteColor.mint).frame(width: 39, height: 38).scaleEffect(x: -1).offset(x: 33, y: -36)
            Circle().fill(CatsetteColor.mint).frame(width: 92, height: 78).offset(y: -10)
        }
    }

    private var face: some View {
        VStack(spacing: 9) {
            HStack(spacing: 29) {
                Group {
                    if state == .sleeping { Text("⌒").font(.headline) }
                    else { Capsule().fill(CatsetteColor.ink).frame(width: 8, height: blinking ? 2 : 12) }
                }
                Group {
                    if state == .sleeping { Text("⌒").font(.headline) }
                    else { Capsule().fill(CatsetteColor.ink).frame(width: 8, height: blinking ? 2 : 12) }
                }
            }
            HStack(spacing: 4) {
                Path { path in path.move(to: .zero); path.addQuadCurve(to: CGPoint(x: 12, y: 0), control: CGPoint(x: 6, y: 8)) }.stroke(CatsetteColor.ink, lineWidth: 2).frame(width: 12, height: 6)
                Circle().fill(CatsetteColor.coral).frame(width: 6, height: 5)
                Path { path in path.move(to: .zero); path.addQuadCurve(to: CGPoint(x: 12, y: 0), control: CGPoint(x: 6, y: 8)) }.stroke(CatsetteColor.ink, lineWidth: 2).frame(width: 12, height: 6)
            }
        }
        .offset(y: -9)
    }

    private var tail: some View {
        Capsule().trim(from: 0.05, to: 0.78).stroke(CatsetteColor.mint, style: StrokeStyle(lineWidth: 18, lineCap: .round)).frame(width: 85, height: 65).rotationEffect(.degrees(-25)).offset(x: 52, y: 34)
    }
}

struct CatEar: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: 0, y: rect.maxY)); p.addLine(to: CGPoint(x: rect.midX, y: 0)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)); p.closeSubpath() }
    }
}
