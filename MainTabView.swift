import SwiftUI

// =====================================================
// Shared design (colors + a few small helpers) + the TabView
// Kept in this file so the Xcode project structure stays the same.
// =====================================================

// Make a Color from a hex number (0xRRGGBB)
extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

// App colors (Aurora theme) - used by every screen
let appPurple = Color(hex: 0x7C3AED)
let appCyan = Color(hex: 0x06B6D4)
let appAmber = Color(hex: 0xFFB020)
let appTeal = Color(hex: 0x14C2A3)
let appHeart = Color(hex: 0x7C3AED)   // heart color (purple)
let softText = Color(hex: 0x4A4478)

// Soft Aurora background: two LinearGradients on top of each other
struct AuroraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xD2C2FA), Color(hex: 0xEEE9FF),
                                    Color(hex: 0xE8F4FF), Color(hex: 0xF3D6EA)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: [Color(hex: 0xB8EEF7).opacity(0.8), .clear],
                           startPoint: .bottomLeading, endPoint: .center)
        }
        .ignoresSafeArea()
    }
}

// Two small modifiers so every screen has the same card and input look
extension View {
    // White rounded card
    func cardStyle() -> some View {
        self.padding(14)
            .background(Color.white)
            .cornerRadius(16)
    }
    // Light gray input field
    func inputStyle() -> some View {
        self.padding(14)
            .background(Color.gray.opacity(0.12))
            .cornerRadius(10)
    }
}

// Round blue-purple logo with the sync symbol
struct AppLogo: View {
    var size: CGFloat = 72

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0x5B21B6), Color(hex: 0x0E7490)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size, height: size)
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}

// Small colored label like "Available" / "Pending"
struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

// Text shown when a list is empty
struct EmptyText: View {
    let text: String

    var body: some View {
        Text(text)
            .foregroundColor(softText)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
    }
}

// ---------- Item helpers ----------
extension Item {
    var statusText: String { isAvailable ? "Available" : "Borrowed" }
    var statusColor: Color { isAvailable ? appTeal : appAmber }
}

extension RequestStatus {
    var color: Color {
        switch self {
        case .pending:  return appAmber
        case .accepted: return appTeal
        case .rejected: return .red
        case .returned: return .gray
        }
    }
}

// Each category gets one of 4 colors
func categoryColor(_ name: String) -> Color {
    let colors = [appPurple, appCyan, appAmber, appTeal]
    return colors[CategoryLoader.index(of: name) % colors.count]
}

// ---------- Photo helpers ----------
// The item photo is stored as a small JPEG in Base64 text inside Firestore
enum PhotoTool {
    // Firestore documents are limited to 1 MB, so a photo text must stay well below that
    static let maxSize = 700_000

    // Gallery photo -> small Base64 text
    static func compress(_ data: Data) -> String? {
        guard let image = UIImage(data: data) else { return nil }

        // 1) Longest side = 600 pixels, aspect ratio stays the same
        let longest = max(image.size.width, image.size.height)
        let scale = longest > 600 ? 600 / longest : 1
        let newSize = CGSize(width: image.size.width * scale,
                             height: image.size.height * scale)

        // 2) Draw the photo in the new size (scale = 1, otherwise phones make it 3x bigger)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        let small = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }

        // 3) JPEG with 60% quality, then Base64 text
        guard let jpeg = small.jpegData(compressionQuality: 0.6) else {
            return nil
        }
        return jpeg.base64EncodedString()
    }

    static func image(fromBase64 text: String?) -> UIImage? {
        guard let text, let data = Data(base64Encoded: text) else { return nil }
        return UIImage(data: data)
    }
}

private let photoCache = NSCache<NSString, UIImage>()

extension Item {
    // Decoded photo (cached, so scrolling stays smooth)
    var photo: UIImage? {
        guard let imageBase64 else { return nil }
        let key = "\(id)-\(imageBase64.count)" as NSString
        if let cached = photoCache.object(forKey: key) { return cached }
        guard let image = PhotoTool.image(fromBase64: imageBase64) else { return nil }
        photoCache.setObject(image, forKey: key)
        return image
    }
}

// Small square picture: the photo if the item has one, otherwise a colored category icon
struct ItemThumb: View {
    let item: Item
    var size: CGFloat = 64

    var body: some View {
        if let photo = item.photo {
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipped()
                .cornerRadius(12)
        } else {
            Image(systemName: CategoryLoader.icon(for: item.category))
                .font(.system(size: size * 0.42))
                .foregroundColor(categoryColor(item.category))
                .frame(width: size, height: size)
                .background(categoryColor(item.category).opacity(0.15))
                .cornerRadius(12)
        }
    }
}

// Big picture for the Item Details page
struct ItemImage: View {
    let item: Item
    var height: CGFloat = 170

    var body: some View {
        ZStack {
            categoryColor(item.category).opacity(0.18)
            if let photo = item.photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: CategoryLoader.icon(for: item.category))
                    .font(.system(size: height * 0.4))
                    .foregroundColor(categoryColor(item.category))
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipped()
        .cornerRadius(16)
    }
}

// Heart button: tap = add to favourites, tap again = remove
// Used on the Home cards, the Item Details page and the Favourites page
struct HeartButton: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel
    let item: Item

    var body: some View {
        let isFavourite = store.isFavourite(item)
        Button {
            store.toggleFavourite(item, uid: auth.uid)
        } label: {
            Image(systemName: isFavourite ? "heart.fill" : "heart")
                .font(.system(size: 18))
                .foregroundColor(isFavourite ? appHeart : appPurple)
                .frame(width: 38, height: 38)
                .background(Color.white)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color(hex: 0xE8E2F8), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

// =====================================================
// Main screen with 4 tabs
// =====================================================
struct MainTabView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel

    @State private var showError = false     // true = show the error alert

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
            MyItemsView()
                .tabItem { Label("My Items", systemImage: "shippingbox") }
            RequestsView()
                .tabItem { Label("Requests", systemImage: "arrow.left.arrow.right") }
                .badge(store.pendingCount)          // red number = pending requests
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person") }
        }
        .tint(appPurple)
        .toolbarBackground(Color.white, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .onAppear { store.start(uid: auth.uid) }      // start Firestore listeners
        .onDisappear { store.stop() }                 // stop them after logout
        // When the store gets a new error message, show the alert
        .onChange(of: store.errorMessage) { newMessage in
            showError = !newMessage.isEmpty
        }
        .alert("Something went wrong", isPresented: $showError) {
            Button("OK") { store.errorMessage = "" }  // clear it so the next error shows too
        } message: {
            Text(store.errorMessage)
        }
    }
}
