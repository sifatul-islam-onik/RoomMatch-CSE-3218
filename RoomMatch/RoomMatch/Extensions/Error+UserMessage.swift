import Foundation
import FirebaseAuth
import FirebaseFirestore

extension Error {
    /// Plain wording for the Firebase errors people actually run into.
    var userMessage: String {
        let error = self as NSError
        switch (error.domain, error.code) {
        case (FirestoreErrorDomain, FirestoreErrorCode.unavailable.rawValue),
             ("FIRAuthErrorDomain", AuthErrorCode.networkError.rawValue):
            return "RoomMatch can't connect. Check your internet connection and try again."
        case ("FIRAuthErrorDomain", AuthErrorCode.invalidCredential.rawValue),
             ("FIRAuthErrorDomain", AuthErrorCode.wrongPassword.rawValue),
             ("FIRAuthErrorDomain", AuthErrorCode.userNotFound.rawValue):
            return "Wrong email or password."
        default:
            return localizedDescription
        }
    }
}
