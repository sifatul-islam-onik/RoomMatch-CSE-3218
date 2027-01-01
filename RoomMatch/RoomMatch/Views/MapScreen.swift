import SwiftUI
import MapKit

struct MapScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = MapViewModel()
    @StateObject private var locationManager = LocationManager.shared
    @ObservedObject var blockStore = BlockStore.shared
    @State private var position: MapCameraPosition = .region(MKCoordinateRegion(
        center: .dhaka,
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    ))
    /// True once the map shows a place that matters to the user, so it isn't moved again
    @State private var hasCentered = false
    @State private var showFilter = false
    @State private var selectedRoom: Room?

    // Search state
    @State private var searchQuery: String = ""
    @State private var isSearching: Bool = false
    @State private var searchError: String? = nil

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // ── Map ──────────────────────────────────────────────────
                MapReader { proxy in
                    Map(position: $position) {
                        // User's custom search center pin
                        if let center = locationManager.searchCenter {
                            Marker("Searching near pinned location", systemImage: "mappin.and.ellipse", coordinate: center)
                                .tint(.blue)
                        }

                        // Room pins
                        ForEach(viewModel.filteredRooms) { room in
                            Annotation(room.title, coordinate: room.coordinate) {
                                RoomAnnotationView(room: room, isSelected: selectedRoom?.id == room.id)
                                    // Only the owner sees a hidden room, so show that it is one
                                    .opacity(room.isListed() ? 1 : 0.5)
                                    .onTapGesture { selectedRoom = room }
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel("\(room.title), \(room.price.taka) a month")
                                    .accessibilityAddTraits(.isButton)
                            }
                        }
                    }
                    .onTapGesture { screenPoint in
                        if let coordinate = proxy.convert(screenPoint, from: .local) {
                            setPin(coordinate)
                        }
                    }
                    .onMapCameraChange(frequency: .continuous) { context in
                        // Persist the position so it doesn't reset on tab switch
                        locationManager.lastMapPosition = .camera(context.camera)
                        if !hasCentered, position.positionedByUser { hasCentered = true }
                    }
                    .onChange(of: locationManager.userLocation) { _, location in
                        // The location often arrives after the map has opened
                        guard let location, !hasCentered, locationManager.searchCenter == nil else { return }
                        hasCentered = true
                        withAnimation {
                            position = .region(MKCoordinateRegion(
                                center: location,
                                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                            ))
                        }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                .onAppear {
                    locationManager.requestPermission()
                    
                    if let user = authViewModel.currentUser {
                        viewModel.filter.userGender = user.gender
                        viewModel.filter.currentUserId = user.id
                        viewModel.filter.blockedUserIds = blockStore.ids
                        viewModel.applyFilters()

                        // Show the pin saved on the profile, so it can be seen and cleared
                        if locationManager.searchCenter == nil, user.latitude != 0 || user.longitude != 0 {
                            locationManager.searchCenter = CLLocationCoordinate2D(
                                latitude: user.latitude,
                                longitude: user.longitude
                            )
                        }
                    }
                    
                    // Priority 1: Restore last map position if available
                    if let lastPos = locationManager.lastMapPosition {
                        position = lastPos
                        return
                    }

                    // Priority 2: Use last placed pin from profile
                    if let user = authViewModel.currentUser, user.latitude != 0 || user.longitude != 0 {
                        let center = CLLocationCoordinate2D(latitude: user.latitude, longitude: user.longitude)
                        let newPos = MapCameraPosition.region(MKCoordinateRegion(
                            center: center,
                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        ))
                        position = newPos
                        hasCentered = true
                        locationManager.lastMapPosition = newPos
                    } 
                    // Priority 3: Fallback to current location
                    else if let loc = locationManager.userLocation {
                        let newPos = MapCameraPosition.region(MKCoordinateRegion(
                            center: loc,
                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        ))
                        position = newPos
                        hasCentered = true
                        locationManager.lastMapPosition = newPos
                    }
                }

                // ── Bottom sheet for selected room ────────────────────────
                // Looked up in the live list so edits show and deleted rooms close
                if let selectedRoom, let room = viewModel.rooms.first(where: { $0.id == selectedRoom.id }),
                   !blockStore.isBlocked(room.ownerId) {
                    RoomDetailCard(
                        room: room,
                        currentUserId: authViewModel.currentUser?.id ?? "",
                        onSetAvailability: { await viewModel.setAvailability(room, isAvailable: $0) },
                        onDelete: { await viewModel.deleteRoom(room) },
                        onDismiss: { self.selectedRoom = nil }
                    )
                    .id(room.id)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(), value: room.id)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
                
                // ── Floating Action Buttons ────────────────────────────────
                VStack(spacing: 12) {
                    Spacer()
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            // Clear Search Center Button
                            if locationManager.searchCenter != nil {
                                Button {
                                    setPin(nil)
                                } label: {
                                    Image(systemName: "mappin.slash")
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(.red)
                                        .frame(width: 50, height: 50)
                                        .background(.ultraThinMaterial)
                                        .clipShape(Circle())
                                        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                                }
                                .accessibilityLabel("Remove pin")
                                .transition(.scale.combined(with: .opacity))
                            }

                            // Use My Location Button
                            Button {
                                if let loc = locationManager.userLocation {
                                    withAnimation {
                                        position = .region(MKCoordinateRegion(
                                            center: loc,
                                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                                        ))
                                    }
                                }
                            } label: {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.indigo)
                                    .frame(width: 50, height: 50)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                            }
                            .accessibilityLabel("Go to my location")
                        }
                        .padding(.trailing, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
            // ── Floating search bar (safeArea overlay) ────────────────
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        TextField("Search a place…", text: $searchQuery)
                            .submitLabel(.search)
                            .onSubmit { Task { await searchPlace() } }

                        if !searchQuery.isEmpty && !isSearching {
                            Button {
                                searchQuery = ""
                                searchError = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }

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
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                    if let error = searchError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .background(.clear)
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
            }
            .onChange(of: blockStore.ids) {
                viewModel.filter.blockedUserIds = blockStore.ids
                viewModel.applyFilters()
            }
            .sheet(isPresented: $showFilter) {
                FilterSheet(viewModel: viewModel)
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    // MARK: - Pin
    /// Moves (or clears) the search pin and saves it to the profile, which is
    /// what lets nearby users match with someone who has not posted a room.
    private func setPin(_ coordinate: CLLocationCoordinate2D?) {
        withAnimation {
            locationManager.searchCenter = coordinate
        }
        Task {
            if await !authViewModel.updateLocation(coordinate) {
                viewModel.errorMessage = "Your pin could not be saved. Please try again."
            }
        }
    }

    // MARK: - LocationIQ search
    private func searchPlace() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }

        isSearching = true
        searchError = nil
        defer { isSearching = false }

        do {
            guard let coordinate = try await LocationIQService.search(query) else {
                searchError = "No results found."
                return
            }

            withAnimation {
                position = .region(MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                ))
            }
        } catch {
            searchError = "Search failed. Please try again."
        }
    }
}

