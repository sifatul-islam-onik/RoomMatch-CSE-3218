import SwiftUI
import MapKit

struct MapPicker: View {
    @Binding var selection: CLLocationCoordinate2D?
    @State private var position: MapCameraPosition
    
    init(selection: Binding<CLLocationCoordinate2D?>) {
        self._selection = selection
        let initialCoord = selection.wrappedValue ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        _position = State(initialValue: .region(MKCoordinateRegion(
            center: initialCoord,
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )))
    }
    
    var body: some View {
        MapReader { proxy in
            Map(position: $position) {
                if let selection {
                    Marker("Selected Location", coordinate: selection)
                        .tint(.indigo)
                }
            }
            .onTapGesture { screenPoint in
                if let coordinate = proxy.convert(screenPoint, from: .local) {
                    selection = coordinate
                }
            }
        }
        .cornerRadius(12)
        .onChange(of: selection) { old, new in
            if let new {
                withAnimation {
                    position = .region(MKCoordinateRegion(
                        center: new,
                        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                    ))
                }
            }
        }
    }
}

extension CLLocationCoordinate2D: @retroactive Equatable {
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}
