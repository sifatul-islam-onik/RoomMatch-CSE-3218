import Foundation
import UIKit

class ImageKitService {
    static let shared = ImageKitService()
    
    private let imageKitUrl = "https://upload.imagekit.io/api/v1/files/upload"
    
    private var privateKey: String {
        Bundle.main.infoDictionary?["IMAGEKIT_PRIVATE_KEY"] as? String ?? ""
    }
    
    /// Uploads a UIImage to ImageKit and returns the resulting public URL and file ID.
    /// Uses basic authentication with the private key.
    func uploadImage(image: UIImage, fileName: String = UUID().uuidString + ".jpg") async throws -> (url: String, fileId: String) {
        // 1. Prepare image data
        let resizedImage = image.resized(toMaxDimension: 800) ?? image
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            throw NSError(domain: "ImageKitService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to compress image"])
        }
        
        // 2. Prepare authentication header
        // For ImageKit server-side API (which we are using as a shortcut), the basic auth uses PrivateKey: as the credential
        let authString = "\(privateKey):"
        guard let authData = authString.data(using: .utf8) else {
            throw NSError(domain: "ImageKitService", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode private key"])
        }
        let base64Auth = authData.base64EncodedString()
        
        // 3. Prepare Multipart Form Data
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: URL(string: imageKitUrl)!)
        request.httpMethod = "POST"
        request.setValue("Basic \(base64Auth)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // Add file parameter
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        
        // Add fileName parameter
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"fileName\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(fileName)\r\n".data(using: .utf8)!)
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // 4. Perform Request
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                let errStr = String(data: data, encoding: .utf8) ?? "Unknown HTTP Error"
                throw NSError(domain: "ImageKitService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Upload failed: \(errStr)"])
            }
            
            // 5. Parse Response
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let urlString = json["url"] as? String,
                  let fileId = json["fileId"] as? String else {
                throw NSError(domain: "ImageKitService", code: -3, userInfo: [NSLocalizedDescriptionKey: "Invalid response from ImageKit"])
            }
            
            return (urlString, fileId)
            
        } catch {
            print("ImageKitService Error:", error.localizedDescription)
            throw error
        }
    }
    
    /// Deletes a file from ImageKit given its fileId.
    func deleteImage(fileId: String) async throws {
        let authString = "\(privateKey):"
        guard let authData = authString.data(using: .utf8) else {
            throw NSError(domain: "ImageKitService", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode private key"])
        }
        let base64Auth = authData.base64EncodedString()
        
        guard let deleteUrl = URL(string: "https://api.imagekit.io/v1/files/\(fileId)") else {
            return
        }
        
        var request = URLRequest(url: deleteUrl)
        request.httpMethod = "DELETE"
        request.setValue("Basic \(base64Auth)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 204 && httpResponse.statusCode != 200 {
            let errStr = String(data: data, encoding: .utf8) ?? "Unknown HTTP Error"
            print("ImageKitService Delete Failed:", errStr)
            // We can optionally throw here, but usually deleting orphaned assets can fail silently.
        }
    }
}
