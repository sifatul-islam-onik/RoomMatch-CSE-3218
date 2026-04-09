import SwiftUI
import MapKit

// MARK: - LocationIQ response model
private struct LocationIQPlace: Decodable {
    let lat: String
    let lon: String
    let display_name: String
}

// MARK: - MapPicker
struct MapPicker: View {
    @Binding var selection: CLLocationCoordinate2D?
    @State private var position: MapCameraPosition
    private let initialZoomDelta: CLLocationDegrees
    private let focusZoomDelta: CLLocationDegrees

    // Search state
    @State private var searchQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchError: String? = nil

    // Read from Info.plist (injected via Secrets.xcconfig)
    private let locationIQKey: String = {
        Bundle.main.infoDictionary?["LOCATIONIQ_API_KEY"] as? String ?? ""
    }()

    init(
        selection: Binding<CLLocationCoordinate2D?>,
        initialZoomDelta: CLLocationDegrees = 0.05,
        focusZoomDelta: CLLocationDegrees = 0.02
    ) {
        self._selection = selection
        self.initialZoomDelta = initialZoomDelta
        self.focusZoomDelta = focusZoomDelta
        let initialCoord = selection.wrappedValue ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        _position = State(initialValue: .region(MKCoordinateRegion(
            center: initialCoord,
            span: MKCoordinateSpan(latitudeDelta: initialZoomDelta, longitudeDelta: initialZoomDelta)
        )))
    }

    var body: some View {
        VStack(spacing: 8) {
            // ── Search bar ──────────────────────────────────────────────
            HStack(spacing: 6) {
                TextField("Search a place…", text: $searchQuery)
                    .submitLabel(.search)
                    .onSubmit { Task { await searchPlace() } }

                // Clear button — only shown when there is text and not loading
                if !searchQuery.isEmpty && !isSearching {
                    Button {
                        searchQuery = ""
                        searchError = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }

                // Search / Loading button
                if isSearching {
                    ProgressView()
                        .scaleEffect(0.85)
                        .frame(width: 32, height: 32)
                } else {
                    Button {
                        Task { await searchPlace() }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .disabled(searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))

            // Error label
            if let error = searchError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            }

            // ── Map ─────────────────────────────────────────────────────
            MapReader { proxy in
                Map(position: $position) {
                    if let selection {
                        // Standard red marker
                        Marker("", coordinate: selection)
                            .tint(.red)
                    }
                }
                .onTapGesture { screenPoint in
                    if let coordinate = proxy.convert(screenPoint, from: .local) {
                        lastInternalCoordinate = coordinate
                        selection = coordinate
                        searchError = nil
                    }
                }
                .contentShape(Rectangle()) // Ensure tap is captured across the map
            }
            .cornerRadius(12)
            .onChange(of: selection) { old, new in
                // Only move camera if changed externally (not via map tap)
                if let new, new != lastInternalCoordinate {
                    withAnimation {
                        position = .region(MKCoordinateRegion(
                            center: new,
                            span: MKCoordinateSpan(latitudeDelta: focusZoomDelta, longitudeDelta: focusZoomDelta)
                        ))
                    }
                }
            }
        }
    }
    
    @State private var lastInternalCoordinate: CLLocationCoordinate2D?

    // MARK: - API call
    private func searchPlace() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }

        isSearching = true
        searchError = nil
        defer { isSearching = false }

        guard var components = URLComponents(string: "https://us1.locationiq.com/v1/search")
        else { return }

        components.queryItems = [
            URLQueryItem(name: "key",    value: locationIQKey),
            URLQueryItem(name: "q",      value: query),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit",  value: "1")
        ]

        guard let url = components.url else { return }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                searchError = "No results found."
                return
            }

            let places = try JSONDecoder().decode([LocationIQPlace].self, from: data)

            guard
                let first = places.first,
                let lat = Double(first.lat),
                let lon = Double(first.lon)
            else {
                searchError = "No results found."
                return
            }

            let newCoord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            lastInternalCoordinate = newCoord
            selection = newCoord
            
            // Consistent zoom level for place search results.
            withAnimation {
                position = .region(MKCoordinateRegion(
                    center: newCoord,
                    span: MKCoordinateSpan(latitudeDelta: focusZoomDelta, longitudeDelta: focusZoomDelta)
                ))
            }
        } catch {
            searchError = "Search failed. Please try again."
        }
    }
}

// MARK: - CLLocationCoordinate2D Equatable
extension CLLocationCoordinate2D: @retroactive Equatable {
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}
