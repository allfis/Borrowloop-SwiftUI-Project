import SwiftUI

// Incoming borrow requests for MY items
struct RequestsView: View {
    @EnvironmentObject var store: StoreViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if store.incoming.isEmpty {
                        EmptyText(text: "No borrow requests yet.")
                    }
                    ForEach(store.incoming) { request in
                        VStack(alignment: .leading, spacing: 10) {
                            // ---------- Requester + status ----------
                            HStack(spacing: 10) {
                                Text(String(request.borrowerName.prefix(1)).uppercased())
                                    .font(.subheadline.bold())
                                    .foregroundColor(.white)
                                    .frame(width: 34, height: 34)
                                    .background(appPurple)
                                    .clipShape(Circle())
                                Text(request.borrowerName).font(.headline)
                                Spacer()
                                StatusBadge(text: request.status.title, color: request.status.color)
                            }

                            // ---------- Item + days ----------
                            Text("\(request.itemName) · \(request.requestedDays) days")
                                .foregroundColor(.primary)

                            // ---------- Buttons ----------
                            actions(for: request)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                    }
                }
                .padding(16)
            }
            .background(AuroraBackground())
            .navigationTitle("Requests")
        }
    }

    // Buttons depend on the request status (switch)
    @ViewBuilder
    func actions(for request: BorrowRequest) -> some View {
        switch request.status {
        case .pending:
            let canAccept = store.isItemAvailable(request)
            HStack(spacing: 10) {
                Button("Reject") { store.respond(to: request, accept: false) }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.red)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background(Color.red.opacity(0.12))
                    .clipShape(Capsule())

                Button("Accept") { store.respond(to: request, accept: true) }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(canAccept ? appPurple : .gray)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background((canAccept ? appPurple : Color.gray).opacity(0.12))
                    .clipShape(Capsule())
                    .disabled(!canAccept)

                if !canAccept {
                    Text("Item already borrowed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .buttonStyle(.borderless)
        case .accepted:
            // The item is lent out. When it comes back, the owner marks it returned.
            Button("Mark as Returned") { store.markReturned(request) }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(appPurple)
                .padding(.horizontal, 16).padding(.vertical, 7)
                .background(appPurple.opacity(0.12))
                .clipShape(Capsule())
                .buttonStyle(.borderless)
        case .rejected, .returned:
            EmptyView()
        }
    }
}
