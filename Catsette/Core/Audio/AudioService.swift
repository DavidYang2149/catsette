@preconcurrency import AVFoundation
import Foundation

enum AudioServiceError: LocalizedError {
    case microphoneDenied, recordingFailed, playbackFailed
    var errorDescription: String? {
        switch self {
        case .microphoneDenied: "마이크 권한이 필요해요. 설정에서 권한을 허용해 주세요."
        case .recordingFailed: "녹음을 시작하지 못했어요."
        case .playbackFailed: "목소리를 재생하지 못했어요."
        }
    }
}

@MainActor
protocol AudioRecording: AnyObject {
    var isRecording: Bool { get }
    var elapsed: TimeInterval { get }
    var level: Double { get }
    var onAutomaticFinish: (() -> Void)? { get set }
    func start(to url: URL, maximumDuration: TimeInterval) async throws
    func stop()
    func cancel()
}

@MainActor
protocol AudioPlaying: AnyObject {
    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var duration: TimeInterval { get }
    func play(url: URL) throws
    func pause()
    func stopPlayback()
    func seek(to: TimeInterval)
}

@MainActor
final class AudioService: NSObject, ObservableObject, AudioRecording, AudioPlaying {
    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var level: Double = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    var onAutomaticFinish: (() -> Void)?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var recordingURL: URL?
    private var maximumDuration: TimeInterval = 60

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(interruption), name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification, object: nil)
    }

    func start(to url: URL, maximumDuration: TimeInterval = 60) async throws {
        let allowed = await AVAudioApplication.requestRecordPermission()
        guard allowed else { throw AudioServiceError.microphoneDenied }
        stopPlayback()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker, .allowBluetoothHFP])
        try session.setActive(true)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 96_000,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.isMeteringEnabled = true
        guard recorder.record(forDuration: maximumDuration) else { throw AudioServiceError.recordingFailed }
        self.recorder = recorder
        self.recordingURL = url
        self.maximumDuration = maximumDuration
        elapsed = 0
        level = 0
        isRecording = true
        startTimer()
    }

    func stop() {
        recorder?.stop()
        finishRecording(automatic: false)
    }

    func cancel() {
        recorder?.stop()
        if let recordingURL { try? FileManager.default.removeItem(at: recordingURL) }
        finishRecording(automatic: false)
    }

    func play(url: URL) throws {
        if isPlaying { pause(); return }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio)
        try session.setActive(true)
        if player == nil || player?.url != url {
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            duration = player?.duration ?? 0
        }
        guard player?.play() == true else { throw AudioServiceError.playbackFailed }
        isPlaying = true
        startTimer()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopTimerIfIdle()
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        stopTimerIfIdle()
    }

    func seek(to time: TimeInterval) {
        player?.currentTime = min(max(0, time), duration)
        currentTime = player?.currentTime ?? 0
    }

    @objc private func interruption(_ note: Notification) {
        if isRecording { stop() }
        if isPlaying { pause() }
    }

    @objc private func routeChanged(_ note: Notification) {
        if isRecording { stop() }
        if isPlaying { pause() }
    }

    private func finishRecording(automatic: Bool) {
        recorder = nil
        isRecording = false
        level = 0
        stopTimerIfIdle()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        if automatic { onAutomaticFinish?() }
    }

    private func startTimer() {
        if timer != nil { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if let recorder = self.recorder, self.isRecording {
                    if !recorder.isRecording {
                        self.finishRecording(automatic: true)
                        return
                    }
                    recorder.updateMeters()
                    self.elapsed = min(recorder.currentTime, self.maximumDuration)
                    self.level = max(0, min(1, pow(10, Double(recorder.averagePower(forChannel: 0)) / 30)))
                }
                if let player = self.player, self.isPlaying {
                    if !player.isPlaying { self.stopPlayback(); return }
                    self.currentTime = player.currentTime
                }
            }
        }
    }

    private func stopTimerIfIdle() {
        guard !isRecording, !isPlaying else { return }
        timer?.invalidate()
        timer = nil
    }
}
