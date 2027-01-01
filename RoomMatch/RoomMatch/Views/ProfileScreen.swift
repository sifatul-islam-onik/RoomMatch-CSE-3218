import SwiftUI

struct ProfileScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var editedUser: AppUser?
    @State private var isSaving = false

    var user: AppUser? { authViewModel.currentUser }

    var body: some View {
        NavigationStack {
            Group {
                if let user = user {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Avatar header
                            ProfileHeaderView(user: user)

                            // Info cards
                            ProfileInfoSection(user: user)

                            MyRoomsSection(ownerId: user.id)

                            NavigationLink(destination: BlockedUsersView()) {
                                HStack {
                                    Label("Blocked people", systemImage: "hand.raised")
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 20)

                            // Sign out
                            Button(role: .destructive) {
                                authViewModel.signOut()
                            } label: {
                                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                                    .font(.headline)
                                    .foregroundColor(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(14)
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.bottom, 32)
                    }
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Edit") {
                                editedUser = user
                            }
                        }
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("My Profile")
            .sheet(item: $editedUser) { userToEdit in
                EditProfileSheet(user: userToEdit) { updated in
                    await authViewModel.updateProfile(updated)
                    if authViewModel.errorMessage == nil {
                        editedUser = nil
                    }
                }
                .environmentObject(authViewModel)
            }
        }
    }
}

// MARK: - Edit Profile Sheet

struct EditProfileSheet: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State var user: AppUser
    var onSave: (AppUser) async -> Void
    @Environment(\.dismiss) var dismiss
    @State private var isSaving = false
    
    @State private var showActionSheet = false
    @State private var showImagePicker = false
    @State private var imageSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var selectedImage: UIImage?
    @State private var isUploadingImage = false
    @State private var imageUploadError: String? = nil
    // Track whether user picked a new image to avoid unnecessary uploads
    @State private var hasNewImage = false

    let genders = ["Male", "Female"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Avatar") {
                    HStack {
                        Spacer()
                        VStack {
                            ZStack {
                                if let selectedImage = selectedImage {
                                    Image(uiImage: selectedImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 80, height: 80)
                                        .clipShape(Circle())
                                } else if let profileUrl = user.profileImageUrl, let url = URL(string: profileUrl) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                             .scaledToFill()
                                    } placeholder: {
                                        ProgressView()
                                    }
                                    .frame(width: 80, height: 80)
                                    .clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(Color.indigo)
                                        .frame(width: 80, height: 80)
                                    Text(user.name.prefix(1).uppercased())
                                        .font(.title.bold())
                                        .foregroundColor(.white)
                                }
                                
                                if isUploadingImage {
                                    Circle().fill(Color.black.opacity(0.5)).frame(width: 80, height: 80)
                                    ProgressView()
                                        .tint(.white)
                                }
                            }
                            
                            Button("Change Photo") {
                                showActionSheet = true
                            }
                            .font(.caption)
                            .disabled(isSaving)
                            
                            if let err = imageUploadError {
                                Text(err)
                                    .font(.caption2)
                                    .foregroundColor(.red)
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }

                Section("Basic Info") {
                    HStack {
                        Text("Name")
                        Spacer()
                        TextField("Name", text: $user.name)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Age")
                        Spacer()
                        TextField("Age", value: $user.age, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("Gender", selection: $user.gender) {
                        ForEach(genders, id: \.self) { Text($0) }
                    }
                    HStack {
                        Text("Bio")
                        Spacer()
                        TextField("Short bio", text: $user.bio)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("Lifestyle") {
                    Picker("Sleep Schedule", selection: $user.sleepSchedule) {
                        ForEach(SleepSchedule.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Picker("Cleanliness", selection: $user.cleanliness) {
                        ForEach(CleanlinessLevel.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Toggle("Smoking", isOn: $user.smoking)
                    Toggle("Pets", isOn: $user.pets)
                }

                Section {
                    HStack {
                        Text("Monthly Budget")
                        Spacer()
                        Text(user.budgetText)
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $user.budget, in: 0...AppUser.budgetLimit, step: 1000)
                        .tint(.indigo)
                        .accessibilityLabel("Monthly budget")
                        .accessibilityValue(user.budgetText)
                } header: {
                    Text("Budget")
                } footer: {
                    Text("Used to match you with roommates and shown on your profile. Slide to the left end to leave it unset.")
                }

                if let err = authViewModel.errorMessage {
                    Section {
                        Text(err)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            isSaving = true
                            imageUploadError = nil
                            // Upload new image if user picked one
                            if hasNewImage, let image = selectedImage {
                                isUploadingImage = true
                                do {
                                    let oldFileId = user.profileImageFileId
                                    let result = try await ImageKitService.shared.uploadImage(image: image)
                                    user.profileImageUrl = result.url
                                    user.profileImageFileId = result.fileId
                                    // Delete old image in background (fire & forget)
                                    if let oldId = oldFileId {
                                        Task.detached {
                                            try? await ImageKitService.shared.deleteImage(fileId: oldId)
                                        }
                                    }
                                } catch {
                                    imageUploadError = "Failed to upload image."
                                    isSaving = false
                                    isUploadingImage = false
                                    return
                                }
                                isUploadingImage = false
                            }
                            await onSave(user)
                            isSaving = false
                        }
                    } label: {
                        if isSaving && authViewModel.errorMessage == nil {
                            ProgressView()
                        } else {
                            Text("Save")
                        }
                    }
                    .disabled(isSaving && authViewModel.errorMessage == nil)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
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
                ImagePicker(selectedImage: $selectedImage, sourceType: imageSource)
            }
            .onChange(of: selectedImage) { newImage in
                if newImage != nil { hasNewImage = true }
            }
        }
    }
    
}