// MARK: - Room Annotation Pin

struct RoomAnnotationView: View {
    let room: Room
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            // ── Pin head ────────────────────────────────────────────────
            ZStack {
                Circle()
                    .fill(isSelected ? Color.indigo : Color.white)
                    .frame(width: 48, height: 48)
                    .shadow(color: .black.opacity(0.25), radius: isSelected ? 8 : 4)

                Text("৳\(Int(room.price))")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(isSelected ? .white : .indigo)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .padding(.horizontal, 4)
            }

            // ── Pin tail ────────────────────────────────────────────────
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 14))
                .foregroundColor(isSelected ? Color.indigo : Color.white)
                .shadow(color: .black.opacity(0.2), radius: 2)
                .offset(y: -3)
        }
        .scaleEffect(isSelected ? 1.2 : 1.0)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

// MARK: - Room Detail Card (Bottom Sheet)

struct RoomDetailCard: View {
    let room: Room
    let currentUserId: String
    let onSetAvailability: (Bool) async -> Void
    let onDelete: () async -> Void
    let onDismiss: () -> Void

    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showEdit = false
    @State private var showDetails = false
    @State private var showDeleteConfirmation = false
    @State private var isDeleting = false

    private var rentText: String {
        let rent = "\(room.price.taka)/mo"
        guard let type = room.type else { return rent }
        return "\(type.rawValue) · \(rent)"
    }

    private var moveInText: String {
        guard let cost = room.moveInCost else { return "Advance not stated" }
        return "\(cost.taka)\(room.monthlyBills == nil ? " + bills" : "") to move in"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let roomUrl = room.roomImageUrl, let url = URL(string: roomUrl) {
                AsyncImage(url: url) { image in
                    image.resizable()
                         .scaledToFill()
                } placeholder: {
                    Rectangle().fill(Color(.systemGray5))
                }
                .frame(height: 140)
                .frame(maxWidth: .infinity)
                .clipped()
                .cornerRadius(12)
            }
            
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
                .accessibilityLabel("Close")
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rentText)
                        .font(.subheadline.bold())
                        .foregroundColor(.indigo)
                    Text(moveInText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button("All details") { showDetails = true }
                    .font(.subheadline.bold())
                    .foregroundColor(.indigo)
            }

            if room.asksForLargeAdvance {
                LargeAdvanceWarning()
            }
            if room.ownerId != currentUserId && !room.isListed() {
                Text("This room is no longer available.")
                    .font(.caption.bold())
                    .foregroundColor(.red)
            }

