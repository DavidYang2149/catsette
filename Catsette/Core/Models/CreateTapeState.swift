import Foundation

enum CreateTapePhase: Equatable {
    case selectingPhoto
    case readyToRecord
    case recording
    case recorded
    case processing
    case reviewing
    case saving
    case completed
    case failed(String)
}

enum CatMascotState: Equatable {
    case idle, listening, thinking, foundQuestion, error, sleeping
}
