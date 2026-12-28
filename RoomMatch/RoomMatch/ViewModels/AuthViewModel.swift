import Foundation
import FirebaseAuth
import Combine
import CoreLocation

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var currentUser: AppUser?
    @Published var isLoading = true
    @Published var isAuthenticating = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?
    /// True when Firebase Auth is signed in but no Firestore profile exists yet
    @Published var needsProfileSetup = false
    private(set) var pendingUID: String?

    private var authHandle: AuthStateDidChangeListenerHandle?

    init() {
        listenToAuthState()
    }

    deinit {
        if let handle = authHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    private func listenToAuthState() {
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                if let uid = user?.uid {
                    await self?.loadUser(uid: uid)
                } else {
                    self?.currentUser = nil
                    self?.needsProfileSetup = false
                    self?.pendingUID = nil
                    self?.isLoading = false
                    // Don't carry one account's pin over to the next
                    LocationManager.shared.searchCenter = nil
                    LocationManager.shared.lastMapPosition = nil
                }
            }
        }
    }

    func loadUser(uid: String) async {
        do {
            if let user = try await FirebaseService.shared.fetchUser(uid: uid) {
                currentUser = user
                needsProfileSetup = false
                pendingUID = nil
            } else {
                // Auth account exists but no Firestore profile — prompt setup
                pendingUID = uid
                needsProfileSetup = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func signIn(email: String, password: String) async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        errorMessage = nil
        infoMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let uid = try await FirebaseService.shared.signIn(email: trimmedEmail, password: trimmedPassword)
            await loadUser(uid: uid)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signUp(email: String, password: String, user: AppUser) async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        errorMessage = nil
        infoMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let uid = try await FirebaseService.shared.signUp(email: trimmedEmail, password: trimmedPassword)
            var newUser = user
            newUser.id = uid
            try await FirebaseService.shared.saveUser(newUser)
            currentUser = newUser
            needsProfileSetup = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resetPassword(email: String) async {
        errorMessage = nil
        infoMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            errorMessage = "Enter your email above, then tap Forgot password again."
            return
        }

        do {
            try await FirebaseService.shared.sendPasswordReset(email: trimmedEmail)
        } catch {
            // Don't reveal whether an email is registered
            guard (error as NSError).code == AuthErrorCode.userNotFound.rawValue else {
                errorMessage = error.localizedDescription
                return
            }
        }
        infoMessage = "If an account exists for \(trimmedEmail), a reset link is on its way. Check your spam folder too."
    }

    /// Called when user has an Auth account but no Firestore profile (orphaned account)
    func completeProfileSetup(name: String, age: Int, gender: String) async {
        guard let uid = pendingUID else { return }
        errorMessage = nil
        var newUser = AppUser(name: name, age: age, gender: gender)
        newUser.id = uid
        do {
            try await FirebaseService.shared.saveUser(newUser)
            currentUser = newUser
            needsProfileSetup = false
            pendingUID = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        errorMessage = nil
        do {
            try FirebaseService.shared.signOut()
            currentUser = nil
            needsProfileSetup = false
            pendingUID = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves the map pin as the user's location, or clears it when nil.
    /// Returns false if the change could not be saved.
    func updateLocation(_ coordinate: CLLocationCoordinate2D?) async -> Bool {
        guard var user = currentUser else { return false }
        // 0,0 means "no location" throughout the app
        user.latitude = coordinate?.latitude ?? 0
        user.longitude = coordinate?.longitude ?? 0
        currentUser = user
        do {
            try await FirebaseService.shared.updateUserLocation(
                uid: user.id,
                latitude: user.latitude,
                longitude: user.longitude
            )
            return true
        } catch {
            return false
        }
    }

    func updateProfile(_ user: AppUser) async {
        errorMessage = nil
        do {
            try await FirebaseService.shared.saveUser(user)
            currentUser = user
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        do {
            try await FirebaseService.shared.syncOwnerDetails(of: user)
        } catch {
            errorMessage = "Your profile was saved, but your posted rooms could not be updated. Please save again."
        }
    }
}
