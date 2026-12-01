import Foundation
import FirebaseAuth

// VIEWMODEL for Firebase Authentication (Topic 7)
// ObservableObject + @Published => Views update automatically
final class AuthViewModel: ObservableObject {
    @Published var user: User?               // Current user (nil = logged out)
    @Published var errorMessage = ""
    @Published var isLoading = false
    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        user = Auth.auth().currentUser       // Current user management
        // Authentication state listener: login/logout হলে user আপনাআপনি বদলাবে
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.user = user
        }
    }

    var uid: String { user?.uid ?? "" }
    var displayName: String { user?.displayName ?? user?.email ?? "User" }
    var email: String { user?.email ?? "" }

    // ---------- Sign Up ----------
    func signUp(name: String, email: String, password: String) {
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let cleanEmail = email.trimmingCharacters(in: .whitespaces)

        guard !cleanName.isEmpty else { errorMessage = "Please enter your name"; return }
        guard !cleanEmail.isEmpty else { errorMessage = "Please enter your email"; return }
        guard password.count >= 6 else { errorMessage = "Password must be at least 6 characters"; return }

        isLoading = true
        errorMessage = ""
        Task { @MainActor in
            do {
                let result = try await Auth.auth().createUser(withEmail: cleanEmail, password: password)
                let change = result.user.createProfileChangeRequest()
                change.displayName = cleanName
                try await change.commitChanges()
                self.user = Auth.auth().currentUser
            } catch {
                self.errorMessage = self.friendlyMessage(for: error)
            }
            self.isLoading = false
        }
    }

    // ---------- Login ----------
    func signIn(email: String, password: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespaces)

        guard !cleanEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter email and password"
            return
        }

        isLoading = true
        errorMessage = ""
        Task { @MainActor in
            do {
                _ = try await Auth.auth().signIn(withEmail: cleanEmail, password: password)
            } catch {
                self.errorMessage = self.friendlyMessage(for: error)
            }
            self.isLoading = false
        }
    }

    // ---------- Logout ----------
    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Firebase Authentication error handling: error code -> simple message (switch)
    private func friendlyMessage(for error: Error) -> String {
        let code = (error as NSError).code
        switch code {
        case 17007:             return "This email is already registered."
        case 17008:             return "Please enter a valid email address."
        case 17009, 17011, 17004: return "Incorrect email or password."
        case 17026:             return "Password is too weak (minimum 6 characters)."
        case 17010:             return "Too many attempts. Please try again later."
        case 17020:             return "No internet connection. Please try again."
        case 17006:             return "Email/Password sign-in is not enabled in Firebase."
        default:                return error.localizedDescription
        }
    }
}
