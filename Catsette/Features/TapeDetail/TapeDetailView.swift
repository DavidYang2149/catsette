import SwiftUI

struct TapeDetailView: View {
    let tape: MemoryTape
    @StateObject private var audio = AudioService()
    @State private var side = "A"
    private let files = LocalFileStore()

    var body: some View {
        ZStack {
            CatsetteColor.cream.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Picker("카세트 면", selection: $side) { Text("SIDE A · 목소리").tag("A"); Text("SIDE B · 라이너 노트").tag("B") }
                        .pickerStyle(.segmented)
                    CassetteView(title: tape.title, side: side, image: photo, progress: progress, isMoving: audio.isPlaying, seed: tape.cassetteSeed)
                    if side == "A" { sideA } else { sideB }
                }.padding(20)
            }
        }
        .navigationTitle(tape.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audio.stopPlayback() }
    }

    private var photo: UIImage? { UIImage(contentsOfFile: files.url(for: tape.photoFilename).path()) }
    private var progress: Double { audio.duration > 0 ? audio.currentTime / audio.duration : 0 }

    private var sideA: some View {
        VStack(spacing: 16) {
            Text("그날의 목소리").font(.title2.bold())
            Slider(value: Binding(get: { audio.currentTime }, set: { audio.seek(to: $0) }), in: 0...max(audio.duration, tape.duration, 1))
            HStack { Text(time(audio.currentTime)); Spacer(); Text(time(audio.duration > 0 ? audio.duration : tape.duration)) }.font(.system(.caption, design: .monospaced))
            Button { try? audio.play(url: files.url(for: tape.audioFilename)) } label: { Label(audio.isPlaying ? "일시 정지" : "목소리 재생", systemImage: audio.isPlaying ? "pause.fill" : "play.fill") }.buttonStyle(CatsetteButtonStyle())
        }
    }

    private var sideB: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(tape.summary).font(.title3.weight(.semibold))
            HStack { if let date = tape.approximateDate { Label(date, systemImage: "calendar") }; if let place = tape.place { Label(place, systemImage: "mappin") } }.font(.subheadline)
            Text(tape.tags.map { "#\($0)" }.joined(separator: "  ")).foregroundStyle(CatsetteColor.coral)
            Divider()
            Text("고양이가 궁금해한 것").font(.caption.bold())
            Text(tape.followUpQuestion).font(.headline)
            if let answer = tape.followUpAnswer { Text(answer).padding().frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 14)) }
            DisclosureGroup("목소리 전사 보기") { Text(tape.transcript).padding(.top, 8).textSelection(.enabled) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func time(_ value: TimeInterval) -> String { String(format: "%02d:%02d", Int(value) / 60, Int(value) % 60) }
}
