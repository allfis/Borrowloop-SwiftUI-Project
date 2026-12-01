# BorrowLoop - Phase 2 (final code)

## Xcode-e ki korbe
1. Xcode-er project folder-e ei 11ta file-er proti ta purono file-er upor replace koro
   (same naam, same jayga): AuthViewModel, HomeView, ItemDetailView, LoginView, MainTabView,
   MyItemsView, Models, ProfileView, RequestsView, StoreViewModel, _207117App, categories.json.
   (Notun file add korte hobe na.)
2. NotificationManager.swift ke Xcode theke delete koro (Delete -> Move to Trash).
   Ar kothao eta use hoy na.
3. Run: iOS 16.1+ simulator ba iPhone. Clean Build Folder (Shift+Cmd+K), then Run.

## Firebase setup (ekbar)
- Authentication -> Sign-in method -> Email/Password ON
- Firestore Database -> Create database -> Rules tab-e firestore.rules-er content paste -> Publish
- Collections nijei toiri hobe: items, requests, favourites
- Storage lagbe na (photo Base64 hishebe Firestore-e thake)

## Firestore data
- items:      name, description, category, ownerId, ownerName, isAvailable, createdAt, image (optional)
- requests:   itemId, itemName, ownerId, borrowerId, borrowerName, requestedDays, status, createdAt
- favourites: document id = "<uid>_<itemId>", fields: userId, itemId, createdAt
