import Foundation
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

@MainActor
final class CreateTapeStore: ObservableObject {
    @Published var phase: CreateTapePhase = .selectingPhoto
    @Published var selectedItem: PhotosPickerItem?
    @Published var photoData: Data?
    @Published var photo: UIImage?
    @Published var audioURL: URL?
    @Published var analysis: MemoryAnalysis?
    @Published var editedTitle = ""
    @Published var editedSummary = ""
    @Published var followUpAnswer = ""
    @Published var privacyAccepted = false
    @Published var thinkingMessage = "사진을 가만히 보고 있어요"

    let audio: AudioService
    private let analyzer: any MemoryAnalyzing
    private let files: FileStoring
    private var analysisTask: Task<Void, Never>?
    private var messageTask: Task<Void, Never>?
    private let messages = ["사진을 가만히 보고 있어요", "목소리 속 장면을 듣고 있어요", "기억에 이름을 붙이는 중이에요"]

    init(audio: AudioService? = nil, analyzer: (any MemoryAnalyzing)? = nil, files: FileStoring = LocalFileStore()) {
        let audio = audio ?? AudioService()
        self.audio = audio
        self.analyzer = analyzer ?? AppEnvironment.analyzer()
        self.files = files
        audio.onAutomaticFinish = { [weak self] in self?.finishRecording() }
    }

    var mascotState: CatMascotState {
        switch phase {
        case .recording: .listening
        case .processing, .saving: .thinking
        case .reviewing, .completed: .foundQuestion
        case .failed: .error
        default: .idle
        }
    }

    var progress: Double {
        if audio.isRecording { return min(1, audio.elapsed / 60) }
        if audio.isPlaying, audio.duration > 0 { return audio.currentTime / audio.duration }
        return 0
    }

    func loadPhoto() async {
        guard let selectedItem else { return }
        do {
            guard let raw = try await selectedItem.loadTransferable(type: Data.self) else { throw PhotoProcessingError.unreadable }
            let prepared = try PhotoProcessor().prepare(data: raw)
            photoData = prepared
            photo = UIImage(data: prepared)
            phase = .readyToRecord
        } catch { phase = .failed(error.localizedDescription) }
    }

    #if DEBUG
    func loadDemoPhoto() {
        let size = CGSize(width: 1200, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            UIColor(red: 0.95, green: 0.78, blue: 0.46, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.51, green: 0.73, blue: 0.64, alpha: 1).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 400, y: 220, width: 400, height: 420))
            let ear = UIBezierPath(); ear.move(to: CGPoint(x: 420, y: 300)); ear.addLine(to: CGPoint(x: 485, y: 120)); ear.addLine(to: CGPoint(x: 560, y: 300)); ear.close(); ear.fill()
            let ear2 = UIBezierPath(); ear2.move(to: CGPoint(x: 640, y: 300)); ear2.addLine(to: CGPoint(x: 715, y: 120)); ear2.addLine(to: CGPoint(x: 780, y: 300)); ear2.close(); ear2.fill()
            UIColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 520, y: 360, width: 28, height: 46))
            context.cgContext.fillEllipse(in: CGRect(x: 652, y: 360, width: 28, height: 46))
            UIColor(red: 0.91, green: 0.47, blue: 0.4, alpha: 1).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 586, y: 420, width: 28, height: 20))
            let label = "A SUMMER MEMORY" as NSString
            label.draw(at: CGPoint(x: 410, y: 700), withAttributes: [.font: UIFont.monospacedSystemFont(ofSize: 42, weight: .black), .foregroundColor: UIColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1)])
        }
        guard let data = image.jpegData(compressionQuality: 0.82) else { return }
        photo = image
        photoData = data
        phase = .readyToRecord
    }
    #endif

    func startRecording() async {
        do {
            let url = try files.makeStagingURL(extension: "m4a")
            audioURL = url
            try await audio.start(to: url, maximumDuration: 60)
            phase = .recording
        } catch { phase = .failed(error.localizedDescription) }
    }

    func finishRecording() {
        if audio.isRecording { audio.stop() }
        if audio.elapsed > 0 || audioURL != nil { phase = .recorded }
    }

    func rerecord() {
        audio.stopPlayback()
        if let audioURL { try? FileManager.default.removeItem(at: audioURL) }
        audioURL = nil
        phase = .readyToRecord
    }

    func togglePreview() {
        guard let audioURL else { return }
        do { try audio.play(url: audioURL) }
        catch { phase = .failed(error.localizedDescription) }
    }

    func analyze() {
        guard let photoData, let audioURL, privacyAccepted else { return }
        phase = .processing
        startMessages()
        analysisTask = Task {
            do {
                let result = try await analyzer.analyze(
                    photo: photoData,
                    audioURL: audioURL,
                    locale: Locale.current.language.languageCode?.identifier ?? "ko",
                    installationID: AppEnvironment.installationID
                )
                guard !Task.isCancelled else { return }
                analysis = result
                editedTitle = result.title
                editedSummary = result.summary
                phase = .reviewing
            } catch is CancellationError {
                phase = .recorded
            } catch {
                phase = .failed(error.localizedDescription)
            }
            messageTask?.cancel()
        }
    }

    func cancelAnalysis() {
        analysisTask?.cancel()
        messageTask?.cancel()
        phase = .recorded
    }

    func retry() {
        if photoData != nil, audioURL != nil { phase = .recorded }
        else if photoData != nil { phase = .readyToRecord }
        else { phase = .selectingPhoto }
    }

    func save(in context: ModelContext) throws -> MemoryTape {
        guard var analysis, let photoData, let audioURL else { throw AnalysisServiceError.invalidResponse }
        phase = .saving
        analysis.title = editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        analysis.summary = editedSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = UUID()
        let photoName = try files.save(data: photoData, extension: "jpg", id: id)
        do {
            let audioName = try files.promote(stagedURL: audioURL, extension: "m4a", id: id)
            let tape = MemoryTape(id: id, analysis: analysis, followUpAnswer: followUpAnswer, duration: audio.elapsed, photoFilename: photoName, audioFilename: audioName)
            context.insert(tape)
            try context.save()
            phase = .completed
            return tape
        } catch {
            try? files.delete(relativePath: photoName)
            phase = .failed(error.localizedDescription)
            throw error
        }
    }

    func cleanup() {
        analysisTask?.cancel()
        messageTask?.cancel()
        audio.stopPlayback()
        if phase != .completed, let audioURL { try? FileManager.default.removeItem(at: audioURL) }
    }

    private func startMessages() {
        messageTask?.cancel()
        messageTask = Task {
            var index = 0
            while !Task.isCancelled {
                thinkingMessage = messages[index % messages.count]
                index += 1
                try? await Task.sleep(for: .seconds(1.6))
            }
        }
    }
}
