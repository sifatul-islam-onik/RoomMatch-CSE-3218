import SwiftUI
import MapKit

// MARK: - MapPicker
struct MapPicker: View {
    /// Dhaka, used until the user's own location is known
    private static let fallbackCenter = CLLocationCoordinate2D(latitude: 23.8103, longitude: 90.4125)

    @Binding var selection: CLLocationCoordinate2D?
    @State private var position: MapCameraPosition
    @State private var hasCentered = false
    private let initialZoomDelta: CLLocationDegrees
    private let focusZoomDelta: CLLocationDegrees

    // Search state
    @State private var searchQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchError: String? = nil

    init(
        selection: Binding<CLLocationCoordinate2D?>,
        initialZoomDelta: CLLocationDegrees = 0.05,
        focusZoomDelta: CLLocationDegrees = 0.02
    ) {
        self._selection = selection
        self.initialZoomDelta = initialZoomDelta
        self.focusZoomDelta = focusZoomDelta
        let initialCoord = selection.wrappedValue ?? Self.fallbackCenter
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
            .onAppear {
                // Start at the user's location, once, unless a pin is already set
                guard !hasCentered, selection == nil, let userLocation = LocationManager.shared.userLocation else { return }
                hasCentered = true
                position = .region(MKCoordinateRegion(
                    center: userLocation,
                    span: MKCoordinateSpan(latitudeDelta: initialZoomDelta, longitudeDelta: initialZoomDelta)
                ))
            }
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

        do {
            guard let newCoord = try await LocationIQService.search(query) else {
                searchError = "No results found."
                return
            }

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
