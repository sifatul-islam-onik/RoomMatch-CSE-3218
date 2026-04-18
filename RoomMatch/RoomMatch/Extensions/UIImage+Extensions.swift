import UIKit

extension UIImage {
    /// Resizes the image so its maximum dimension is equal to `maxDimension`, properly keeping aspect ratio.
    func resized(toMaxDimension maxDimension: CGFloat) -> UIImage? {
        let originalSize = self.size
        let maxOriginalDimension = max(originalSize.width, originalSize.height)
        
        // If the image is already smaller, return as is
        guard maxOriginalDimension > maxDimension else {
            return self
        }
        
        let ratio = maxDimension / maxOriginalDimension
        let newSize = CGSize(width: originalSize.width * ratio, height: originalSize.height * ratio)
        
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0 // Use actual pixels
        
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
