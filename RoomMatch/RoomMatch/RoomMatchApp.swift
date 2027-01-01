import SwiftUI
import Firebase

@main
struct RoomMatchApp: App {
    @StateObject private var authViewModel = AuthViewModel()

    init() {
        FirebaseApp.configure()
        #if DEBUG
        EmulatorSupport.connectIfRequested()
        #endif
        FirebaseService.shared.configureNetworkAwareness()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isLoading {
                SplashView()
            } else if authViewModel.currentUser != nil {
                MainTabView()
            } else if authViewModel.needsProfileSetup {
                CompleteProfileView()
            } else {
                AuthView()
            }
        }
        .animation(.easeInOut, value: authViewModel.currentUser?.id)
    }
}

// MARK: - Complete Profile (shown when Auth account exists but no Firestore document)

struct CompleteProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var name = ""
    @State private var age = ""
    @State private var gender = "Male"

    let genders = ["Male", "Female"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 60))
                            .foregroundColor(.indigo)
                        Text("Complete Your Profile")
                            .font(.title2.bold())
                        Text("Your account was created. Please fill in your details to continue.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    VStack(spacing: 16) {
                        RMTextField(label: "Full Name", text: $name, icon: "person")
                        RMTextField(label: "Age", text: $age, icon: "calendar", keyboard: .numberPad)
                        Picker("Gender", selection: $gender) {
                            ForEach(genders, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.menu)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }

                    if let err = authViewModel.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        Task {
                            guard let ageInt = Int(age), !name.isEmpty else {
                                authViewModel.errorMessage = "Please fill in all fields"
                                return
                            }
                            await authViewModel.completeProfileSetup(name: name, age: ageInt, gender: gender)
                        }
                    } label: {
                        Text("Save & Continue")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.indigo)
                            .cornerRadius(14)
                    }
                    .disabled(name.isEmpty || age.isEmpty)

                    Button(role: .destructive) {
                        authViewModel.signOut()
                    } label: {
                        Text("Cancel & Sign Out")
                            .font(.subheadline)
                            .foregroundColor(.red)
                    }
                }
                .padding(24)
            }
            .navigationTitle("Profile Setup")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
