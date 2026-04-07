import SwiftUI
import MapKit

struct MapScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = MapViewModel()
    @StateObject private var locationManager = LocationManager.shared
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
    @State private var showAddRoom = false
    @State private var showFilter = false
    @State private var showChatList = false
    @State private var selectedRoom: Room?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // Map
                Map(coordinateRegion: $region,
                    showsUserLocation: true,
                    annotationItems: viewModel.filteredRooms) { room in
                    MapAnnotation(coordinate: room.coordinate) {
                        RoomAnnotationView(room: room, isSelected: selectedRoom?.id == room.id)
                            .onTapGesture { selectedRoom = room }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                .onAppear {
                    locationManager.requestPermission()
                    if let loc = locationManager.userLocation {
                        region.center = loc
                    }
                }

                // Bottom sheet for selected room
                if let room = selectedRoom {
                    RoomDetailCard(room: room, currentUserId: authViewModel.currentUser?.id ?? "") {
                        selectedRoom = nil
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(), value: selectedRoom?.id)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("Find Rooms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showFilter = true
                    } label: {
                        Label("Filter", systemImage: "slider.horizontal.3")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button {
                            showChatList = true
                        } label: {
                            Image(systemName: "message.fill")
                                .foregroundColor(.indigo)
                        }

                        Button {
                            showAddRoom = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.indigo)
                        }
                    }
                }
            }
            .sheet(isPresented: $showChatList) {
                ChatListScreen()
            }
            .sheet(isPresented: $showAddRoom) {
                AddRoomScreen()
            }
            .sheet(isPresented: $showFilter) {
                FilterSheet(viewModel: viewModel)
            }
        }
    }
}

// MARK: - Room Annotation Pin

struct RoomAnnotationView: View {
    let room: Room
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.indigo : Color.white)
                    .shadow(radius: isSelected ? 6 : 3)
                    .frame(width: 80, height: 34)

                Text("$\(Int(room.price))")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isSelected ? .white : .indigo)
            }
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 10))
                .foregroundColor(isSelected ? .indigo : .white)
                .shadow(radius: 2)
                .offset(y: -2)
        }
        .scaleEffect(isSelected ? 1.15 : 1.0)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

// MARK: - Room Detail Card (Bottom Sheet)

struct RoomDetailCard: View {
    let room: Room
    let currentUserId: String
    let onDismiss: () -> Void

    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var navigateToChat = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(room.title)
                        .font(.headline)
                    Text("by \(room.ownerName)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.title3)
                }
            }

            HStack {
                Label("$\(Int(room.price))/mo", systemImage: "dollarsign.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundColor(.indigo)
                Spacer()
            }

            if !room.description.isEmpty {
                Text(room.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
            }

            if room.ownerId != currentUserId {
                NavigationLink(destination: ChatScreen(otherUser: nil, otherUserId: room.ownerId, otherUserName: room.ownerName)) {
                    Label("Message Owner", systemImage: "message.fill")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(Color.indigo)
                        .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.15), radius: 10)
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @ObservedObject var viewModel: MapViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Price Range") {
                    HStack {
                        Text("Min: $\(Int(viewModel.minPrice))")
                        Spacer()
                        Text("Max: $\(Int(viewModel.maxPrice))")
                    }
                    .font(.subheadline.bold())

                    VStack(alignment: .leading) {
                        Text("Minimum Price")
                            .font(.caption).foregroundColor(.secondary)
                        Slider(value: $viewModel.minPrice, in: 0...5000, step: 50)
                            .accentColor(.indigo)
                    }
                    VStack(alignment: .leading) {
                        Text("Maximum Price")
                            .font(.caption).foregroundColor(.secondary)
                        Slider(value: $viewModel.maxPrice, in: 0...5000, step: 50)
                            .accentColor(.indigo)
                    }
                }
            }
            .navigationTitle("Filter Rooms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        viewModel.applyFilters()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
