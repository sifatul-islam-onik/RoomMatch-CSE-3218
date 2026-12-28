import Foundation
import CoreLocation

/// Place search shared by the Explore map and the room location picker.
enum LocationIQService {
    private struct Place: Decodable {
        let lat: String
        let lon: String
    }

    // Read from Info.plist (injected via Secrets.xcconfig)
    private static var apiKey: String {
        Bundle.main.infoDictionary?["LOCATIONIQ_API_KEY"] as? String ?? ""
    }

    /// Returns the best match for `query`, or nil when nothing was found.
    static func search(_ query: String) async throws -> CLLocationCoordinate2D? {
        guard var components = URLComponents(string: "https://us1.locationiq.com/v1/search") else {
            throw URLError(.badURL)
        }
        components.queryItems = [
            URLQueryItem(name: "key",    value: apiKey),
            URLQueryItem(name: "q",      value: query),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit",  value: "1")
        ]
        guard let url = components.url else { throw URLError(.badURL) }

        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse {
            // LocationIQ answers 404 when no place matches the query.
            if http.statusCode == 404 { return nil }
            guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        }

        guard let first = try JSONDecoder().decode([Place].self, from: data).first,
              let lat = Double(first.lat),
              let lon = Double(first.lon)
        else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
}
