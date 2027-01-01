#if DEBUG
import Foundation
import FirebaseAuth
import FirebaseFirestore

/// Lets UI tests run against the local Firebase emulators instead of the live project.
/// Only in debug builds, and only when USE_FIREBASE_EMULATOR is set.
enum EmulatorSupport {
    static func connectIfRequested() {
        guard ProcessInfo.processInfo.environment["USE_FIREBASE_EMULATOR"] == "1" else { return }
        Auth.auth().useEmulator(withHost: "127.0.0.1", port: 9099)
        Firestore.firestore().useEmulator(withHost: "127.0.0.1", port: 8080)
        // Every test starts from the sign-in screen
        try? Auth.auth().signOut()
    }
}
#endif
