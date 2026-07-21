import PhotosUI
import SwiftData
import SwiftUI

struct CreateTapeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @StateObject private var store = CreateTapeStore()

    var body: some View {
        NavigationStack {
            ZStack {
                CatsetteColor.cream.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        stepHeader
                        CatMascotView(state: store.mascotState)
                        content
                    }.padding(20)
                }
            }
            .navigationTitle("새 기억 테이프")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("닫기") { store.cleanup(); dismiss() } } }
        }
        .interactiveDismissDisabled(store.audio.isRecording || store.phase == .processing || store.phase == .saving)
        .onChange(of: store.selectedItem) { _, _ in Task { await store.loadPhoto() } }
    }

    private var stepHeader: some View {
        HStack(spacing: 7) {
            ForEach(0..<4) { index in Capsule().fill(index <= step ? CatsetteColor.coral : CatsetteColor.tapeBeige.opacity(0.5)).frame(height: 6) }
        }.accessibilityLabel("4단계 중 \(step + 1)단계")
    }

    private var step: Int {
        switch store.phase {
        case .selectingPhoto: 0
        case .readyToRecord, .recording, .recorded: 1
        case .processing: 2
        default: 3
        }
    }

    @ViewBuilder private var content: some View {
        switch store.phase {
        case .selectingPhoto: photoPicker
        case .readyToRecord, .recording, .recorded: recorder
        case .processing: processing
        case .reviewing: review
        case .saving: ProgressView("테이프를 선반에 꽂는 중…")
        case .completed: completed
        case .failed(let message): error(message)
        }
    }

    private var photoPicker: some View {
        VStack(spacing: 16) {
            Text("어떤 장면을 보관할까요?").font(.title2.bold())
            Text("사진은 한 장만 골라요. 위치정보는 제거한 뒤 사용해요.").foregroundStyle(.secondary).multilineTextAlignment(.center)
            PhotosPicker(selection: $store.selectedItem, matching: .images) {
                Label("사진 한 장 고르기", systemImage: "photo.on.rectangle.angled")
            }.buttonStyle(CatsetteButtonStyle(color: CatsetteColor.mint))
            #if DEBUG
            Button("데모용 고양이 사진으로 시작") { store.loadDemoPhoto() }
                .font(.footnote.weight(.semibold)).foregroundStyle(CatsetteColor.coral)
            #endif
        }
    }

    private var recorder: some View {
        VStack(spacing: 16) {
            CassetteView(title: "그날의 목소리", image: store.photo, progress: store.progress, isMoving: store.audio.isRecording || store.audio.isPlaying)
            Text(store.audio.isRecording ? "그날의 이야기를 들려주세요" : "사진 속 기억을 목소리로 남겨주세요")
                .font(.title3.bold()).multilineTextAlignment(.center)
            Text(time(store.audio.elapsed) + " / 01:00").font(.system(.title2, design: .monospaced, weight: .bold))
            if store.audio.isRecording {
                HStack(spacing: 4) { ForEach(0..<18) { i in Capsule().fill(CatsetteColor.coral).frame(width: 5, height: 6 + CGFloat(i % 5) * 5 * max(0.2, store.audio.level)) } }.frame(height: 34)
                Button("녹음 멈추기") { store.finishRecording() }.buttonStyle(CatsetteButtonStyle())
            } else if store.phase == .recorded {
                HStack {
                    Button { store.togglePreview() } label: { Label(store.audio.isPlaying ? "일시 정지" : "들어보기", systemImage: store.audio.isPlaying ? "pause.fill" : "play.fill") }
                    Spacer()
                    Button("다시 녹음") { store.rerecord() }
                }.font(.headline).padding(.horizontal, 8)
                Toggle(isOn: $store.privacyAccepted) {
                    Text("사진과 음성이 기억 정리를 위해 일시 전송되며 서버에 보관되지 않음을 확인했어요.").font(.footnote)
                }.tint(CatsetteColor.coral)
                Button("고양이에게 들려주기") { store.analyze() }.buttonStyle(CatsetteButtonStyle()).disabled(!store.privacyAccepted)
            } else {
                Button { Task { await store.startRecording() } } label: { Label("목소리 녹음하기", systemImage: "record.circle") }.buttonStyle(CatsetteButtonStyle())
            }
        }
    }

    private var processing: some View {
        VStack(spacing: 16) {
            CassetteView(title: "기억을 되감는 중", image: store.photo, progress: 0.5, isMoving: true)
            Text(store.thinkingMessage).font(.title3.bold()).contentTransition(.numericText())
            Text("잠깐만 기다려 주세요. 정확한 날짜나 사람을 함부로 추측하지 않을게요.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("분석 취소") { store.cancelAnalysis() }.foregroundStyle(CatsetteColor.coral)
        }
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: 16) {
            CassetteView(title: store.editedTitle, side: "B", image: store.photo, seed: 1)
            Text("고양이가 기억을 정리했어요").font(.title2.bold())
            Group {
                Text("제목").font(.caption.bold()); TextField("기억의 제목", text: $store.editedTitle).textFieldStyle(.roundedBorder)
                Text("짧은 라이너 노트").font(.caption.bold()); TextEditor(text: $store.editedSummary).frame(minHeight: 90).padding(8).background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
                if let analysis = store.analysis {
                    metadata(analysis)
                    Text("고양이의 질문").font(.caption.bold())
                    Text(analysis.followUpQuestion).font(.headline).padding().frame(maxWidth: .infinity, alignment: .leading).background(CatsetteColor.mustard.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                    TextField("선택해서 답할 수 있어요", text: $store.followUpAnswer, axis: .vertical).textFieldStyle(.roundedBorder)
                }
            }
            Button("이대로 테이프에 보관하기") { do { _ = try store.save(in: context) } catch {} }.buttonStyle(CatsetteButtonStyle())
                .disabled(store.editedTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.editedSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func metadata(_ analysis: MemoryAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let date = analysis.approximateDate { Label(date, systemImage: "calendar") }
            if let place = analysis.place { Label(place, systemImage: "mappin.and.ellipse") }
            if !analysis.tags.isEmpty { Text(analysis.tags.map { "#\($0)" }.joined(separator: "  ")).foregroundStyle(CatsetteColor.coral) }
        }.font(.subheadline)
    }

    private var completed: some View {
        VStack(spacing: 18) {
            CassetteView(title: store.editedTitle, image: store.photo, seed: 1)
            Text("기억 테이프를 보관했어요").font(.title2.bold())
            Text("Side A에는 목소리, Side B에는 기억의 라이너 노트가 담겼어요.").foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("선반으로 돌아가기") { dismiss() }.buttonStyle(CatsetteButtonStyle(color: CatsetteColor.mint))
        }
    }

    private func error(_ message: String) -> some View {
        VStack(spacing: 16) {
            Text("테이프가 살짝 엉켰어요").font(.title2.bold())
            Text(message).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("입력은 그대로 두고 다시 해보기") { store.retry() }.buttonStyle(CatsetteButtonStyle())
        }
    }

    private func time(_ value: TimeInterval) -> String { String(format: "%02d:%02d", Int(value) / 60, Int(value) % 60) }
}
