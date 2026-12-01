import Foundation
import FirebaseFirestore

// =====================================================
// MODEL layer (MVVM) - only data, no UI code
// =====================================================

// ---------- JSON (Codable) ----------
// categories.json structure = { "categories": [ {id, name, icon}, ... ] }
struct CategoryList: Codable { let categories: [Category] }
struct Category: Codable, Identifiable {
    let id: Int          // Int data type
    let name: String     // String data type
    let icon: String     // SF Symbol name (shown in the UI)
}

// Reads categories.json and decodes it (error handling with do-catch)
enum CategoryLoader {
    // Loaded only once, then reused by every screen
    static let all: [Category] = load()

    static func load() -> [Category] {
        guard let url = Bundle.main.url(forResource: "categories", withExtension: "json") else {
            print("categories.json not found")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            let list = try JSONDecoder().decode(CategoryList.self, from: data)
            return list.categories
        } catch {
            print("JSON error:", error)
            return []
        }
    }

    // Position of a category in the list (used to pick a color). Optional + ??
    static func index(of name: String) -> Int {
        all.firstIndex { $0.name == name } ?? 0
    }

    // Icon of a category name. Optional + nil coalescing (??)
    static func icon(for name: String) -> String {
        all.first { $0.name == name }?.icon ?? "shippingbox.fill"
    }
}

// ---------- Item ----------
// Hashable is needed for NavigationLink(value:) + navigationDestination
struct Item: Identifiable, Hashable {
    var id: String
    var name: String
    var description: String
    var category: String
    var ownerId: String
    var ownerName: String
    var isAvailable: Bool      // true = Available, false = Borrowed
    var createdAt: Date
    var imageBase64: String?   // Optional photo (small JPEG saved as text in Firestore)

    init(id: String, data: [String: Any]) {
        self.id = id
        name = data["name"] as? String ?? ""
        description = data["description"] as? String ?? ""
        category = data["category"] as? String ?? "Other"
        ownerId = data["ownerId"] as? String ?? ""
        ownerName = data["ownerName"] as? String ?? ""
        isAvailable = data["isAvailable"] as? Bool ?? true
        createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        imageBase64 = data["image"] as? String
    }
}

// ---------- Request ----------
enum RequestStatus: String {
    case pending, accepted, rejected, returned

    // switch statement
    var title: String {
        switch self {
        case .pending:  return "Pending"
        case .accepted: return "Accepted"
        case .rejected: return "Rejected"
        case .returned: return "Returned"
        }
    }
}

struct BorrowRequest: Identifiable {
    var id: String
    var itemId: String
    var itemName: String
    var ownerId: String
    var borrowerId: String
    var borrowerName: String
    var requestedDays: Int     // how many days the student wants to borrow
    var status: RequestStatus
    var createdAt: Date

    init(id: String, data: [String: Any]) {
        self.id = id
        itemId = data["itemId"] as? String ?? ""
        itemName = data["itemName"] as? String ?? ""
        ownerId = data["ownerId"] as? String ?? ""
        borrowerId = data["borrowerId"] as? String ?? ""
        borrowerName = data["borrowerName"] as? String ?? ""
        requestedDays = data["requestedDays"] as? Int ?? 1
        status = RequestStatus(rawValue: data["status"] as? String ?? "pending") ?? .pending
        createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
}
