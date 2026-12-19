# Inventory Management

A mobile app built with **Flutter** and **Firebase** for managing a company's stock and its employees, with role-based access control.

> **Status:** legacy project, being modernized. See the [roadmap](#roadmap) and [known issues](#known-issues).

## Features

- **Authentication** with email and password (Firebase Authentication).
- **Self-registration with approval:** new users start as `Aguardando permissão` (pending) until an administrator grants them a role.
- **Role-based access:** `Administrador` (administrator) and `Funcionário` (employee) see different screens and actions.
- **Stock control:** list and add products, each with name, quantity, sector, batch number, manufacturing date and expiry date, stored in Cloud Firestore.
- **Employee management** (administrators only): list users and change their permissions.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| UI | Material, Google Fonts, gradient app bar |

## Project structure

```text
lib/
├── main.dart          # App entry point and Firebase initialization
├── models/            # Data models (Produto)
└── pages/             # Screens: login, register, home, stock, add product, employees, user
assets/images/         # Icons and illustrations
android/ ios/          # Platform projects
test/                  # Widget tests
```

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- A Firebase project with **Authentication** (email/password) and **Cloud Firestore** enabled

### Firebase setup

The Firebase configuration file is **not committed** to this repository, because it identifies a specific Firebase project.

1. Register an Android app in the [Firebase console](https://console.firebase.google.com/) using the package name `pucminas.br.lps_app`.
2. Download the generated `google-services.json`.
3. Place it at `android/app/google-services.json`. An empty template is available at `android/app/google-services.json.example`.
4. Create the Firestore collections the app reads: `users` (documents keyed by the user's uid, with a `role` field) and `estoque` (products).

### Run

```bash
flutter pub get
flutter run
```

## Known issues

- The code imports the `http` package, but it is not declared in `pubspec.yaml`; the project does not build until it is added.
- The Dart SDK constraint (`>=2.7.0 <3.0.0`) and the dependencies date from 2022. The code has not been migrated to null safety.
- Firestore calls live inside the screens, without a separate data layer.
- Test coverage is limited to the default Flutter widget test.

## Roadmap

- [ ] Declare missing dependencies and migrate to Dart 3 with null safety
- [ ] Update Flutter and Firebase packages
- [ ] Extract a data layer (repositories) from the screens
- [ ] Add unit and widget tests
- [ ] Set up continuous integration (`flutter analyze` and `flutter test`)
- [ ] Add screenshots to this README

## Security

Never commit `google-services.json`, `GoogleService-Info.plist`, keystores or `.env` files. They are listed in `.gitignore`. Restrict the Firebase API key to this app in the Google Cloud console and protect Firestore with security rules.

## License

Released under the [MIT License](LICENSE).

## Author

**Vinicius Silva Mendes** — [GitHub](https://github.com/viniciuss-mendes)
