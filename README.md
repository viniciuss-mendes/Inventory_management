# Prateleira

[![CI](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml/badge.svg)](https://github.com/viniciuss-mendes/Inventory_management/actions/workflows/ci.yml)

One app for the pantry of a family and the stock of a small business, built with **Flutter** and **Firebase**. It tells what is running out, what is about to expire and what to buy, and several people can look after the same space.

**[Try it in the browser](https://viniciuss-mendes.github.io/Inventory_management/)**: the real app with fictional data, no account needed. Switch between the owner, someone from the team and someone who has just been invited.

![Analyses on a wide screen: money spent, used and wasted, expiry calendar and value by place](docs/screenshots/analyses-wide.webp)

| Home | Adding items | A spoken list |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.webp" width="200" alt="First tab with floating pictures of what needs attention"> | <img src="docs/screenshots/add.webp" width="200" alt="Common items by section, with scan, speak and photo buttons"> | <img src="docs/screenshots/voice.webp" width="200" alt="One sentence turned into four items to check"> |

| Items | Shopping | People |
|:---:|:---:|:---:|
| <img src="docs/screenshots/items.webp" width="200" alt="Items with pictures, quantities and expiry status"> | <img src="docs/screenshots/shopping.webp" width="200" alt="Shared shopping list and suggestions"> | <img src="docs/screenshots/people-dark.webp" width="200" alt="People who share a space, in the dark theme"> |

> **Status:** the Android version builds and is covered by tests, and version 3 opens on a real phone, but its camera, microphone and shared spaces have only been tried on an emulator and in tests. Only the demo runs on the web. See [known issues](#known-issues).

## Features

**Spaces**
- A space is a home or a business. Both have the same data and features; the words, the reasons for each change and the expiry warnings adapt to the kind.
- One account can have several spaces, each with its own items, people and history.
- **Shared management:** invite someone by email as a participant or an administrator. The invitation lasts 7 days and only works for whoever confirms that email.

**Adding items without typing**
- More than 35,000 products sold in Brazil come with the app, with barcode, brand, size and, for most, a real photo. Search works offline, by name or brand.
- **Scan:** the barcode finds the product and only the quantity is left to choose. Scanning the same thing again adds to what is there. GS1 2D codes also fill in the expiry date and batch.
- A code that is not in the app is looked up at [Open Food Facts](https://br.openfoodfacts.org). If nobody knows it, choose the product by name or register it with a picture, and the next scan recognizes it.
- **Speak:** "duas caixas de leite, meio quilo de queijo e uma dúzia de ovos" becomes three items to check before storing.
- **Photo:** the text on the package is read on the phone and matched with the catalogue.
- Fruit, vegetables, meat and other things without a barcode are one tap away, by section.

**Items**
- Pictures suggested from the name, units (un, pack, box, kg, g, L, ml), places, batches, minimum level and expiry date.
- In, out and count, each with a reason. Every change is recorded with who made it, when and the resulting balance. One tap uses a unit, and it can be undone.
- Search that ignores accents, filters and CSV export.

**Shopping and analyses**
- A shopping list that everyone in the space sees live. Ticked items go into the stock together.
- Suggestions for 7 to 60 days from the last 90 days of use. Days without stock do not count and losses are not consumption, so neither distorts the forecast.
- What was bought, used and wasted, compared with the period before; a calendar of expiry dates; most used and idle items; value by place; busiest days; who records the most; turnover and ABC classes.

**Accounts**
- Anyone can sign up: confirming the email is enough. Email and password or Google, and password reset by email.
- Passwords need 10 characters with upper and lower case, a number and a symbol, and cannot be a common one or contain the name or email.
- Own pages to [confirm the email](https://viniciuss-mendes.github.io/Inventory_management/acao/#exemplo) and [choose a new password](https://viniciuss-mendes.github.io/Inventory_management/acao/#exemplo-senha).

Light and dark themes, a side panel on wide screens, and an interface in Brazilian Portuguese. Contrast, tap targets, screen reader labels and large text are checked by automated tests on every main screen. The pictures stay still when animations are turned off.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter 3, Dart 3 |
| Authentication | Firebase Authentication, `google_sign_in` |
| Database | Cloud Firestore |
| Barcode scanner | `mobile_scanner`, with a self-hosted `zxing-wasm` in the browser |
| Product catalogue | [Open Food Facts](https://world.openfoodfacts.org/data) export and API |
| Package text | `google_mlkit_text_recognition`, on the device |
| Speech | `speech_to_text`, with the speech service of the device |
| Email pages | HTML, CSS and JavaScript, no dependencies |
| Testing | `flutter_test`, `fake_cloud_firestore`, Firestore emulator |
| CI | GitHub Actions |

## Architecture

Screens never talk to Firebase directly. They depend on small repository interfaces provided through an `InheritedWidget` (`Services`). Production wires them to Firebase; the demo and the tests wire them to in-memory ones. The same contract tests run against both kinds, so the demo behaves like Firebase.

```text
lib/
├── main.dart            # Initializes Firebase and starts the app
├── main_demo.dart       # Starts the demo published on the web
├── theme/               # Colors of both themes and component styles
├── models/              # Plain Dart: spaces, items, catalogue, spoken lists, forecast, analyses
├── repositories/        # Interfaces and their Firebase implementations
├── services/            # Dependency provider, speech, package reading and the open session
├── demo/                # Fictional data, in-memory repositories and the bar that switches people
├── pages/               # Access gate, sign-in, tabs, adding items, people and scanner
├── widgets/             # Floating pictures, navigation, charts, list items
└── utils/               # Barcodes, formatting, parsing, CSV and the invitation message
assets/catalogo/         # Products with barcode and common items, as tab-separated text
tool/                    # Builds the catalogue and the barcode reader of the web demo
web/acao/                # Pages opened from the confirmation and password emails
web/convite/             # Page opened from an invitation
test/                    # Unit, repository contract, screen, accessibility and journey tests
rules_test/              # Security rules tests against the Firestore emulator
```

| Firestore path | Fields |
|---|---|
| `users/{uid}` | `nome`, `email` |
| `espacos/{id}` | `nome`, `tipo`, `dono`, `admins`, `membrosIds`, `membros`, `criadoEm` |
| `espacos/{id}/produtos/{id}` | `nome`, `setor`, `quantidade`, `ultimaMovimentacao`, and optionally `unidade`, `imagem`, `codigo`, `minimo`, `custo`, `lote`, `fabricacao`, `validade` |
| `espacos/{id}/movimentacoes/{id}` | `produtoId`, `produtoNome`, `tipo`, `quantidade`, `saldo`, `motivo`, `custo`, `usuarioId`, `usuarioNome`, `data` |
| `espacos/{id}/lista/{id}` | `nome`, `quantidade`, `produtoId`, `comprado`, `autorNome`, `criadoEm` |
| `convites/{id}` | `espacoId`, `espacoNome`, `tipo`, `email`, `papel`, `autorNome`, `expiraEm` |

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
5. To use the app's own email pages, open **Authentication > Templates**, edit a template, choose **Customize action URL** and point it to the published `web/acao/` page. Change the project number in `web/acao/index.html` to yours.
6. To enforce the password rules on the server too, turn them on in **Authentication > Settings > Password policy**.

For **Google sign-in**, also enable the Google provider in the Firebase console, register the SHA-1 of your signing key in the Android app, and download `google-services.json` again.

### Product catalogue

`assets/catalogo/produtos.tsv` is ready to use. To update it, download the CSV exports of [Open Food Facts](https://world.openfoodfacts.org/data) and its sister projects, and run:

```bash
dart run tool/gerar_catalogo.dart openfoodfacts.csv.gz openbeautyfacts.csv.gz openproductsfacts.csv.gz
```

### Run

```bash
flutter pub get
flutter run
```

To run the demo, which does not need Firebase:

```bash
npm ci --prefix tool/leitor_web && npm run build --prefix tool/leitor_web
flutter run -d chrome --target lib/main_demo.dart
```

The first line adds the barcode reader for browsers that do not have one.

To build the APKs, one for each type of processor (about 42 MB each, `arm64-v8a` for almost every phone):

```bash
flutter build apk --split-per-abi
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

[GitHub Actions](.github/workflows/ci.yml) runs all of this on every push to `main` and every pull request, and also builds the APKs and the web demo, which is published from `main`.

## Known issues

- An invitation opens the inviter's own email app with the message ready to send. Sending it from a server would need a paid Firebase plan.
- Only the demo runs on the web. The app with Firebase has not been set up for browsers.
- Spaces and accounts cannot be deleted from the app yet. A person can leave a space, but its owner cannot.
- Version 2 kept a single stock for everyone. Its data stays in Firestore but is closed by the new rules, and is not moved to a space automatically.
- The forecast assumes that the next weeks will be like the last ones. It does not know about seasons or promotions.
- Changing the stock needs an internet connection. Without one, the app shows an error instead of saving for later, so nothing is recorded twice. Ticking the shopping list does work offline.
- The catalogue is made by volunteers: some names, sizes and photos are missing or wrong, and they can be changed when an item is registered. Shops usually fill this gap with paid registers, such as the ones from [GS1 Brasil](https://www.gs1br.org/) or [Cosmos](https://cosmos.bluesoft.com.br/), whose keys cannot be shipped inside an app.
- Labels that a shop prints itself, such as the ones from the scale, are only recognized in the space where they were registered.
- Reading a package suggests up to six products, to choose from. In 27 photos of real packages read by ML Kit, the right one was among them in 22 and came first in 14. It only works on Android: the demo shows examples instead.
- Google sign-in, the camera, the microphone, the email app and the share sheet depend on the device and are not covered by automated tests.
- The iOS project dates from 2022 and has not been migrated.
- Releases are signed with the debug key; configure your own signing before publishing.

## Roadmap

- [ ] Delete a space and an account from the app
- [ ] Notifications before something expires or runs out
- [ ] Migrate the iOS project

## Security

- Access is decided by `firestore.rules`, not by the app. Only members read a space, only its owner and administrators invite or remove people, and nobody can give themselves a role.
- Joining requires an open invitation to the same confirmed email. The link alone gives no access.
- The quantity of an item only changes together with an entry in the history, which cannot be edited or deleted.
- The web pages only run their own scripts. The email page also refuses links from other Firebase projects.
- Never commit `google-services.json`, `GoogleService-Info.plist`, keystores or `.env` files. They are listed in `.gitignore`.
- Restrict the Firebase API key to this app in the Google Cloud console, and deploy the rules before using the app with real data.

## Privacy

- Pictures of barcodes and packages are read on the device and never sent.
- A barcode that is not in the app is sent to Open Food Facts, without anything about the person. Product photos are downloaded from there.
- What is said becomes text in the speech service of the phone or browser, which may process it on its servers. The app does not record audio.

## License

Released under the [MIT License](LICENSE).

The files in `assets/catalogo` come from [Open Food Facts](https://world.openfoodfacts.org), Open Beauty Facts and Open Products Facts, and are under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). The product photos, which are not in this repository, are under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).

The pictures of the items were rendered for this project from its own models and from [Poly Haven](https://polyhaven.com) ones (CC0). The fonts are [Red Hat Display and Text](https://github.com/RedHatOfficial/RedHatFont), under the [SIL Open Font License](assets/fonts/OFL.txt).

## Author

**Vinicius Silva Mendes** — [GitHub](https://github.com/viniciuss-mendes)
