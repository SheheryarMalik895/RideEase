# RideEase

A real-time ride booking app for riders and captains, built with Flutter and Firebase.

## What it does

**Riders**
- Live location, place search, popular places nearby and real road routes on a map
- Four ride types, with a fare the rider can raise or lower before asking
- Live view of the captain on the way and during the trip
- Pay by hand, by transfer or from the in-app wallet, then rate the captain

**Captains** (Profile > Drive with RideEase)
- Register a vehicle, go online and receive nearby requests with the rider's fare
- Accept, pick up, start and end the trip; the rider's app follows every step
- Confirm cash, or get wallet payments credited to their own wallet

Light and dark mode. Sign in with email or Google.

## Built with

Flutter, GetX, Firebase Auth and Cloud Firestore, flutter_map with OpenStreetMap
tiles, Photon for place search and OSRM for routes.

## Run it

```sh
flutter pub get
flutter run
```

Build an Android app:

```sh
flutter build apk --release
```

The app uses the Firebase project in `android/app/google-services.json` and
`lib/app/data/services/firebase_options.dart`. To use your own project, replace both
(`flutterfire configure`), turn on Email and Google sign-in, and publish the rules:

```sh
firebase deploy --only firestore:rules
```

## Tests

```sh
flutter test
```

`test/preview_app.dart` runs the whole app on sample data, without Firebase.

## Structure

| Folder | Contents |
|---|---|
| `lib/app` | Routes, bindings and the main controllers (auth, booking, captain, profile) |
| `lib/core` | Theme, shared widgets, map and Firebase services, ride data |
| `lib/presentation` | Screens |
| `firestore.rules` | Who may read and change what on the server |
| `test` | Unit, widget and rider + captain tests |

## Not ready for the public yet

- The wallet is in test mode and moves no real money. Real payments need a payment
  gateway and a server.
- Captains are not verified.
- No push notifications while the app is fully closed.
- The map, search and route services are free community servers, not meant for heavy use.
- Release builds are signed with the debug key and use the ID `com.example.rideease`.
