import SwiftUI
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseApp.configure()      // connect the app to Firebase
        return true
    }
}

@main
struct _207117App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var auth = AuthViewModel()     // login state
    @StateObject private var store = StoreViewModel()   // items, requests, favourites

    var body: some Scene {
        WindowGroup {
            // Logged in -> main tabs, otherwise -> login screen
            if auth.user != nil {
                MainTabView()
                    .environmentObject(auth)
                    .environmentObject(store)
                    .preferredColorScheme(.light)
            } else {
                LoginView()
                    .environmentObject(auth)
                    .preferredColorScheme(.light)
            }
        }
    }
}
