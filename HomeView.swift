import SwiftUI

// One item row: picture, name, category, owner, status + heart button
// (also used by the Favourites page)
struct ItemRow: View {
    let item: Item

    var body: some View {
        HStack(spacing: 12) {
            // Tapping the left part opens the details page
            NavigationLink(value: item) {
                HStack(spacing: 12) {
                    ItemThumb(item: item, size: 68)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        Text("\(item.category) · \(item.ownerName)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        StatusBadge(text: item.statusText, color: item.statusColor)
                    }
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            HeartButton(item: item)
        }
        .cardStyle()
    }
}

struct HomeView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel

    @State private var searchText = ""
    @State private var selectedCategory = "All"

    // "All" + the categories read from categories.json
    var categoryNames: [String] {
        var names = ["All"]
        for category in CategoryLoader.all {
            names.append(category.name)
        }
        return names
    }

    // Other students' items, filtered by category and search text
    var visibleItems: [Item] {
        var result: [Item] = []
        for item in store.items where item.ownerId != auth.uid {
            if selectedCategory != "All" && item.category != selectedCategory { continue }
            if !searchText.isEmpty && !item.name.localizedCaseInsensitiveContains(searchText) { continue }
            result.append(item)
        }
        return result
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // ---------- Header ----------
                HStack(spacing: 10) {
                    AppLogo(size: 36)
                    Text("BorrowLoop")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(appPurple)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // ---------- Search ----------
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                    TextField("Search items", text: $searchText)
                        .autocorrectionDisabled()
                }
                .padding(12)
                .background(Color.white)
                .cornerRadius(12)
                .padding(.horizontal, 16)

                // ---------- Category chips ----------
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categoryNames, id: \.self) { name in
                            Button {
                                selectedCategory = name
                            } label: {
                                Text(name)
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(selectedCategory == name ? appPurple : Color.white)
                                    .foregroundColor(selectedCategory == name ? .white : .primary)
                                    .clipShape(Capsule())
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                // ---------- Item list ----------
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if store.isLoading {
                            ProgressView().padding(.top, 40)
                        } else if visibleItems.isEmpty {
                            EmptyText(text: "No items found")
                        } else {
                            ForEach(visibleItems) { item in
                                ItemRow(item: item)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
            .background(AuroraBackground())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Item.self) { item in
                ItemDetailView(item: item)
            }
        }
    }
}