            if room.ownerId != currentUserId {
                VStack(spacing: 8) {
                    NavigationLink(destination: UserProfileView(userId: room.ownerId)) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.indigo)
                                    .frame(width: 44, height: 44)
                                
                                Text(room.ownerName.prefix(1).uppercased())
                                    .font(.headline.bold())
                                    .foregroundColor(.white)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.ownerName)
                                    .font(.subheadline.bold())
                                    .foregroundColor(.primary)
                                Text("Room Owner")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption.bold())
                        }
                        .padding(10)
                        .background(Color.indigo.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: ChatScreen(otherUser: nil, otherUserId: room.ownerId, otherUserName: room.ownerName)) {
                        Label("Message", systemImage: "message.fill")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.indigo)
                            .cornerRadius(12)
                    }
                }
            } else {
                RoomAvailabilityControl(room: room, onChange: onSetAvailability)

                HStack(spacing: 8) {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.indigo)
                            .cornerRadius(12)
                    }

                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .font(.subheadline.bold())
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(12)
                    }
                }
                .disabled(isDeleting)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.15), radius: 10)
        .sheet(isPresented: $showDetails) {
            RoomDetailsView(room: room)
                .environmentObject(authViewModel)
        }
        .sheet(isPresented: $showEdit) {
            AddRoomScreen(room: room)
                .environmentObject(authViewModel)
        }
        .confirmationDialog("Delete this room?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete Room", role: .destructive) {
                Task {
                    isDeleting = true
                    await onDelete()
                    isDeleting = false
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This can't be undone.")
        }
    }
}

// MARK: - Custom Range Slider

struct RangeSlider: View {
    @Binding var low: Double
    @Binding var high: Double
    let bounds: ClosedRange<Double>
    let step: Double

    private let trackH: CGFloat = 4
    private let thumbD: CGFloat = 24

    private func fraction(_ value: Double) -> Double {
        (value - bounds.lowerBound) / (bounds.upperBound - bounds.lowerBound)
    }

    var body: some View {
        GeometryReader { geo in
            let thumbR = thumbD / 2
            let usableWidth = geo.size.width - thumbD
            
            let lowX  = CGFloat(fraction(low)) * usableWidth + thumbR
            let highX = CGFloat(fraction(high)) * usableWidth + thumbR

            ZStack(alignment: .leading) {
                // Full track
                Capsule()
                    .fill(Color(.systemGray5))
                    .frame(height: trackH)
                    .padding(.horizontal, thumbR)

                // Active range track
                Capsule()
                    .fill(Color.indigo)
                    .frame(width: max(0, highX - lowX), height: trackH)
                    .offset(x: lowX)

                // Low thumb
                thumb
                    .offset(x: lowX - thumbR)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                let location = v.location.x - thumbR
                                let raw = (location / usableWidth) * (bounds.upperBound - bounds.lowerBound) + bounds.lowerBound
                                let snapped = (raw / step).rounded() * step
                                low = min(max(bounds.lowerBound, snapped), high - step)
                            }
                    )

                // High thumb
                thumb
                    .offset(x: highX - thumbR)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                let location = v.location.x - thumbR
                                let raw = (location / usableWidth) * (bounds.upperBound - bounds.lowerBound) + bounds.lowerBound
                                let snapped = (raw / step).rounded() * step
                                high = max(min(bounds.upperBound, snapped), low + step)
                            }
                    )
            }
            .frame(height: thumbD)
        }
        .frame(height: thumbD)
    }

    private var thumb: some View {
        Circle()
            .fill(Color.white)
            .frame(width: thumbD, height: thumbD)
            .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
            .overlay(Circle().stroke(Color.indigo, lineWidth: 2))
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @ObservedObject var viewModel: MapViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {

                // ── Price range ─────────────────────────────────────────
                Section {
                    VStack(spacing: 12) {
                        HStack {
                            Label("Price Range", systemImage: "tag.fill")
                                .font(.subheadline.bold())
                            Spacer()
                            Text("৳\(Int(viewModel.filter.minPrice)) – ৳\(Int(viewModel.filter.maxPrice))\(viewModel.filter.maxPrice >= RoomFilter.priceLimit ? "+" : "")")
                                .font(.subheadline.bold())
                                .foregroundColor(.indigo)
                        }

                        RangeSlider(
                            low: $viewModel.filter.minPrice,
                            high: $viewModel.filter.maxPrice,
                            bounds: 0...RoomFilter.priceLimit,
                            step: 100
                        )
                        .frame(height: 28)
                        .padding(.vertical, 4)

                        HStack {
                            Text("৳0")
                            Spacer()
                            Text("৳20,000+")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Price")
                }

                Section {
                    Picker("Type", selection: $viewModel.filter.type) {
                        Text("Any").tag(RoomType?.none)
                        ForEach(RoomType.allCases, id: \.self) { Text($0.rawValue).tag(RoomType?.some($0)) }
                    }
                    Picker("Welcomes", selection: $viewModel.filter.tenant) {
                        Text("Anyone").tag(TenantType?.none)
                        ForEach(TenantType.allCases, id: \.self) { Text($0.rawValue).tag(TenantType?.some($0)) }
                    }
                    Toggle("One month's advance or less", isOn: $viewModel.filter.onlySmallAdvance)
                } header: {
                    Text("Details")
                } footer: {
                    Text("Rooms that don't state what you choose here are left out. Your own rooms always show.")
                }

            }
            .navigationTitle("Filter Rooms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") {
                        viewModel.resetFilters()
                    }
                    .foregroundColor(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        viewModel.applyFilters()
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
