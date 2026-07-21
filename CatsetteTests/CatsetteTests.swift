import Foundation
import Testing
@testable import Catsette

struct CatsetteTests {
    @Test func analysisResponseDecodesNullableFields() throws {
        let data = Data(#"{"transcript":"기억","title":"여름","summary":"함께 웃었다.","approximateDate":null,"place":null,"people":[],"tags":["가족","여름"],"followUpQuestion":"누가 먼저 웃었나요?","languageCode":"ko"}"#.utf8)
        let result = try JSONDecoder().decode(MemoryAnalysis.self, from: data)
        #expect(result.title == "여름")
        #expect(result.place == nil)
    }

    @Test func serverErrorDecodes() throws {
        let data = Data(#"{"error":{"code":"RATE_LIMITED","message":"잠시 뒤 다시 시도하세요."}}"#.utf8)
        let result = try JSONDecoder().decode(ServerErrorEnvelope.self, from: data)
        #expect(result.error.code == "RATE_LIMITED")
    }

    @Test func relativeFileRoundTripAndCleanup() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = LocalFileStore(root: root)
        let name = try store.save(data: Data("photo".utf8), extension: "jpg", id: UUID())
        #expect(FileManager.default.fileExists(atPath: store.url(for: name).path()))
        try store.delete(relativePath: name)
        #expect(!FileManager.default.fileExists(atPath: store.url(for: name).path()))
    }

    @Test func createPhaseIsEquatable() {
        #expect(CreateTapePhase.recording == .recording)
        #expect(CreateTapePhase.failed("a") != .failed("b"))
    }
}
