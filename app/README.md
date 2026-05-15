# Smart Spice

Flutter app for a spice agriculture workflow (disease detection, price prediction, and live auctions).

## Firebase (Firestore) setup

This project uses **Cloud Firestore** as its database.

1) Create a Firebase project in the Firebase Console

2) Add your apps
   - Android: register the Android app id (from `android/app/src/main/AndroidManifest.xml`)
   - iOS: register the iOS bundle id (from Xcode Runner target)

3) Download and place config files
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`

4) Android Gradle wiring
   - Ensure `android/build.gradle` has the Google Services classpath
   - Ensure `android/app/build.gradle` applies `com.google.gms.google-services`

5) Run
```bash
flutter pub get
flutter run
```

### Firestore collections

`auctions` (used by the Auction screen)
- `title` (String)
- `startPrice` (number, in LKR)
- `currentBid` (number, in LKR)
- `reservePrice` (number, in LKR)
- `bidIncrement` (number, in LKR)
- `unit` (String, e.g. `kg`)
- `startAt` (Timestamp)
- `endAt` (Timestamp)
- `status` (String: `scheduled | live | ended`)
- `highestBidderUid` (String?)
- `winnerUid` (String?)
- `winningBid` (number?)
- `updatedAt` (Timestamp)

`auctions/{auctionId}/bids` (append-only bid log)
- `amount` (number)
- `bidderUid` (String)
- `bidderEmail` (String?)
- `createdAt` (Timestamp)

The app will auto-seed a sample auction item if the collection is empty.

### Firestore rules

This repo includes a starter rules file at `smart_spice_fullstack/firestore.rules`.
Publish it in Firebase Console (Firestore → Rules) before testing bidding.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
