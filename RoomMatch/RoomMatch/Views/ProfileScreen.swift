import SwiftUI
import CoreLocation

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

// MARK: - Header

struct ProfileHeaderView: View {
    let user: AppUser

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.indigo, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 90, height: 90)
                Text(user.name.prefix(1).uppercased())
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            .shadow(color: .indigo.opacity(0.4), radius: 10, y: 4)

            Text(user.name)
                .font(.title2.bold())

            Text("\(user.age) • \(user.gender)")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if !user.bio.isEmpty {
                Text(user.bio)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .padding(.top, 20)
    }
}

// MARK: - Info Section

struct ProfileInfoSection: View {
    let user: AppUser

    var body: some View {
        VStack(spacing: 12) {
            ProfileInfoCard(title: "Lifestyle") {
                InfoRow(icon: "moon.zzz.fill", label: "Sleep", value: user.sleepSchedule.rawValue, color: .indigo)
                InfoRow(icon: "sparkles", label: "Cleanliness", value: user.cleanliness.rawValue, color: .blue)
                InfoRow(icon: "flame.fill", label: "Smoking", value: user.smoking ? "Yes" : "No", color: user.smoking ? .orange : .green)
                InfoRow(icon: "pawprint.fill", label: "Pets", value: user.pets ? "Yes" : "No", color: user.pets ? .brown : .green)
            }

            ProfileInfoCard(title: "Budget & Location") {
                InfoRow(icon: "dollarsign.circle.fill", label: "Budget", value: "$\(Int(user.budget))/mo", color: .green)
                InfoRow(icon: "location.fill", label: "Coordinates", value: String(format: "%.3f, %.3f", user.latitude, user.longitude), color: .red)
            }
        }
        .padding(.horizontal, 20)
    }
}

struct ProfileInfoCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.caption.bold())
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content
            }
            .background(Color(.systemBackground))
            .cornerRadius(14)
            .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
        }
    }
}

struct InfoRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 28)
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.bold())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        Divider().padding(.leading, 52)
    }
}

// MARK: - Edit Profile Sheet

struct EditProfileSheet: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State var user: AppUser
    var onSave: (AppUser) async -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var locationManager = LocationManager.shared
    @State private var isSaving = false

    let genders = ["Male", "Female", "Non-binary", "Prefer not to say"]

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

                Section("Budget") {
                    HStack {
                        Text("Monthly Budget")
                        Spacer()
                        Text("$\(Int(user.budget))")
                            .bold()
                    }
                    Slider(value: $user.budget, in: 100...5000, step: 50)
                        .accentColor(.indigo)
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

Section("Location") {
                    MapPicker(selection: Binding<CLLocationCoordinate2D?>(
                        get: { CLLocationCoordinate2D(latitude: user.latitude, longitude: user.longitude) },
                        set: {
                            if let coord = $0 {
                                user.latitude = coord.latitude
                                user.longitude = coord.longitude
                            }
                        }
                    ))
                    .frame(height: 200)
                    
                    Button {
                        if let loc = locationManager.userLocation {
                            user.latitude = loc.latitude
                            user.longitude = loc.longitude
                        }
                    } label: {
                        Label("Use Current Location", systemImage: "location.fill")
                    }
                    
                    Text(String(format: "Selected: %.4f, %.4f", user.latitude, user.longitude))
                        .font(.caption)
                        .foregroundColor(.secondary)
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
            .onAppear { locationManager.requestPermission() }
        }
    }
}
