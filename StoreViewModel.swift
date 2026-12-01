import Foundation
import FirebaseFirestore

// VIEWMODEL + Cloud Firestore
// Collections:
//   "items"      -> one document per item
//   "requests"   -> one document per borrow request
//   "favourites" -> one document per (user, item) pair. Document id = "<uid>_<itemId>",
//                   so the same user can never save the same item twice.
final class StoreViewModel: ObservableObject {
    @Published var items: [Item] = []
    @Published var incoming: [BorrowRequest] = []   // requests for MY items
    @Published var mine: [BorrowRequest] = []       // requests I sent
    @Published var favouriteIds: Set<String> = []   // ids of items I saved
    @Published var isLoading = true                 // true until items are loaded
    @Published var errorMessage = ""                // shown in an alert

    private let db = Firestore.firestore()
    private var listeners: [ListenerRegistration] = []

    // ---------- READ: real-time listeners ----------
    func start(uid: String) {
        stop()
        isLoading = true

        listeners.append(
            db.collection("items").addSnapshotListener { [weak self] snap, error in
                if let error { self?.errorMessage = error.localizedDescription }
                guard let docs = snap?.documents else { return }
                self?.items = docs.map { Item(id: $0.documentID, data: $0.data()) }
                    .sorted { $0.createdAt > $1.createdAt }
                self?.isLoading = false
            })

        listeners.append(
            db.collection("requests").whereField("ownerId", isEqualTo: uid)
                .addSnapshotListener { [weak self] snap, error in
                    if let error { self?.errorMessage = error.localizedDescription }
                    guard let docs = snap?.documents else { return }
                    self?.incoming = docs.map { BorrowRequest(id: $0.documentID, data: $0.data()) }
                        .sorted { $0.createdAt > $1.createdAt }
                })

        listeners.append(
            db.collection("requests").whereField("borrowerId", isEqualTo: uid)
                .addSnapshotListener { [weak self] snap, error in
                    if let error { self?.errorMessage = error.localizedDescription }
                    guard let docs = snap?.documents else { return }
                    self?.mine = docs.map { BorrowRequest(id: $0.documentID, data: $0.data()) }
                        .sorted { $0.createdAt > $1.createdAt }
                })

        listeners.append(
            db.collection("favourites").whereField("userId", isEqualTo: uid)
                .addSnapshotListener { [weak self] snap, error in
                    if let error { self?.errorMessage = error.localizedDescription }
                    guard let docs = snap?.documents else { return }
                    var ids: Set<String> = []
                    for doc in docs {
                        ids.insert(doc.data()["itemId"] as? String ?? "")
                    }
                    self?.favouriteIds = ids
                })
    }

    func stop() {
        listeners.forEach { $0.remove() }
        listeners.removeAll()
        items = []; incoming = []; mine = []; favouriteIds = []
    }

    // One place to report Firestore write errors
    private func report(_ error: Error?) {
        if let error { errorMessage = error.localizedDescription }
    }

    // ---------- Simple counting with for-in loops ----------
    var pendingCount: Int {
        var count = 0
        for request in incoming {
            if request.status == .pending { count += 1 }
        }
        return count
    }

    // Profile card 1: how many of MY items are Available
    func availableCount(for uid: String) -> Int {
        var count = 0
        for item in items where item.ownerId == uid && item.isAvailable {
            count += 1
        }
        return count
    }

    // ---------- CREATE / UPDATE / DELETE: Item CRUD ----------
    func addItem(name: String, description: String, category: String,
                 ownerId: String, ownerName: String, image: String?) {
        var data: [String: Any] = [
            "name": name, "description": description, "category": category,
            "ownerId": ownerId, "ownerName": ownerName,
            "isAvailable": true, "createdAt": Timestamp(date: Date())
        ]
        if let image { data["image"] = image }      // photo is optional
        db.collection("items").addDocument(data: data) { [weak self] error in self?.report(error) }
    }

    // Edit: updates the SAME document (no new item is created)
    func updateItem(_ item: Item, name: String, description: String, category: String, image: String?) {
        // image == nil means "no photo" -> remove the field from the document
        let imageValue: Any = image ?? FieldValue.delete()
        db.collection("items").document(item.id).updateData([
            "name": name, "description": description, "category": category,
            "image": imageValue
        ]) { [weak self] error in self?.report(error) }
    }

    func deleteItem(_ item: Item) {
        // A lent-out item must not be deleted (the borrower still needs it)
        guard item.isAvailable else {
            errorMessage = "This item is currently borrowed, so it can't be deleted."
            return
        }
        db.collection("items").document(item.id).delete { [weak self] error in self?.report(error) }
    }

    // ---------- Favourites ----------
    func isFavourite(_ item: Item) -> Bool {
        favouriteIds.contains(item.id)
    }

    // Tap once = add, tap again = remove
    func toggleFavourite(_ item: Item, uid: String) {
        let ref = db.collection("favourites").document("\(uid)_\(item.id)")
        if isFavourite(item) {
            ref.delete { [weak self] error in self?.report(error) }
        } else {
            ref.setData([
                "userId": uid, "itemId": item.id,
                "createdAt": Timestamp(date: Date())
            ]) { [weak self] error in self?.report(error) }
        }
    }

    // Only items that still exist (a deleted item is not counted)
    var favouriteItems: [Item] {
        items.filter { favouriteIds.contains($0.id) }
    }

    // ---------- Requests ----------
    // Did I already send a pending/accepted request for this item?
    func activeRequest(for item: Item) -> BorrowRequest? {
        mine.first { $0.itemId == item.id && ($0.status == .pending || $0.status == .accepted) }
    }

    func sendRequest(for item: Item, days: Int, borrowerId: String, borrowerName: String) {
        db.collection("requests").addDocument(data: [
            "itemId": item.id, "itemName": item.name,
            "ownerId": item.ownerId,
            "borrowerId": borrowerId, "borrowerName": borrowerName,
            "requestedDays": days,
            "status": RequestStatus.pending.rawValue,
            "createdAt": Timestamp(date: Date())
        ]) { [weak self] error in self?.report(error) }
    }

    // Is the item of this request still Available?
    func isItemAvailable(_ request: BorrowRequest) -> Bool {
        items.first { $0.id == request.itemId }?.isAvailable ?? false
    }

    // Owner: Accept / Reject (works directly, no extra confirmation)
    func respond(to request: BorrowRequest, accept: Bool) {
        let requestRef = db.collection("requests").document(request.id)

        if accept {
            // An already borrowed item cannot be accepted again
            guard isItemAvailable(request) else {
                errorMessage = "This item is already borrowed."
                return
            }
            // 1) request -> Accepted
            requestRef.updateData([
                "status": RequestStatus.accepted.rawValue
            ]) { [weak self] error in self?.report(error) }
            // 2) item -> Borrowed
            db.collection("items").document(request.itemId).updateData([
                "isAvailable": false
            ]) { [weak self] error in self?.report(error) }
        } else {
            requestRef.updateData([
                "status": RequestStatus.rejected.rawValue
            ]) { [weak self] error in self?.report(error) }
        }
    }

    // Owner: item came back -> request Returned, item Available again
    func markReturned(_ request: BorrowRequest) {
        db.collection("requests").document(request.id).updateData([
            "status": RequestStatus.returned.rawValue
        ]) { [weak self] error in self?.report(error) }

        db.collection("items").document(request.itemId).updateData([
            "isAvailable": true
        ]) { [weak self] error in self?.report(error) }
    }
}
