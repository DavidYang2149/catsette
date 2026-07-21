import Foundation

struct ServerErrorEnvelope: Codable, Equatable {
    struct Payload: Codable, Equatable { let code: String; let message: String }
    let error: Payload
}

enum AnalysisServiceError: LocalizedError, Equatable {
    case offline, rateLimited, invalidInput(String), unavailable, invalidResponse
    var errorDescription: String? {
        switch self {
        case .offline: "인터넷 연결을 확인해 주세요. 사진과 녹음은 그대로 있어요."
        case .rateLimited: "고양이가 잠시 쉬고 있어요. 조금 뒤 다시 들려주세요."
        case .invalidInput(let message): message
        case .unavailable: "지금은 기억을 정리하지 못했어요. 잠시 뒤 다시 시도해 주세요."
        case .invalidResponse: "정리 결과를 읽지 못했어요. 다시 시도해 주세요."
        }
    }
}

protocol MemoryAnalyzing: Sendable {
    func analyze(photo: Data, audioURL: URL, locale: String, installationID: String) async throws -> MemoryAnalysis
}

struct CatsetteAPIClient: MemoryAnalyzing {
    let baseURL: URL
    var session: URLSession = .shared

    func analyze(photo: Data, audioURL: URL, locale: String, installationID: String) async throws -> MemoryAnalysis {
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: baseURL.appending(path: "v1/memories/analyze"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        body.appendFormField("locale", locale, boundary: boundary)
        body.appendFormField("installationId", installationID, boundary: boundary)
        body.appendFile("photo", filename: "memory.jpg", mimeType: "image/jpeg", data: photo, boundary: boundary)
        body.appendFile("audio", filename: "memory.m4a", mimeType: "audio/mp4", data: try Data(contentsOf: audioURL), boundary: boundary)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(for: request) }
        catch is CancellationError { throw CancellationError() }
        catch { throw AnalysisServiceError.offline }
        guard let http = response as? HTTPURLResponse else { throw AnalysisServiceError.invalidResponse }
        guard http.statusCode == 200 else {
            let message = (try? JSONDecoder().decode(ServerErrorEnvelope.self, from: data).error.message) ?? "입력을 확인해 주세요."
            switch http.statusCode {
            case 400, 413, 415: throw AnalysisServiceError.invalidInput(message)
            case 429: throw AnalysisServiceError.rateLimited
            default: throw AnalysisServiceError.unavailable
            }
        }
        guard let result = try? JSONDecoder().decode(MemoryAnalysis.self, from: data) else { throw AnalysisServiceError.invalidResponse }
        return result
    }
}

struct MockMemoryAnalysisService: MemoryAnalyzing {
    func analyze(photo: Data, audioURL: URL, locale: String, installationID: String) async throws -> MemoryAnalysis {
        try await Task.sleep(for: .seconds(1.2))
        return MemoryAnalysis(
            transcript: "할머니 집 마당에서 다 같이 수박을 먹었어요. 고양이가 자꾸 상자 안에 들어가서 모두 웃었어요.",
            title: "여름날의 상자 고양이",
            summary: "할머니 집 마당에서 가족과 수박을 먹고, 상자에 들어간 고양이를 보며 함께 웃었던 기억.",
            approximateDate: "어느 여름 오후",
            place: "할머니 집 마당",
            people: ["가족", "할머니"],
            tags: ["여름", "가족", "고양이"],
            followUpQuestion: "그때 가장 크게 웃었던 사람은 누구였나요?",
            languageCode: locale.hasPrefix("ko") ? "ko" : "en"
        )
    }
}

extension Data {
    mutating func appendFormField(_ name: String, _ value: String, boundary: String) {
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".data(using: .utf8)!)
    }
    mutating func appendFile(_ name: String, filename: String, mimeType: String, data: Data, boundary: String) {
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\nContent-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        append(data)
        append("\r\n".data(using: .utf8)!)
    }
}

enum AppEnvironment {
    static func analyzer(bundle: Bundle = .main) -> any MemoryAnalyzing {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-CATSETTE_USE_MOCK") { return MockMemoryAnalysisService() }
        #endif
        let raw = bundle.object(forInfoDictionaryKey: "CATSETTE_API_BASE_URL") as? String ?? ""
        guard let url = URL(string: raw), !raw.isEmpty else { return MockMemoryAnalysisService() }
        return CatsetteAPIClient(baseURL: url)
    }

    static var installationID: String {
        let key = "catsette.installationID"
        if let existing = UserDefaults.standard.string(forKey: key) { return existing }
        let value = UUID().uuidString
        UserDefaults.standard.set(value, forKey: key)
        return value
    }
}
