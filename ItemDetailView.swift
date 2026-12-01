import SwiftUI

struct ItemDetailView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel
    let item: Item

    @State private var daysText = ""      // what the student types
    @State private var daysError = ""     // validation message

    // Always show the latest version of this item from the store
    var current: Item {
        store.items.first { $0.id == item.id } ?? item
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ItemImage(item: current, height: 170)

                // ---------- Name + heart ----------
                HStack {
                    Text(current.name)
                        .font(.system(size: 28, weight: .bold))
                    Spacer()
                    HeartButton(item: current)
                }
                HStack(spacing: 8) {
                    StatusBadge(text: current.category, color: appPurple)
                    StatusBadge(text: current.statusText, color: current.statusColor)
                    Spacer()
                }

                // ---------- Description ----------
                VStack(alignment: .leading, spacing: 4) {
                    Text("DESCRIPTION").font(.caption.bold()).foregroundColor(.secondary)
                    Text(current.description.isEmpty ? "No description" : current.description)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                // ---------- Owner ----------
                HStack(spacing: 12) {
                    Text(String(current.ownerName.prefix(1)).uppercased())
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(appPurple)
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("OWNER").font(.caption.bold()).foregroundColor(.secondary)
                        Text(current.ownerName).font(.headline)
                    }
                    Spacer()
                }
                .cardStyle()

                requestCard
            }
            .padding(16)
        }
        .background(AuroraBackground())
        .navigationBarTitleDisplayMode(.inline)
    }

    // ---------- Borrow request card ----------
    var requestCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if current.ownerId == auth.uid {
                Text("This is your item.").foregroundColor(.secondary)
            } else if let request = store.activeRequest(for: current) {
                // I already asked for this item
                Text("Your request: \(request.status.title) (\(request.requestedDays) days)")
                    .font(.headline)
                    .foregroundColor(request.status.color)
            } else if !current.isAvailable {
                Text("This item is currently borrowed.").foregroundColor(.secondary)
            } else {
                Text("Borrow for (days)").font(.caption.bold())
                TextField("e.g. 5", text: $daysText)
                    .keyboardType(.numberPad)
                    .inputStyle()
                if !daysError.isEmpty {
                    Text(daysError).font(.footnote).foregroundColor(.red)
                }
                Button {
                    sendRequest()
                } label: {
                    Text("Send Borrow Request")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(appPurple)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    // Days must be a whole number bigger than 0
    func sendRequest() {
        let text = daysText.trimmingCharacters(in: .whitespaces)
        guard let days = Int(text), days > 0 else {
            daysError = "Please enter a whole number of days (1 or more)."
            return
        }
        daysError = ""
        store.sendRequest(for: current, days: days,
                          borrowerId: auth.uid, borrowerName: auth.displayName)
        daysText = ""
    }
}
