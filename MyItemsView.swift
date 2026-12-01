import SwiftUI
import PhotosUI

struct MyItemsView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel

    @State private var showAdd = false             // Add sheet
    @State private var itemToEdit: Item?           // Edit sheet (nil = closed)
    @State private var itemToDelete: Item?         // item waiting for delete confirmation
    @State private var showDeleteDialog = false

    // Only my own items
    var myItems: [Item] {
        store.items.filter { $0.ownerId == auth.uid }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    if myItems.isEmpty {
                        EmptyText(text: "You have not added any items yet.\nTap + to add one.")
                    }
                    ForEach(myItems) { item in
                        HStack(spacing: 12) {
                            ItemThumb(item: item, size: 64)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name).font(.headline)
                                Text(item.category).font(.subheadline).foregroundColor(.secondary)
                                StatusBadge(text: item.statusText, color: item.statusColor)
                            }
                            Spacer()
                            VStack(spacing: 6) {
                                Button("Edit") { itemToEdit = item }
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(appPurple)
                                    .padding(.horizontal, 16).padding(.vertical, 7)
                                    .background(appPurple.opacity(0.12))
                                    .clipShape(Capsule())

                                Button("Delete") {
                                    itemToDelete = item
                                    showDeleteDialog = true
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(item.isAvailable ? .red : .gray)
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background((item.isAvailable ? Color.red : Color.gray).opacity(0.12))
                                .clipShape(Capsule())
                                .disabled(!item.isAvailable)     // borrowed items can't be deleted
                            }
                            .buttonStyle(.borderless)
                        }
                        .cardStyle()
                    }
                    if !myItems.isEmpty {
                        Text("Borrowed items cannot be deleted")
                            .font(.footnote)
                            .foregroundColor(softText)
                    }
                }
                .padding(16)
            }
            .background(AuroraBackground())
            .navigationTitle("My Items")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                    .tint(appPurple)
                }
            }
            .sheet(isPresented: $showAdd) { AddEditItemView() }
            .sheet(item: $itemToEdit) { item in AddEditItemView(editing: item) }
            .confirmationDialog("Delete this item?", isPresented: $showDeleteDialog,
                                titleVisibility: .visible, presenting: itemToDelete) { item in
                Button("Delete \(item.name)", role: .destructive) { store.deleteItem(item) }
            }
        }
    }
}

// One form for both Add and Edit. editing == nil -> Add, otherwise Edit
struct AddEditItemView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var store: StoreViewModel
    var editing: Item?

    @State private var name: String
    @State private var desc: String
    @State private var category: String
    @State private var photoBase64: String?          // current photo (nil = no photo)
    @State private var pickerItem: PhotosPickerItem? // photo chosen in the gallery
    @State private var photoError = ""

    // When editing, the form starts with the existing item information
    init(editing: Item? = nil) {
        self.editing = editing
        _name = State(initialValue: editing?.name ?? "")
        _desc = State(initialValue: editing?.description ?? "")
        _category = State(initialValue: editing?.category ?? CategoryLoader.all.first?.name ?? "Other")
        _photoBase64 = State(initialValue: editing?.imageBase64)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {

                    // ---------- Photo ----------
                    VStack(spacing: 10) {
                        if let preview = PhotoTool.image(fromBase64: photoBase64) {
                            Image(uiImage: preview)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 150)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .cornerRadius(12)
                        }
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(photoBase64 == nil ? "Choose Photo" : "Change Photo",
                                  systemImage: "photo")
                                .fontWeight(.semibold)
                                .foregroundColor(appPurple)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, photoBase64 == nil ? 40 : 4)
                        }
                        if photoBase64 != nil {
                            Button("Remove Photo", role: .destructive) {
                                photoBase64 = nil
                                pickerItem = nil
                            }
                            .font(.subheadline)
                        }
                        if !photoError.isEmpty {
                            Text(photoError).font(.footnote).foregroundColor(.red)
                        }
                    }
                    .cardStyle()

                    // ---------- Details ----------
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Item name").font(.caption.bold())
                        TextField("e.g. Scientific Calculator", text: $name)
                            .inputStyle()

                        Text("Category").font(.caption.bold()).padding(.top, 4)
                        // Categories come from categories.json
                        Picker("Category", selection: $category) {
                            ForEach(CategoryLoader.all) { c in
                                Text(c.name).tag(c.name)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(appPurple)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .inputStyle()

                        Text("Description").font(.caption.bold()).padding(.top, 4)
                        TextField("Short description", text: $desc, axis: .vertical)
                            .lineLimit(3...6)
                            .inputStyle()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()

                    // ---------- Save ----------
                    Button {
                        save()
                    } label: {
                        Text(editing == nil ? "Save Item" : "Update Item")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .background(appPurple.opacity(canSave ? 1 : 0.4))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!canSave)
                }
                .padding(16)
            }
            .background(AuroraBackground())
            .navigationTitle(editing == nil ? "Add Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .tint(appPurple)
        // When a photo is picked: load it, make it small, check its size
        .onChange(of: pickerItem) { newItem in
            guard let newItem else { return }
            Task { @MainActor in
                do {
                    guard let data = try await newItem.loadTransferable(type: Data.self),
                          let small = PhotoTool.compress(data) else {
                        photoError = "Could not use this photo. Try another one."
                        return
                    }
                    if small.count > PhotoTool.maxSize {
                        photoError = "This photo is too large. Please choose a smaller one."
                        return
                    }
                    photoBase64 = small
                    photoError = ""
                } catch {
                    photoError = error.localizedDescription
                }
            }
        }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func save() {
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let cleanDesc = desc.trimmingCharacters(in: .whitespacesAndNewlines)
        if let editing {
            store.updateItem(editing, name: cleanName, description: cleanDesc,
                             category: category, image: photoBase64)
        } else {
            store.addItem(name: cleanName, description: cleanDesc, category: category,
                          ownerId: auth.uid, ownerName: auth.displayName, image: photoBase64)
        }
        dismiss()
    }
}
