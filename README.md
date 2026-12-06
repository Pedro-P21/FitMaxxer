# FitMaxxer

**An open-source Android and iOS nutrition tracker for logging meals, tracking calories and macros, and reusing everyday recipes.**

![FitMaxxer promotional artwork showing the welcome screen and daily nutrition dashboard](Fitmaxxer%20promotional%20image.png)

# See the working app in action! Screenshots of individual features are available below.

**[Watch the MVP demo on YouTube (4 min 23 sec)](https://www.youtube.com/watch?v=Mj-4GgNeCxA)**


[Source code](https://github.com/Pedro-P21/FitMaxxer) · [Product backlog](backend/docs/global-artifacts/productBacklog.md) · [MIT license](LICENSE)

FitMaxxer combines a Flutter mobile app with a Java Spring Boot REST API. It helps users understand their daily intake, set personal nutritional goals, and spend less time logging meals they eat regularly.

> **Academic project — source installation only.** FitMaxxer is not currently distributed through the App Store, Google Play, or a downloadable mobile release. To evaluate it, run the backend as one process and the Flutter app in an Android emulator or iOS Simulator as a second process. Instructions are below.

## Contents

- [Warning for testers](#warning-for-testers)
- [Contributors](#contributors)
- [MVP and project scope](#mvp-and-project-scope)
- [Features](#features)
- [Compatibility](#compatibility)
- [Tech stack and architecture](#tech-stack-and-architecture)
- [Installation](#installation)
- [Testing and CI](#testing-and-ci)
- [REST API overview](#rest-api-overview)
- [MVP boundaries](#mvp-boundaries)
- [Third-party software and data credits](#third-party-software-and-data-credits)
- [Development and AI tools](#development-and-ai-tools)
- [License](#license)

## WARNING FOR TESTERS

FitMaxxer uses Open Food Facts for catalog searches and product lookups. Its [official API documentation](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/#rate-limits) publishes these **limits**:

| External request type | Published limit | Endpoints |
| --- | --- | --- |
| Food searches | **10 requests per minute per IP address** | `GET /cgi/search.pl` or `GET /api/v*/search` |
| Individual product reads, including barcode lookups | **15 requests per minute per IP address** | `GET /api/v*/product` or product pages |

**These limits apply to provider requests, not to each FitMaxxer account or the number of foods you log.** Since catalog traffic passes through the backend, clients using the same backend share its outbound public IP and therefore its provider limits. Cached results reduce external requests. A barcode lookup can make an additional product request when the backend falls back to another API version, so 15 product reads do not necessarily mean 15 scans.

Open Food Facts may block an IP when limits are reached, and separate global limits can also return HTTP `503`. If catalog requests fail, pause before retrying rather than repeatedly pressing Search. FitMaxxer submits searches explicitly instead of searching after every character; existing diary entries do not depend on catalog availability. Provider policies can change, so consult the linked documentation for current limits.

## Contributors

| Contributor | Responsibilities                                                                                                                                                                    |
| --- |-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| [Pedro Pacheco](https://github.com/Pedro-P21) | Sole project contributor: requirements and backlog, domain modelling, coding, backend and REST API, Flutter application, integration, testing, design decisions, and documentation. |

The project uses external libraries, Open Food Facts data, and development tools. Their roles are declared in the [credits](#third-party-software-and-data-credits) and [AI tools](#development-and-ai-tools) sections; they are not presented as original implementations by the contributor.

## MVP and project scope

**The project submitted for academic evaluation is the completed Minimum Viable Product described in this README.** Its scope covers profiles and goals, authentication, food lookup, daily logging, editing today's entries, history, custom recipes, and meal duplication, together with persistent sessions and light/dark appearance.

**Phase 2 is a future development plan. It was never intended to be completed within the academic project deadline and is not part of the submitted deliverable or its completion criteria.**

The [backlog](backend/docs/global-artifacts/productBacklog.md) records the original user stories and longer-term ideas. Future work includes progress/trend tracking, nutritional plans, adaptive dieting, and Google sign-in.

## Features

### Accounts, onboarding, and nutritional profile

Register with an email, user ID, and password, then sign in automatically. Onboarding collects age, gender, weight, height, and activity level and calculates estimated maintenance calories and daily calorie/macro targets. Users can choose from seven goal options spanning cutting, maintenance, and bulking.

The Profile tab shows the baseline, maintenance calories, and current targets. Users can edit their physical data or set their calorie and macro goals manually. Imperial onboarding inputs are converted to metric values for the backend.

Sessions use short-lived access JWTs and rotating refresh credentials, allowing continued use without signing in every 15 minutes. Logging out revokes that device's refresh session.

<p>
  <img src="docs/screenshots/profile-dark.png" alt="Nutritional profile showing baseline data, estimated maintenance calories, editable targets, and the dark-mode switch." width="260">
</p>

*Profile brings the baseline, maintenance estimate, and daily targets together.*

### Food lookup and daily meal logging

Search the [Open Food Facts](https://world.openfoodfacts.org/) catalog by food name, or scan a product barcode with the camera and look up the extracted digits. Barcode digits can also be entered manually. The app displays the product's available nutritional information and previews how it scales to the chosen quantity.

Log foods to **Breakfast, Lunch, Dinner, or Snacks**, using compatible servings, grams, or milliliters. Fractional quantities are supported. Search requests are submitted explicitly; the app does not query the external catalog for every typed character.

Today shows a calorie progress ring, protein/carbohydrate/fat progress, remaining or exceeded targets, and meal totals. Expand meals containing multiple entries to inspect individual items. Swipe a meal row to open the logging flow quickly.

<p>
  <img src="docs/screenshots/food-details.png" alt="Food details with a scaled nutrition preview, quantity and unit fields, destination meal, and the action to log the food." width="260">
</p>

*Preview the nutritional contribution before adding a food to a meal.*

<details>
<summary>See catalog search and camera barcode scanning</summary>

<p>
  <img src="docs/screenshots/food-search.png" alt="Food catalog search results for Greek yogurt, with product brands and nutritional values." width="260">
  <img src="docs/screenshots/barcode-scanner.png" alt="The barcode scanner using the phone camera to read a product package." width="260">
</p>

</details>

### Correct today's entries

Change a logged item's quantity, move it to another meal, or delete that individual entry. These actions update the affected meal and daily nutrition totals. Logged recipes can have their serving quantity changed or be removed from the log without changing the saved recipe.

Past entries are read-only. Meals are not deleted through a whole-meal delete action; users remove individual entries.

<p>
  <img src="docs/screenshots/move-item.png" alt="Move a logged item between Breakfast, Lunch, Dinner, and Snacks while preserving its nutrition." width="260">
</p>

*Move an existing entry without re-entering the food or changing its nutrition.*

<details>
<summary>See deletion confirmation and its nutrition preview</summary>

<p>
  <img src="docs/screenshots/delete-item.png" alt="Confirmation before deleting one logged food, including the resulting daily nutrition total." width="260">
</p>

</details>

### Food journal and meal duplication

Browse previous daily logs by month and year, inspect historical meals, and copy an entire nonempty meal into today. The destination defaults to the source meal type and can be changed.

Copying preserves the recorded items, quantities, and nutrition. It **appends** entries to the destination meal; it never replaces previously logged food. Today updates after a successful copy.

<p>
  <img src="docs/screenshots/history-dark.png" alt="Food journal for November 2026 showing a saved daily log with calories and colored macro totals." width="260">
</p>

*Choose a month, review a saved day, and open it to copy a whole meal into today.*

### Reusable recipes

Build a named recipe from catalog ingredients, choose quantities and compatible units, and enter its serving yield. The app previews whole-recipe and per-serving calories/macros before saving. Fractional yields and fractional logged servings are supported.

Saved recipes retain their ingredient and nutrition snapshots. Open a recipe to inspect its ingredients, or swipe its list entry to go directly to logging it into today's meal. Recipe creation uses catalog ingredients; the MVP does not provide a separate manual food-database editor.

<p>
  <img src="docs/screenshots/recipe-create.png" alt="Creating a Protein Oats recipe from catalog ingredients, each with editable quantities and compatible units." width="260">
</p>

*Combine catalog ingredients, then set how many servings the recipe makes.*

<details>
<summary>See recipe yield and the per-serving nutrition preview</summary>

<p>
  <img src="docs/screenshots/recipe-yield.png" alt="Recipe yield screen showing the number of servings and the calculated whole-recipe and per-serving nutrition." width="260">
</p>

</details>

### Light and dark appearance

An iOS-style switch on Profile, between the daily targets card and Log out, changes the application's appearance. Dark mode uses navy backgrounds, lighter cards, readable text, and the existing nutrition colors. The device remembers the preference across restarts and logout.

<p>
  <img src="docs/screenshots/today-light.png" alt="Today in light mode, showing 738 calories consumed, macro progress, logged meals, and a successful logging confirmation." width="260">
  <img src="docs/screenshots/today-dark.png" alt="Today in dark mode with the same 738-calorie intake, macro progress, and logged meals." width="260">
</p>

*The same daily intake in light and dark appearances.*

## Compatibility

| Target | Local development and evaluation |
| --- | --- |
| Android | Run the Flutter app in an Android Studio emulator on macOS, Windows, or Linux. Android emulator operation has been tested during development. |
| iOS | Run in the iOS Simulator on **macOS with Xcode** and an installed simulator runtime. iOS Simulator and a physical iPhone have been used during development. |
| Backend | A separate Java process. Use JDK 21 and the included Gradle wrapper. H2 provides the local database without installing a database server. |

The checked development SDK is **Flutter 3.50.0 / Dart 3.14.0**. [`mobile/pubspec.yaml`](mobile/pubspec.yaml) requires Dart `^3.13.7`; an older Flutter installation bundling an earlier Dart SDK cannot resolve the project. Android SDK levels follow the installed Flutter SDK through the Gradle configuration; the checked SDK uses API 24 as its Android minimum. Use a current emulator image compatible with your computer's architecture.

Development validation was performed on macOS. Camera availability varies between emulators. For source-based evaluation, type a product's 8–14 barcode digits into the catalog search field and press **Search** as an alternative to using a physical product and camera.

## Tech stack and architecture

![Java](https://img.shields.io/badge/Java-21-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.1.2-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Mobile%20UI-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Gradle](https://img.shields.io/badge/Gradle-Kotlin%20DSL-02303A?style=for-the-badge&logo=gradle&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-3DA639?style=for-the-badge)

| Layer | Technologies and responsibilities |
| --- | --- |
| Mobile client | Flutter/Dart; Material and Cupertino UI components; models, providers, services, views, and reusable widgets. `http` handles REST calls, `flutter_secure_storage` persists credentials/preferences, `mobile_scanner` reads barcodes, and `flutter_svg` renders SVG assets. |
| REST API | Java 21, Spring Boot 4.1.2, Spring Web, and JSON DTOs. Controllers receive requests and delegate use cases to application services. |
| Domain and persistence | DDD-inspired aggregates, entities, value objects, and factories; Spring Data JPA/Hibernate repositories; H2 file database for local operation. A PostgreSQL driver is included, but no production PostgreSQL deployment is supplied by this installation guide. |
| Authentication | Spring Security, BCrypt password hashing, HS256 access JWTs, hashed refresh credentials, per-device revocation, and transactional rotation. JWT encoding/validation and password hashing use library implementations. |
| Food data | Open Food Facts REST API, mapped into the application's food model. Caffeine caches catalog queries/details in the backend. |
| Testing | JUnit, Mockito, Spring integration tests, Flutter unit/widget tests, and Flutter static analysis. Gradle wrappers build the backend and Android host. |


The application follows a client–server flow:

```text
Flutter app (Android / iOS)
        | REST requests and bearer access tokens
        v
Spring Boot API
        |-- Controllers -> Services -> Factories / Domain -> Repositories -> H2
        |-- Food catalog adapter -> Open Food Facts API
        `-- Refresh-session persistence and scheduled cleanup
```

The backend is organized by feature, including `userAuth`, `userNutritionalProfile`, `foodCatalog`, `dailyLog`, and `customRecipe`. Aggregate roots control changes to their owned entities, and value objects are replaced with newly created values. Domain entities use JPA persistence annotations; the project does not claim a completely framework-free domain implementation.

```text
FitMaxxer/
├── README.md
├── LICENSE
├── backend/
│   ├── src/main/java/com/pedropacheco/nutrition/backend/
│   ├── src/main/resources/       # Spring configuration
│   ├── src/test/                 # Unit and integration tests
│   ├── docs/                     # Backlog, domain model, sequences, security
│   ├── gradlew / gradlew.bat
│   └── build.gradle.kts
└── mobile/
    ├── lib/                      # Flutter application
    ├── test/                     # Unit and widget tests
    ├── android/ and ios/          # Native platform hosts
    ├── assets/                   # SVGs, icons, and Inter font
    ├── config/                   # Example device configuration
    ├── docs/                     # Supporting implementation notes
    └── pubspec.yaml
```

See the [domain model](backend/docs/global-artifacts/domainModel/Domain_Model.svg), [token-flow diagram](backend/docs/security_protocols/token_flow.svg), and [security implementation](backend/docs/security_protocols/security_protocols.md) for more detail.

## Installation

### 1. Install prerequisites

- **Git** to clone the repository.
- **JDK 21**, available through `java` on your PATH. Configure `JAVA_HOME` if your shell or IDE selects another JDK.
- **Flutter 3.50.0**, or a compatible SDK satisfying the Dart constraint above, available through `flutter` on your PATH. Dart is bundled with Flutter.
- **Android:** Android Studio, Android SDK platform/build tools, command-line tools, and an Android emulator/system image. IntelliJ can run the Flutter project when its Flutter/Dart plugins and SDK paths are configured.
- **iOS:** macOS, Xcode with its command-line tools and accepted licenses, an installed iOS Simulator runtime, and CocoaPods for native plugin tooling where required.
- **Internet access** for dependency downloads and live food lookup. The backend uses an external catalog rather than shipping a complete food database.
- **OpenSSL** for the example signing-secret generation command below.

Follow Flutter's official [Android setup](https://docs.flutter.dev/platform-integration/android/setup) or [iOS setup](https://docs.flutter.dev/platform-integration/ios/setup), then check your installation:

```bash
java -version
flutter --version
flutter doctor -v
```

Resolve errors for the platform you intend to run. A missing iOS toolchain does not prevent Android-only evaluation. No global Gradle installation is required: use the checked-in wrappers.

The shell examples below use Bash/Zsh. Windows users can use Git Bash; when using PowerShell, set process environment variables with `$env:NAME = "value"` and run the backend wrapper as `.\gradlew.bat`.

### 2. Clone the project

```bash
git clone https://github.com/Pedro-P21/FitMaxxer.git
cd FitMaxxer
```

### 3. Configure your own backend environment

Generate a signing secret:

```bash
openssl rand -hex 32
```

Create `backend/.env` locally with the following format. **Replace the signing-secret placeholder with your generated value and provide your own contact identifier.** This file is ignored by Git.

```dotenv
JWT_SECRET='REPLACE_ME'
OPENFOODFACTS_USER_AGENT='FitMaxxer/1.0 (your-contact@example.com)'
OPENFOODFACTS_BASE_URL='https://world.openfoodfacts.net'
OPENFOODFACTS_STAGING=true
OPENFOODFACTS_STAGING_USERNAME='off'
OPENFOODFACTS_STAGING_PASSWORD='off'
```

This guide preserves the repository's current Open Food Facts **testing environment** at `world.openfoodfacts.net`. Its shared staging Basic-auth values are `off` / `off`; these are provider testing defaults, not your FitMaxxer account or private API credentials. Open Food Facts [read operations](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/) do not otherwise require a personal API key. The public `.org` service is a different environment and is not the default used in this guide.

| Variable | Meaning |
| --- | --- |
| `JWT_SECRET` | Required backend-only signing key, at least 32 UTF-8 bytes. Keep the same local value across restarts to preserve access-token signatures. |
| `OPENFOODFACTS_USER_AGENT` | Identifies your application/contact in provider requests. Configure your own value rather than relying on the author's default. |
| `OPENFOODFACTS_BASE_URL` | Catalog host. This guide uses the repository default, `https://world.openfoodfacts.net`, for testing. |
| `OPENFOODFACTS_STAGING` | `true` in this guide, enabling Basic authentication for the testing environment. |
| `OPENFOODFACTS_STAGING_USERNAME`, `OPENFOODFACTS_STAGING_PASSWORD` | Only needed when staging authentication is enabled. The repository contains the shared testing defaults `off` / `off`, not personal account credentials. |
| `SERVER_PORT` | Optional backend port override; default `8080`. If changed, update the client URL too. |

**Spring Boot does not automatically load `.env`.** Export these variables through your shell or configure them in your IDE's backend run environment. Do not put `JWT_SECRET` or other backend credentials into the Flutter app.

### 4. Start the backend — terminal 1

From the repository root:

```bash
cd backend
set -a
. ./.env
set +a
./gradlew bootRun
```

Keep this terminal running. The REST API listens at `http://127.0.0.1:8080`, and the interactive CLI is disabled by default.

H2 creates the local database under `backend/data/`, and Hibernate creates/updates the schema. You do not need a separate database service or a supplied SQL dump. Accounts, profiles, recipes, logs, and refresh sessions persist in that local database.

In another terminal, check:

```bash
curl http://127.0.0.1:8080/api/health
```

Expected response:

```json
{"status":"UP"}
```

### 5. Start the Flutter client — terminal 2

Open a second terminal **at the repository root**:

```bash
cd mobile
flutter pub get
```

Choose one of the following targets while leaving the backend process running.

#### Android emulator

Create/start a virtual phone through **Android Studio → Device Manager**. Alternatively, list existing emulators and launch one:

```bash
flutter emulators
flutter emulators --launch <emulator-id>
flutter devices
```

Replace the angle-bracket placeholders with IDs printed by the commands; do not type the brackets. Use the running Android device's ID:

```bash
flutter run -d <android-device-id> --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

`10.0.2.2` connects the standard Android emulator to the computer running the backend. `localhost` inside the Android emulator refers to the emulator itself.

#### iOS Simulator — macOS only

Install an iOS runtime through Xcode if none is available, then start Simulator:

```bash
open -a Simulator
flutter devices
flutter run -d <ios-simulator-id> --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

Choose the simulator's ID from `flutter devices`. A physical-device signing setup is not required for this simulator workflow.

#### Connection settings

| Client | API base URL |
| --- | --- |
| Android emulator | `http://10.0.2.2:8080` |
| iOS Simulator on the backend's Mac | `http://127.0.0.1:8080` |

The URL does **not** include `/api`. The app already uses these platform-specific addresses when `API_BASE_URL` is omitted. Passing it explicitly makes the evaluation setup visible. This value is a Flutter build/run argument, not a runtime backend environment variable; changing it requires stopping and rerunning the client.

In IntelliJ/Android Studio, open `mobile/`, select **FitMaxxer — Emulator**, select the running device, and click Run. The **Phone** configuration is for physical devices and expects an ignored, machine-specific configuration file; it is not needed for the emulator setup above.

### 6. Try the MVP

1. Register a new account; no shared demo credentials are required.
2. Complete onboarding and choose a goal to generate daily targets.
3. Tap **Log food**, search for a product, choose its quantity/unit/meal, and confirm.
4. Inspect Today, then tap a logged item to change quantity, move it, or delete it.
5. Create a recipe from catalog ingredients, set its yield, and log a serving.
6. Open Profile to edit your data/targets or switch to dark mode.
7. Use History to review saved past days and copy their meals into today. A new database starts with no history; today's log appears there after it becomes a past day.

Stop the Flutter run and backend process with `Ctrl+C` when finished. These instructions run a local development build, not a deployed service or store release.

### Troubleshooting

| Symptom | Check |
| --- | --- |
| Backend cannot start because of the signing key | Ensure `JWT_SECRET` was exported into the backend process and meets the minimum length. Merely creating `.env` is not enough. |
| Dart SDK constraint cannot be satisfied | Check `flutter --version`; use a Flutter SDK bundling Dart compatible with `^3.13.7`. |
| Android SDK/device not found | Set the Android SDK path in the IDE, start an emulator, and inspect `flutter doctor -v` and `flutter devices`. |
| Xcode cannot list simulator runtimes | Install a runtime in Xcode and complete its first-launch/license setup. |
| Emulator opens but cannot reach the API | Keep the backend running; use Android's `10.0.2.2` or iOS Simulator's `127.0.0.1`, with the correct port. |
| Port 8080 is occupied | Select a different `SERVER_PORT` for the backend and pass the matching `API_BASE_URL` when launching Flutter. |
| Catalog is unavailable or a product is missing | Check internet/provider availability, the selected Open Food Facts environment, and product nutrition completeness. A barcode does not guarantee an available catalog record. |

## Testing and CI

Run backend tests from `backend/`:

```bash
./gradlew test
```

Run the complete backend build with `./gradlew build`. Tests use isolated in-memory H2 databases configured under `src/test/resources`; they do not require your development account or food logs. Normal catalog tests use controlled fixtures rather than depending on the live API. The optional live catalog smoke test is enabled separately with `OPENFOODFACTS_LIVE=true` and requires internet access.

Run Flutter checks from `mobile/`:

```bash
flutter analyze
flutter test
```

Coverage includes authentication and profile flows, quantity/nutrition calculations, daily logging, history and meal copying, recipe creation/logging, refresh-session concurrency and replay behavior, secure credential persistence, and appearance switching. Backend tests exercise transaction rollback, session-row locking, and committed revocation after refresh-token reuse.

GitHub Actions has not been configured in this checkout. Local Git hooks are not installed automatically when cloning a repository, so use the commands above to reproduce the checks regardless of IDE configuration.

## REST API overview

Protected endpoints derive the user identity from `Authorization: Bearer <access JWT>`. Refresh and logout send a refresh token in the JSON body instead of requiring an access JWT.

| Method | Endpoint | Access | Purpose |
| --- | --- | --- | --- |
| GET | `/api/health` | Public | Check backend availability. |
| POST | `/api/auth/register` | Public | Create an account. |
| POST | `/api/auth/login` | Public | Issue an access/refresh credential pair. |
| POST | `/api/auth/refresh` | Refresh credential | Rotate credentials and extend refresh inactivity expiry. |
| POST | `/api/auth/logout` | Refresh credential | Revoke that device's session. |
| GET | `/api/profiles` | Bearer | View the nutritional profile and goals. |
| POST | `/api/profiles/personal-data` | Bearer | Save onboarding data and calculate targets. |
| PUT | `/api/profiles` | Bearer | Edit baseline data and/or goals. |
| GET | `/api/foods?query=...` | Bearer | Search products by name or barcode. |
| GET | `/api/daily-log/today` | Bearer | Load today's entries and nutrition summary. |
| POST | `/api/daily-log/today/items` | Bearer | Log a catalog food. |
| PATCH | `/api/daily-log/today/items/{itemId}/quantity` | Bearer | Replace a logged quantity. |
| PATCH | `/api/daily-log/today/items/{itemId}/meal` | Bearer | Move an entry between meals. |
| DELETE | `/api/daily-log/today/items/{itemId}` | Bearer | Remove an entry. |
| GET | `/api/daily-log/history?month=...&year=...` | Bearer | Browse past daily logs. |
| POST | `/api/daily-log/today/meal-copies` | Bearer | Append a whole historical meal to today. |
| POST | `/api/recipes` | Bearer | Save a recipe. |
| GET | `/api/recipes` | Bearer | Browse saved recipes with pagination. |
| GET | `/api/recipes/{recipeId}` | Bearer | Inspect ingredients and nutrition. |
| POST | `/api/daily-log/today/recipe-items` | Bearer | Log a recipe quantity in servings. |

The server remains stateless for bearer-request authentication. Refresh sessions are persisted separately, with hashed credentials, a default **15-minute access lifetime** and **30-day sliding refresh inactivity expiry**. Reusing a consumed refresh credential revokes its session. Revocation commits before the authentication rejection is returned. Already-issued access JWTs are not individually blacklisted and remain subject to their expiry validation.

See the [security protocol](backend/docs/security_protocols/security_protocols.md) and [happy-path token diagram](backend/docs/security_protocols/token_flow.svg) for the complete implementation and its limits.

## MVP boundaries

- Past logs are read-only. Copying adds new entries to today without modifying history.
- Saved recipes are immutable: they can be inspected and logged, but are not edited/deleted. Create another recipe for a different composition. Logged recipe entries remain editable through their serving quantity.
- The food catalog comes from an external service. Its coverage, nutrition completeness, availability, and usage limits affect food lookup; FitMaxxer does not implement or own the Open Food Facts database.
- Recipe creation combines catalog ingredients. There is no separate manual standalone-food creation interface in this release.
- The local H2 configuration and debug HTTP setup are for academic/local evaluation. A hosted backend, production database setup, release signing, and store distribution are not included in this source-installation workflow.
- Generated desktop/web projects and future Phase 2 domain concepts are not claims of implemented MVP features.

## Third-party software and data credits

FitMaxxer's application code, domain rules, screens, and integration are developed in this repository. The following external work provides data, framework functionality, or reusable components. **Food database creation, barcode decoding, cryptographic primitives, framework UI components, and generated platform scaffolding are not claimed as original FitMaxxer implementations.**

| External project | Use in FitMaxxer |
| --- | --- |
| [Open Food Facts](https://world.openfoodfacts.org/) | Product names, brands, barcodes, serving information, and nutritional data accessed through its API. The backend supplies the client/adapter and maps responses into FitMaxxer's own models. |
| [Flutter](https://github.com/flutter/flutter) and [Dart](https://dart.dev/) | Cross-platform framework/language, platform scaffolding, widgets, and development/test tooling. |
| [Spring Boot](https://spring.io/projects/spring-boot), [Spring Security](https://spring.io/projects/spring-security), and [Spring Data JPA](https://spring.io/projects/spring-data-jpa) | REST framework, password hashing and bearer-token security, and repository integration. JWT signing/validation uses the Spring Security/Nimbus implementation. |
| [Hibernate ORM](https://hibernate.org/orm/), [H2](https://www.h2database.com/), and [Caffeine](https://github.com/ben-manes/caffeine) | ORM persistence, local relational storage, and in-memory catalog caching. |
| [Gradle](https://gradle.org/) | Backend and Android build tooling and wrapper infrastructure. |
| [`http`](https://pub.dev/packages/http) | Flutter HTTP requests. |
| [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) | Platform-protected credential and device-preference storage. |
| [`mobile_scanner`](https://pub.dev/packages/mobile_scanner) | Camera integration and barcode decoding. FitMaxxer sends the extracted barcode to its backend for catalog lookup. |
| [`flutter_svg`](https://pub.dev/packages/flutter_svg) | SVG rendering. |
| [`material_ui`](https://pub.dev/packages/material_ui), [`cupertino_ui`](https://pub.dev/packages/cupertino_ui), and [`cupertino_icons`](https://pub.dev/packages/cupertino_icons) | Material/iOS-style UI primitives and icons. |
| [Mifflin et al. (1990)](https://pubmed.ncbi.nlm.nih.gov/2305711/) | Published resting-energy prediction equation used by the nutritional-goal calculator, combined with activity multipliers and the selected calorie offset. The equation is an external reference, not a new formula invented for this project; see the [calculation specification](backend/docs/US001/nutritional_calculation_specification.md). |
| [Inter](https://github.com/rsms/inter) | Bundled typeface. Its SIL Open Font License is retained in [`mobile/assets/fonts/OFL.txt`](mobile/assets/fonts/OFL.txt). |

Open Food Facts is an independent, community-maintained project. Its database is licensed under **ODbL**, individual database contents under the **Database Contents License**, and product images under **CC BY-SA**. These are separate from FitMaxxer's MIT code license; data reuse must follow the provider's [licensing documentation](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/). FitMaxxer currently requests product/nutrition fields rather than displaying product photographs.

The API requires an identifying User-Agent and enforces usage limits. FitMaxxer uses explicit search submission and backend caching to reduce requests. See the provider's [API usage conditions](https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api).

Exact direct dependencies and resolved versions are recorded in [`backend/build.gradle.kts`](backend/build.gradle.kts), [`mobile/pubspec.yaml`](mobile/pubspec.yaml), and [`mobile/pubspec.lock`](mobile/pubspec.lock). Third-party packages retain their own licenses; the MIT license does not replace them.

## Development and AI tools

- **Figma:** UI design and prototyping before Flutter implementation.
- **Codex:** AI assistance with implementation, refactoring, debugging and tests.

Pedro Pacheco remains the sole project contributor and is responsible for the submitted scope, integration decisions, review, and validation. AI assistance is disclosed separately rather than listed as a human team member.

## License

FitMaxxer's original application code is available under the **[MIT License](LICENSE)**, copyright © 2026 Pedro Pacheco. External libraries, the Inter font, and Open Food Facts data remain subject to their respective terms described above.
