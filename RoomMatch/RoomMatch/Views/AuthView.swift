import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isLogin = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var age = ""
    @State private var gender = "Male"
    @State private var isLoading = false

    let genders = ["Male", "Female", "Non-binary", "Prefer not to say"]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                ZStack {
                    LinearGradient(
                        colors: [Color.indigo, Color.purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()

                    VStack(spacing: 12) {
                        Image(systemName: "house.and.flag.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.white)
                        Text("RoomMatch")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Find your perfect roommate")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.vertical, 48)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 24) {
                    // Toggle
                    Picker("Mode", selection: $isLogin) {
                        Text("Sign In").tag(true)
                        Text("Register").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .padding(.top, 8)

                    // Form
                    VStack(spacing: 16) {
                        if !isLogin {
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

                        RMTextField(label: "Email", text: $email, icon: "envelope", keyboard: .emailAddress)
                        RMTextField(label: "Password", text: $password, icon: "lock", isSecure: true)
                    }

                    // Error
                    if let err = authViewModel.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }

                    // Action button
                    Button {
                        Task { await handleAction() }
                    } label: {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView().tint(.white)
                            }
                            Text(isLogin ? "Sign In" : "Create Account")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(LinearGradient(colors: [.indigo, .purple], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(14)
                    }
                    .disabled(authViewModel.isLoading)
                }
                .padding(24)
            }
        }
        .ignoresSafeArea(edges: .top)
    }

    func handleAction() async {
        if isLogin {
            await authViewModel.signIn(email: email, password: password)
        } else {
            guard let ageInt = Int(age), !name.isEmpty else {
                authViewModel.errorMessage = "Please fill in all fields"
                return
            }
            let newUser = AppUser(name: name, age: ageInt, gender: gender)
            await authViewModel.signUp(email: email, password: password, user: newUser)
        }
    }
}

struct RMTextField: View {
    var label: String
    @Binding var text: String
    var icon: String
    var keyboard: UIKeyboardType = .default
    var isSecure = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            if isSecure {
                SecureField(label, text: $text)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            } else {
                TextField(label, text: $text)
                    .keyboardType(keyboard)
                    .autocapitalization(keyboard == .emailAddress ? .none : .words)
                    .disableAutocorrection(keyboard == .emailAddress)
            }
        }
        .padding(14)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}
