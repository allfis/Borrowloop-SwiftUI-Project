# BorrowLoop

BorrowLoop is an iPhone app for lending and borrowing everyday things between people. Many of us own items we use only now and then, such as a camera, a tent, a book or a tool. BorrowLoop lets you list those items with a photo, find items that other people are willing to lend, and send a borrow request for a number of days. The owner accepts or rejects the request, and marks the item as returned when it comes back.

The app is built with **SwiftUI** and uses **Firebase Authentication** and **Cloud Firestore** as the backend.

> Final project for CSE 3218 – Mobile Computing Laboratory, Department of CSE, KUET.
> Developed by **Allfi Sharin** (Roll: 2207117).

---

## Features

- **Account:** sign up with name, email and password, log in, and log out (Firebase Authentication).
- **Home:** browse all items listed by other users in real time. Search by name and filter by category.
- **My Items:** add, edit and delete your own items. Pick a photo from the gallery with PhotosPicker.
- **Borrow requests:** send a request for a chosen number of days from the item detail screen.
- **Requests tab:** owners can accept or reject incoming requests and mark borrowed items as returned. Borrowers can see the status of the requests they sent.
- **Favourites:** tap the heart on any item to save it. The favourites list opens from the Profile tab.
- **Profile:** shows the user's name, email, number of available items and number of favourites.
- **Live updates:** every list updates by itself through Firestore snapshot listeners, so there is no need to refresh.

---

## Screenshots

<table>
  <tr>
    <td align="center"><img src="screenshots/login.png" width="220"><br><b>Login</b></td>
    <td align="center"><img src="screenshots/signup.png" width="220"><br><b>Sign Up</b></td>
    <td align="center"><img src="screenshots/home.png" width="220"><br><b>Home (All Items)</b></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/search.png" width="220"><br><b>Search</b></td>
    <td align="center"><img src="screenshots/detail.png" width="220"><br><b>Item Details</b></td>
    <td align="center"><img src="screenshots/requests.png" width="220"><br><b>Requests</b></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/myitems.png" width="220"><br><b>My Items</b></td>
    <td align="center"><img src="screenshots/add.png" width="220"><br><b>Add Item</b></td>
    <td align="center"><img src="screenshots/fav.png" width="220"><br><b>Favourites</b></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/profile.png" width="220"><br><b>Profile</b></td>
  </tr>
</table>

---

## Tech Stack

| Item | Used |
|---|---|
| Language | Swift |
| UI | SwiftUI (iOS 16.1 and above) |
| Architecture | MVVM (`ObservableObject`, `@Published`, `@StateObject`, `@EnvironmentObject`) |
| Navigation | `NavigationStack`, `TabView` (4 tabs) |
| Login | Firebase Authentication (email and password) |
| Database | Cloud Firestore |
| Photos | PhotosUI (`PhotosPicker`), stored as compressed Base64 JPEG inside Firestore |
| Category data | `categories.json`, read with `JSONDecoder` |
| IDE | Xcode on macOS |

---

## Project Structure

```
BorrowLoop-Phase2/
├── _207117App.swift      App entry point; configures Firebase and shows Login or the main tabs
├── Models.swift          Item, BorrowRequest, RequestStatus and Category models; JSON category loader
├── AuthViewModel.swift   Sign up, log in, log out and the login state listener
├── StoreViewModel.swift  Items, requests and favourites in Firestore (listen, add, update, delete)
├── LoginView.swift       One screen for both login and sign up
├── MainTabView.swift     Tab bar, shared colours and styles, photo helper and heart button
├── HomeView.swift        Item list with search bar and category chips
├── ItemDetailView.swift  Item details and the borrow request form
├── MyItemsView.swift     The user's own items and the Add / Edit item form
├── RequestsView.swift    Incoming and sent requests with Accept, Reject and Mark as Returned
├── ProfileView.swift     Profile card and the favourites list
├── categories.json       List of item categories with SF Symbol icons
└── firestore.rules       Firestore security rules
```

---

## Firestore Data Model

The app uses three collections. They are created automatically when the first document is written.

