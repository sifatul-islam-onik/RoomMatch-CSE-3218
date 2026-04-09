import SwiftUI
import MapKit

struct AddRoomScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = AddRoomViewModel()
    @StateObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) var dismiss
    
    // Optional binding for tab switching if used as a tab
    var selectedTab: Binding<Int>? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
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

                    Button {
                        Task {
                            guard let user = authViewModel.currentUser else { return }
                            await viewModel.saveRoom(ownerId: user.id, ownerName: user.name, ownerGender: user.gender)
                        }
                    } label: {
                        HStack {
                            if viewModel.isLoading { ProgressView().tint(.white) }
                            Text("Post Room")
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
            .navigationTitle("Add a Room")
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
                if saved { dismiss() }
            }
            .onAppear {
                locationManager.requestPermission()
            }
        }
    }

    func useCurrentLocation() {
        if let loc = locationManager.userLocation {
            viewModel.selectedCoordinate = loc
        }
    }
}
