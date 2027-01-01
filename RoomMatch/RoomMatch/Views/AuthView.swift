import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isLogin = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var age = ""
    @State private var gender = ""
    @State private var isSendingReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                ZStack {
                    Color.indigo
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
                    .onChange(of: isLogin) {
                        authViewModel.errorMessage = nil
                        authViewModel.infoMessage = nil
                    }

                    // Form
                    VStack(spacing: 16) {
                        if !isLogin {
                            RMTextField(label: "Full Name", text: $name, icon: "person")
                            RMTextField(label: "Age", text: $age, icon: "calendar", keyboard: .numberPad)
                            GenderField(gender: $gender)
                        }

                        RMTextField(label: "Email", text: $email, icon: "envelope", keyboard: .emailAddress)
                        RMTextField(label: "Password", text: $password, icon: "lock", isSecure: true)

                        if isLogin {
                            Button("Forgot password?") {
                                Task {
                                    isSendingReset = true
                                    await authViewModel.resetPassword(email: email)
                                    isSendingReset = false
                                }
                            }
                            .font(.subheadline)
                            .foregroundColor(.indigo)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .disabled(isSendingReset || authViewModel.isAuthenticating)
                        }
                    }

                    // Error
                    if let err = authViewModel.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }

                    if let info = authViewModel.infoMessage {
                        Text(info)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    // Action button
                    Button {
                        Task { await handleAction() }
                    } label: {
                        HStack(spacing: 10) {
                            if authViewModel.isAuthenticating {
                                AuthButtonLoadingDots()
                            }

                            Text(authViewModel.isAuthenticating
                                 ? (isLogin ? "Signing In..." : "Creating Account...")
                                 : (isLogin ? "Sign In" : "Create Account"))
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.indigo)
                        .cornerRadius(14)
                        .animation(.easeInOut(duration: 0.2), value: authViewModel.isAuthenticating)
                    }
                    .disabled(authViewModel.isAuthenticating)
                    .accessibilityIdentifier("submitAuth")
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
            guard let ageInt = Int(age), !name.isEmpty, !gender.isEmpty else {
                authViewModel.errorMessage = "Please fill in all fields"
                return
            }
            let newUser = AppUser(name: name, age: ageInt, gender: gender)
            await authViewModel.signUp(email: email, password: password, user: newUser)
        }
    }
}

private struct AuthButtonLoadingDots: View {
    @State private var animate = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(0.95))
                    .frame(width: 6, height: 6)
                    .scaleEffect(animate ? 0.65 : 1)
                    .opacity(animate ? 0.45 : 1)
                    .animation(
                        .easeInOut(duration: 0.55)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.12),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
        .onDisappear { animate = false }
        .frame(width: 26, height: 12)
    }
}

/// Starts empty: people are matched by gender, so a wrong default would matter.
struct GenderField: View {
    @Binding var gender: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.2")
                .foregroundColor(.secondary)
                .frame(width: 20)
            Text("Gender")
                .foregroundColor(.secondary)
            Spacer()
            Picker("Gender", selection: $gender) {
                if gender.isEmpty { Text("Select").tag("") }
                ForEach(["Male", "Female"], id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityIdentifier("genderPicker")
        }
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(12)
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
