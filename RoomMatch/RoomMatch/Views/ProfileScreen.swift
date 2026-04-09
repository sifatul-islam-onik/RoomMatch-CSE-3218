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

    let genders = ["Male", "Female"]

    var body: some View {
        NavigationStack {
            Form {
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
        }
    }
}
