import SwiftUI
import MapKit

struct AddRoomScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel: AddRoomViewModel
    @StateObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) var dismiss
    
    // Optional binding for tab switching if used as a tab
    var selectedTab: Binding<Int>?
    
    @State private var showActionSheet = false
    @State private var showImagePicker = false
    @State private var imageSource: UIImagePickerController.SourceType = .photoLibrary

    /// Pass `room` to edit an existing listing instead of posting a new one.
    init(selectedTab: Binding<Int>? = nil, room: Room? = nil) {
        self.selectedTab = selectedTab
        _viewModel = StateObject(wrappedValue: AddRoomViewModel(room: room))
    }

    private var isEditing: Bool { viewModel.editingRoom != nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Room Image Selection
                    ZStack {
                        if let selectedImage = viewModel.selectedImage {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .cornerRadius(12)
                        } else if let currentUrl = viewModel.editingRoom?.roomImageUrl, let url = URL(string: currentUrl) {
                            AsyncImage(url: url) { image in
                                image.resizable()
                                     .scaledToFill()
                            } placeholder: {
                                Rectangle().fill(Color(.systemGray6))
                            }
                            .frame(height: 200)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .cornerRadius(12)
                        } else {
                            Rectangle()
                                .fill(Color(.systemGray6))
                                .frame(height: 200)
                                .frame(maxWidth: .infinity)
                                .cornerRadius(12)
                            
                            VStack(spacing: 8) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("Add Room Photo")
                                    .font(.headline)
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .onTapGesture {
                        showActionSheet = true
                    }
                    
                    // Map tap to pin
                    ZStack {
                        MapPicker(
                            selection: $viewModel.selectedCoordinate,
                            initialZoomDelta: 0.02,
                            focusZoomDelta: 0.008
                        )
                            .frame(height: 240)
                        
                        VStack {
                            Spacer()
                            HStack {
                                Button {
                                    useCurrentLocation()
                                } label: {
                                    Label("Use My Location", systemImage: "location.fill")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(.ultraThinMaterial)
                                        .cornerRadius(20)
                                }
                                .padding(10)
                                Spacer()
                            }
                        }
                    }

                    Text("Tap the map or use your location to pin the room.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let coord = viewModel.selectedCoordinate {
                        Label(String(format: "Pinned: %.4f, %.4f", coord.latitude, coord.longitude),
                              systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundColor(.indigo)
                    }

                    // Form fields
                    VStack(spacing: 14) {
                        RMTextField(label: "Room Address", text: $viewModel.title, icon: "house")
                        RMTextField(label: "Monthly Rent (৳)", text: $viewModel.price, icon: "dollarsign.circle", keyboard: .decimalPad)
                        RoomDetailsForm(viewModel: viewModel)
                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $viewModel.description)
                                .frame(minHeight: 100)
                                .padding(8)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                            if viewModel.description.isEmpty {
                                Text("Description (optional)")
                                    .foregroundColor(Color(.placeholderText))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 16)
                                    .allowsHitTesting(false)
                            }
                        }
                    }

                    if let err = viewModel.errorMessage {
                        Text(err).font(.caption).foregroundColor(.red)
                    }

                    if let missing = viewModel.missingInfo {
                        Text(missing)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Button {
                        Task {
                            guard let user = authViewModel.currentUser else { return }
                            await viewModel.saveRoom(ownerId: user.id, ownerName: user.name, ownerGender: user.gender)
                        }
                    } label: {
                        HStack {
                            if viewModel.isLoading { ProgressView().tint(.white) }
                            Text(isEditing ? "Save Changes" : "Post Room")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.isValid ? Color.indigo : Color.gray)
                        .cornerRadius(14)
                    }
                    .disabled(!viewModel.isValid || viewModel.isLoading)
                }
                .padding(20)
            }
            .navigationTitle(isEditing ? "Edit Room" : "Add a Room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if let selectedTab = selectedTab {
                            selectedTab.wrappedValue = 0 // Switch to Explore tab
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .onChange(of: viewModel.didSave) { saved in
                if saved {
                    // Switch back to Explore tab (or dismiss if presented as sheet)
                    if let selectedTab = selectedTab {
                        selectedTab.wrappedValue = 0
                    } else {
                        dismiss()
                    }
                    viewModel.didSave = false
                }
            }
            .onAppear {
                locationManager.requestPermission()
            }
            .confirmationDialog("Select Source", isPresented: $showActionSheet, titleVisibility: .visible) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Camera") {
                        imageSource = .camera
                        showImagePicker = true
                    }
                }
                Button("Photo Library") {
                    imageSource = .photoLibrary
                    showImagePicker = true
                }
                Button("Cancel", role: .cancel) { }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(selectedImage: $viewModel.selectedImage, sourceType: imageSource)
            }
        }
    }

    func useCurrentLocation() {
        if let loc = locationManager.userLocation {
            viewModel.selectedCoordinate = loc
        }
    }
}