| Collection | Document ID | Fields |
|---|---|---|
| `items` | auto ID | `name`, `description`, `category`, `ownerId`, `ownerName`, `isAvailable`, `createdAt`, `image` (optional) |
| `requests` | auto ID | `itemId`, `itemName`, `ownerId`, `borrowerId`, `borrowerName`, `requestedDays`, `status`, `createdAt` |
| `favourites` | `<userId>_<itemId>` | `userId`, `itemId`, `createdAt` |

A request's `status` is one of `pending`, `accepted`, `rejected` or `returned`. The favourites document ID joins the user ID and item ID, so the same item cannot be saved twice by one user.

### Borrow flow

1. A borrower enters the number of days (a whole number, 1 or more) and sends a request → `status = pending`.
2. The owner accepts → `status = accepted` and the item's `isAvailable` becomes `false` (shown as *Borrowed*).
   An item that is already borrowed cannot be accepted again.
3. The owner rejects → `status = rejected`.
4. The item comes back and the owner taps **Mark as Returned** → `status = returned` and `isAvailable` becomes `true`.

A borrowed item cannot be deleted by its owner.

---

## Photo Handling

Firebase Storage is not used. Instead, the photo is made small and stored inside the item document:

1. **Resize:** the longest side is scaled down to 600 px, keeping the aspect ratio.
2. **Draw:** `UIGraphicsImageRenderer` draws the smaller image at scale 1.
3. **Compress:** the image is saved as JPEG at 60% quality.
4. **Convert:** the JPEG data is turned into a Base64 string and saved in the `image` field.
5. **Check:** the string must be under 700,000 characters, because a Firestore document can hold at most 1 MB.

When the list is shown, the string is decoded back to an image and kept in an `NSCache`, so scrolling stays smooth.

---

## Getting Started

### Requirements

- macOS with Xcode (iOS 16.1+ SDK)
- An iOS 16.1+ simulator or iPhone
- A Firebase project

### 1. Firebase setup (one time)

1. Create a project in the [Firebase console](https://console.firebase.google.com/) and add an **iOS app** with your bundle ID.
2. Download `GoogleService-Info.plist` and add it to the Xcode project (it is not included in this repository).
3. **Authentication → Sign-in method →** enable **Email/Password**.
4. **Firestore Database → Create database**, then open the **Rules** tab, paste the content of `firestore.rules` and press **Publish**.
5. Storage does not need to be enabled.

### 2. Xcode setup

1. Create a new SwiftUI iOS app project in Xcode (or open your existing one).
2. Add the Firebase SDK with Swift Package Manager:
   **File → Add Package Dependencies…** → `https://github.com/firebase/firebase-ios-sdk`
   and select **FirebaseAuth**, **FirebaseFirestore** and **FirebaseCore**.
3. Copy all `.swift` files and `categories.json` from this folder into the project. If a file with the same name already exists, replace it.
4. Make sure `categories.json` is ticked under **Target Membership** so it is bundled with the app.
5. If an old `NotificationManager.swift` is in the project, delete it. It is no longer used.

### 3. Run

1. **Product → Clean Build Folder** (Shift + Cmd + K).
2. Choose an iOS 16.1+ simulator and press **Run** (Cmd + R).
3. Sign up with two different accounts (for example in two simulators, or by logging out and in) to try lending and borrowing between users.

---

## Security Note

The included `firestore.rules` only checks that the user is logged in:

```
allow read, write: if request.auth != null;
```

This keeps the lab project simple, but it means any logged-in user could change any document. For real use, the rules should be tightened so that users can only edit their own items, favourites and requests.

---

## Future Improvements

- Return-date reminders for borrowers and owners
- Chat between the borrower and the owner
- Stricter Firestore security rules
- Ratings for lenders and borrowers

---

## References

- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [Firebase Authentication for Apple Platforms](https://firebase.google.com/docs/auth/ios/start)
- [Cloud Firestore for Apple Platforms](https://firebase.google.com/docs/firestore/quickstart)
- [PhotosUI Documentation](https://developer.apple.com/documentation/photosui)
