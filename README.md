# Inventory Management

[![CI](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml/badge.svg)](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml)

A mobile app built with **Flutter** and **Firebase** for managing a company's stock and its employees, with role-based access control.

> **Status:** the app is migrated to Dart 3 with null safety, has a data layer and automated tests, and the Android project builds a debug APK. It has not been run on a device or emulator yet, and the iOS project has not been migrated. See [known issues](#known-issues).

## Features

- **Authentication** with email and password (Firebase Authentication), including sign out.
- **Self-registration with approval:** new users start as `Aguardando permissão` (pending) and see no actions until an administrator grants them a role.
- **Role-based access:**
  - `Funcionário` (employee): manages the stock.
  - `Administrador` (administrator): manages the stock and the employees.
- **Stock control:** list products in real time and add new ones (name, sector, batch number, quantity, manufacturing date and expiry date). Expired products are flagged.
- **Employee management** (administrators only): list pending users and employees and change their role.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter 3, Dart 3 (null safety) |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| Testing | `flutter_test`, `fake_cloud_firestore` |
| CI | GitHub Actions |

## Architecture

Screens never talk to Firebase directly. They depend on small repository interfaces that are provided through an `InheritedWidget` (`Services`). Production wires them to Firebase; tests wire them to in-memory fakes.

```text
lib/
├── main.dart            # Initializes Firebase and starts the app
├── app.dart             # MaterialApp and theme
├── models/              # Plain Dart models: Produto, AppUser, UserRole
├── repositories/        # AuthRepository, UserRepository, ProductRepository (+ Firebase implementations)
├── services/            # Services: dependency provider for the widget tree
├── pages/               # Screens: login, register, home, stock, add product, employees, user
└── widgets/             # Reusable UI: curved header, gradient button, message dialog
test/
├── models/              # Unit tests
├── repositories/        # Repository tests against a fake Firestore
├── pages/               # Widget tests of every screen
└── helpers/             # In-memory fakes and a test app harness
```

Firestore collections:

| Collection | Document id | Fields |
|---|---|---|
| `users` | Firebase Auth uid | `nome`, `email`, `role` |
| `estoque` | auto id | `nome`, `setor`, `lote`, `quantidade`, `fabricacao`, `validade` |

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.x (Dart 3 or newer)
- JDK 17 and the Android SDK (to build for Android)
- A Firebase project with **Authentication** (email/password) and **Cloud Firestore** enabled

### Firebase setup

The Firebase configuration file is **not committed** to this repository, because it identifies a specific Firebase project. The app has no project id in its code: it connects to whichever project `google-services.json` belongs to.

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. Register an Android app in that project using the package name `io.github.viniciussmendes.inventory`.
3. Download the generated `google-services.json` and place it at `android/app/google-services.json`. A template is available at `android/app/google-services.json.example`.
4. With the [Firebase CLI](https://firebase.google.com/docs/cli), run `firebase deploy --only firestore,auth --project <your-project-id>`. It creates the Firestore database if needed (create it in the console first if you want a specific region), publishes `firestore.rules` and enables email/password sign-in.
5. The first administrator must be set by hand: register in the app, then change the `role` field of your document in the `users` collection to `Administrador`.

### Run

```bash
flutter pub get
flutter run
```

To build a debug APK:

```bash
flutter build apk --debug
```

## Tests and quality

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

The same three steps run on every push and pull request through [GitHub Actions](.github/workflows/ci.yml).

## Known issues

- The Android project was regenerated with the current Flutter template (Gradle 9, Kotlin, Google Services plugin) and builds a debug APK. The app has **not** been run on a device or emulator since the migration, so the Firebase flows are verified only by tests against fakes.
- The iOS project dates from 2022 and has not been migrated.
- Releases are signed with the debug key; configure your own signing before publishing.
- The Firestore rules in `firestore.rules` were tested against the local emulator, but not yet against the app running on a device.

## Roadmap

- [x] Declare missing dependencies and migrate to Dart 3 with null safety
- [x] Update Flutter and Firebase packages
- [x] Extract a data layer (repositories) from the screens
- [x] Add unit and widget tests
- [x] Set up continuous integration
- [x] Migrate the Android project and build a debug APK
- [ ] Run the app on a device or emulator and add screenshots
- [ ] Migrate the iOS project
- [x] Version Firestore security rules

## Security

Never commit `google-services.json`, `GoogleService-Info.plist`, keystores or `.env` files. They are listed in `.gitignore`. Restrict the Firebase API key to this app in the Google Cloud console and deploy `firestore.rules` to protect Firestore.

## License

Released under the [MIT License](LICENSE).

## Author

**Vinicius Silva Mendes** — [GitHub](https://github.com/viniciuss-mendes)
