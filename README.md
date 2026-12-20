# Inventory Management

[![CI](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml/badge.svg)](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml)

A mobile app built with **Flutter** and **Firebase** for managing a company's stock and its employees, with role-based access control.

> **Status:** working on Android, tested on a Samsung Galaxy S25 FE (Android 17). The iOS project has not been migrated yet. See [known issues](#known-issues).

| Dashboard | Products | Stock out | Alerts |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/dashboard.png" width="200" alt="Dashboard with stock value, low stock and expired products"> | <img src="docs/screenshots/products.png" width="200" alt="Product list with search, filters and status"> | <img src="docs/screenshots/stock-out.png" width="200" alt="Form that records a stock exit with its reason"> | <img src="docs/screenshots/alerts.png" width="200" alt="Products that need attention, most urgent first"> |

<sub>The app's own screens, rendered with sample data.</sub>

## Features

**Stock**
- Dashboard with product count, stock value, low stock, expired and soon-to-expire products, and the latest changes.
- Stock in, stock out and physical count, each with a reason. Every change is recorded with who made it, when, and the resulting balance.
- Search by name, sector, batch or barcode (accents are ignored), with status and sector filters and sorting.
- Barcode and QR code scanner: a known code opens the product, a new one starts its registration.
- Alerts for products that are expired, out of stock, expiring within 30 days, or at their minimum level.
- CSV export through the system share sheet.

**Accounts and access**
- Sign in with email and password or with Google, password reset by email, and a session that survives restarts.
- **Self-registration with approval:** new users confirm their email and start as `Aguardando permissão` (pending). When an administrator approves them, the app opens by itself.
- **Role-based access,** enforced by Firestore rules:
  - `Funcionário` (employee): views, adds, edits and moves products.
  - `Administrador` (administrator): also deletes products and manages the team, including other administrators.

The app has a dark interface in Brazilian Portuguese. Contrast, tap targets, screen reader labels and large text are checked by automated tests.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter 3, Dart 3 (null safety) |
| Authentication | Firebase Authentication, `google_sign_in` |
| Database | Cloud Firestore |
| Barcode scanner | `mobile_scanner` |
| Testing | `flutter_test`, `fake_cloud_firestore`, Firestore emulator |
| CI | GitHub Actions |

## Architecture

Screens never talk to Firebase directly. They depend on small repository interfaces that are provided through an `InheritedWidget` (`Services`). Production wires them to Firebase; tests wire them to in-memory fakes.

```text
lib/
├── main.dart            # Initializes Firebase and starts the app
├── app.dart             # MaterialApp, theme and language
├── theme/               # Dark palette, component themes, look of each product status
├── models/              # Plain Dart models: Produto, Movimentacao, AppUser, UserRole
├── repositories/        # AuthRepository, UserRepository, ProductRepository (+ Firebase implementations)
├── services/            # Services: dependency provider for the widget tree
├── pages/               # Access gate, sign-in screens, the five tabs, product, scanner and team screens
├── widgets/             # Reusable UI: list items, empty states, sign-in layout
└── utils/               # Formatting, parsing and CSV
test/
├── models/ utils/       # Unit tests
├── repositories/        # Repository tests against a fake Firestore
├── pages/               # Widget tests of the user flows and of accessibility
└── helpers/             # In-memory fakes and a test app harness
rules_test/              # Security rules tests against the Firestore emulator
```

A product quantity only changes in the same transaction that writes an entry to `movimentacoes`. The security rules reject any other write, and history entries cannot be edited or deleted.

Firestore collections:

| Collection | Document id | Fields |
|---|---|---|
| `users` | Firebase Auth uid | `nome`, `email`, `role` |
| `estoque` | auto id | `nome`, `setor`, `quantidade`, `ultimaMovimentacao`, and optionally `codigo`, `minimo`, `custo`, `lote`, `fabricacao`, `validade` |
| `movimentacoes` | auto id | `produtoId`, `produtoNome`, `tipo`, `quantidade`, `saldo`, `motivo`, `usuarioId`, `usuarioNome`, `data` |

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.x (Dart 3 or newer)
- JDK 17 and the Android SDK (to build for Android)
- A Firebase project with **Authentication** (email/password) and **Cloud Firestore** enabled

### Firebase setup

The Firebase configuration file is **not committed** to this repository, because it identifies a specific Firebase project. The app has no project id in its code: it connects to whichever project `google-services.json` belongs to.

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. Register an Android app in that project using the package name `app.stockcontrol.inventory`.
3. Download the generated `google-services.json` and place it at `android/app/google-services.json`. A template is available at `android/app/google-services.json.example`.
4. With the [Firebase CLI](https://firebase.google.com/docs/cli), run `firebase deploy --only firestore,auth --project <your-project-id>`. It creates the Firestore database if needed (create it in the console first if you want a specific region), publishes `firestore.rules` and the indexes, and enables email/password sign-in.
5. The first administrator must be set by hand: register in the app, then change the `role` field of your document in the `users` collection to `Administrador`.

For **Google sign-in**, also enable the Google provider in the Firebase console, register the SHA-1 of your signing key in the Android app, and download `google-services.json` again.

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

The security rules have their own tests, which need Node.js, Java 25 or newer and the [Firebase CLI](https://firebase.google.com/docs/cli):

```bash
npm ci --prefix rules_test
firebase emulators:exec --only firestore --project demo-inventory "npm test --prefix rules_test"
```

[GitHub Actions](.github/workflows/ci.yml) runs all of this on every push to `main` and every pull request, and also builds a debug APK.

## Known issues

- Every change to the stock needs an internet connection. Without one, the app shows an error instead of saving it for later, so nothing is recorded twice.
- Google sign-in, the barcode scanner and the CSV share sheet depend on the device and are not covered by automated tests.
- Administrators approve people but cannot remove an account from the app. That is done in the Firebase console.
- The iOS project dates from 2022 and has not been migrated.
- Releases are signed with the debug key; configure your own signing before publishing.

## Roadmap

- [x] Declare missing dependencies and migrate to Dart 3 with null safety
- [x] Update Flutter and Firebase packages
- [x] Extract a data layer (repositories) from the screens
- [x] Add unit and widget tests
- [x] Set up continuous integration
- [x] Migrate the Android project and build a debug APK
- [x] Dark redesign, stock history, alerts, barcode scanner and Google sign-in
- [x] Version and test the Firestore security rules
- [x] Run the app on a real device
- [x] Email confirmation and accessibility tests
- [ ] Migrate the iOS project

## Security

- Access is decided by `firestore.rules`, not by the app: a role only counts after the email is confirmed, users cannot change their own role, and the stock history cannot be rewritten.
- Never commit `google-services.json`, `GoogleService-Info.plist`, keystores or `.env` files. They are listed in `.gitignore`.
- Restrict the Firebase API key to this app in the Google Cloud console, and deploy the rules before using the app with real data.

## License

Released under the [MIT License](LICENSE).

## Author

**Vinicius Silva Mendes** — [GitHub](https://github.com/viniciuss-mendes)
