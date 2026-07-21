import Foundation
import SwiftData

protocol FileStoring: Sendable {
    func makeStagingURL(extension: String) throws -> URL
    func save(data: Data, extension: String, id: UUID) throws -> String
    func promote(stagedURL: URL, extension: String, id: UUID) throws -> String
    func url(for relativePath: String) -> URL
    func delete(relativePath: String) throws
    func clearStaging() throws
}

struct LocalFileStore: FileStoring {
    let root: URL
    private var media: URL { root.appending(path: "Media", directoryHint: .isDirectory) }
    private var staging: URL { root.appending(path: "Staging", directoryHint: .isDirectory) }

    init(root: URL? = nil) {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.root = root ?? applicationSupport.appending(path: "Catsette", directoryHint: .isDirectory)
    }

    func makeStagingURL(extension ext: String) throws -> URL {
        try ensureDirectories()
        return staging.appending(path: "\(UUID().uuidString).\(ext)")
    }

    func save(data: Data, extension ext: String, id: UUID) throws -> String {
        try ensureDirectories()
        let name = "\(id.uuidString).\(ext)"
        try data.write(to: media.appending(path: name), options: .atomic)
        return name
    }

    func promote(stagedURL: URL, extension ext: String, id: UUID) throws -> String {
        try ensureDirectories()
        let name = "\(id.uuidString).\(ext)"
        let destination = media.appending(path: name)
        if FileManager.default.fileExists(atPath: destination.path()) { try FileManager.default.removeItem(at: destination) }
        try FileManager.default.moveItem(at: stagedURL, to: destination)
        return name
    }

    func url(for relativePath: String) -> URL { media.appending(path: relativePath) }

    func delete(relativePath: String) throws {
        let target = url(for: relativePath)
        if FileManager.default.fileExists(atPath: target.path()) { try FileManager.default.removeItem(at: target) }
    }

    func clearStaging() throws {
        try ensureDirectories()
        for file in try FileManager.default.contentsOfDirectory(at: staging, includingPropertiesForKeys: nil) {
            try FileManager.default.removeItem(at: file)
        }
    }

    private func ensureDirectories() throws {
        try FileManager.default.createDirectory(at: media, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
    }
}

protocol MemoryPersisting {
    func delete(_ tape: MemoryTape, from context: ModelContext) throws
}

struct MemoryRepository: MemoryPersisting {
    let files: FileStoring
    func delete(_ tape: MemoryTape, from context: ModelContext) throws {
        try files.delete(relativePath: tape.photoFilename)
        try files.delete(relativePath: tape.audioFilename)
        context.delete(tape)
        try context.save()
    }
}
