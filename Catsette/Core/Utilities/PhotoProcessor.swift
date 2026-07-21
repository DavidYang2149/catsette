import UIKit

enum PhotoProcessingError: LocalizedError {
    case unreadable
    var errorDescription: String? { "사진을 불러오지 못했어요. 다른 사진을 골라 주세요." }
}

struct PhotoProcessor {
    func prepare(data: Data, maximumDimension: CGFloat = 1600) throws -> Data {
        guard let source = UIImage(data: data), let cgImage = source.cgImage else { throw PhotoProcessingError.unreadable }
        let oriented = UIImage(cgImage: cgImage, scale: 1, orientation: source.imageOrientation)
        let size = oriented.size
        let scale = min(1, maximumDimension / max(size.width, size.height))
        let target = CGSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: target, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: target))
            oriented.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let jpeg = rendered.jpegData(compressionQuality: 0.82) else { throw PhotoProcessingError.unreadable }
        return jpeg
    }
}
