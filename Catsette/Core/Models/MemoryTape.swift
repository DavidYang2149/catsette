import Foundation
import SwiftData

enum TapeProcessingStatus: String, Codable, CaseIterable {
    case ready, processing, completed, failed
}

struct MemoryAnalysis: Codable, Equatable, Sendable {
    var transcript: String
    var title: String
    var summary: String
    var approximateDate: String?
    var place: String?
    var people: [String]
    var tags: [String]
    var followUpQuestion: String
    var languageCode: String?
}

@Model
final class MemoryTape {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var title: String
    var summary: String
    var approximateDate: String?
    var place: String?
    private var peopleData: Data
    private var tagsData: Data
    var followUpQuestion: String
    var followUpAnswer: String?
    var transcript: String
    var duration: Double
    var photoFilename: String
    var audioFilename: String
    var languageCode: String?
    var processingStatusRaw: String
    var cassetteSeed: Int

    var people: [String] {
        get { (try? JSONDecoder().decode([String].self, from: peopleData)) ?? [] }
        set { peopleData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var tags: [String] {
        get { (try? JSONDecoder().decode([String].self, from: tagsData)) ?? [] }
        set { tagsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var processingStatus: TapeProcessingStatus {
        get { TapeProcessingStatus(rawValue: processingStatusRaw) ?? .completed }
        set { processingStatusRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        analysis: MemoryAnalysis,
        followUpAnswer: String?,
        duration: Double,
        photoFilename: String,
        audioFilename: String,
        cassetteSeed: Int = Int.random(in: 0...5)
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.title = analysis.title
        self.summary = analysis.summary
        self.approximateDate = analysis.approximateDate
        self.place = analysis.place
        self.peopleData = (try? JSONEncoder().encode(analysis.people)) ?? Data()
        self.tagsData = (try? JSONEncoder().encode(analysis.tags)) ?? Data()
        self.followUpQuestion = analysis.followUpQuestion
        self.followUpAnswer = followUpAnswer?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        self.transcript = analysis.transcript
        self.duration = duration
        self.photoFilename = photoFilename
        self.audioFilename = audioFilename
        self.languageCode = analysis.languageCode
        self.processingStatusRaw = TapeProcessingStatus.completed.rawValue
        self.cassetteSeed = cassetteSeed
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
