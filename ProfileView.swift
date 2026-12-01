import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // ---------- Avatar, name, email ----------
                    VStack(spacing: 6) {
                        Text(String(auth.displayName.prefix(1)).uppercased())
                            .font(.system(size: 38, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 84, height: 84)
                            .background(appPurple)
                            .clipShape(Circle())
                        Text(auth.displayName)
                            .font(.title2.bold())
                            .padding(.top, 4)
                        Text(auth.email)
                            .foregroundColor(softText)
                    }
                    .padding(.top, 8)

                    // ---------- Two statistics cards ----------
                    HStack(spacing: 12) {
                        // Card 1: my items that are Available
                        VStack(spacing: 4) {
                            Image(systemName: "shippingbox")
                                .foregroundColor(appPurple)
                                .frame(width: 40, height: 40)
                                .background(appPurple.opacity(0.12))
                                .clipShape(Circle())
                            Text("\(store.availableCount(for: auth.uid))")
                                .font(.system(size: 30, weight: .bold))
                                .foregroundColor(appPurple)
                            Text("Available Items")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .cardStyle()

                        // Card 2: my favourites. Tap = open the Favourites page
                        NavigationLink {
                            FavouritesView()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: "heart.fill")
                                    .foregroundColor(appHeart)
                                    .frame(width: 40, height: 40)
                                    .background(appHeart.opacity(0.12))
                                    .clipShape(Circle())
                                Text("\(store.favouriteItems.count)")
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundColor(appPurple)
                                Text("Favourites")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .cardStyle()
                            .overlay(alignment: .topTrailing) {
                                Image(systemName: "chevron.right")
                                    .font(.footnote)
                                    .foregroundColor(.gray)
                                    .padding(14)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    // ---------- Log out ----------
                    Button {
                        auth.signOut()
                    } label: {
                        Text("Log out")
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .cardStyle()
                    }
                }
                .padding(16)
            }
            .background(AuroraBackground())
            .navigationTitle("Profile")
        }
    }
}

// Favourites page: opened from the Favourites card on the Profile page
struct FavouritesView: View {
    @EnvironmentObject var store: StoreViewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if store.favouriteItems.isEmpty {
                    EmptyText(text: "No favourites yet.\nTap the heart on an item to save it.")
                }
                ForEach(store.favouriteItems) { item in
                    ItemRow(item: item)
                }
            }
            .padding(16)
        }
        .background(AuroraBackground())
        .navigationTitle("Favourites")
        // Details page for an item tapped in this list
        .navigationDestination(for: Item.self) { item in
            ItemDetailView(item: item)
        }
    }
}
