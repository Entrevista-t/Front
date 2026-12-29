<div align="center">
  <img src="assets/images/logo_entrevistat.png" alt="Entrevista't logo" width="200" height="auto" />
  <h1>Entrevista't — Frontend</h1>

  <p>
    Plataforma de preparació d'entrevistes amb IA · Flutter web & mobile
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.27.1-02569B?logo=flutter" alt="Flutter 3.27.1" />
    <img src="https://img.shields.io/badge/Dart-3.6+-0175C2?logo=dart" alt="Dart 3.6+" />
    <img src="https://img.shields.io/badge/Docker-ready-2496ED?logo=docker" alt="Docker" />
    <img src="https://img.shields.io/badge/UI_Language-Català-FFCD00" alt="Catalan" />
  </p>

  <h4>
    <a href="https://github.com/Entrevista-t/Front/issues/">Report Bug</a>
    <span> · </span>
    <a href="https://github.com/Entrevista-t/Front/issues/">Request Feature</a>
    <span> · </span>
    <a href="https://github.com/Entrevista-t/Front/pulls">Contribute</a>
  </h4>
</div>

<br />

---

## Table of Contents

- [Disclaimer](#disclaimer)
- [About the Project](#about-the-project)
  - [User Flow](#user-flow)
  - [Key Features](#key-features)
  - [Screenshots & Visual Style](#screenshots--visual-style)
- [Architecture](#architecture)
  - [Screens](#screens)
  - [Reusable Widgets](#reusable-widgets)
  - [Theme & Design System](#theme--design-system)
  - [Routing](#routing)
  - [Service Architecture](#service-architecture)
- [Tech Stack](#tech-stack)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
  - [Docker (Recommended)](#docker-recommended)
  - [Local Flutter](#local-flutter)
- [Available Commands](#available-commands)
- [CI/CD](#cicd)
- [Project Structure](#project-structure)
- [Configuration](#configuration)
- [Contributing](#contributing)
- [License](#license)

---

## Disclaimer

This project is under active development as part of an academic initiative. Features, UI, and APIs may change without notice. The backend (FastAPI + PostgreSQL) lives in a [separate repository](https://github.com/Entrevista-t/Back) and is required for full functionality — without it, only the public demo works.

---

## About the Project

**Entrevista't** is an AI-powered interview practice platform where users pick a job category, answer timed questions on camera, and receive automated feedback with scores and a downloadable PDF report.

All user-facing text is written in **Catalan (Català)**. Code, comments, and documentation are in English.

### User Flow

```mermaid
flowchart TD
    A[🏠 Landing Page] --> B{Authenticated?}
    B -->|No| C[🔐 Login / Register]
    B -->|Yes| D[📋 Dashboard]
    C --> D
    D --> E[🎥 Interview Session]
    E --> F[⏳ AI Processing]
    F --> G[📊 Results & Scores]
    G --> H[📄 PDF Report Sent]
    D --> I[👤 Profile]
    I --> J[✏️ Edit Profile]
    D --> K[❓ FAQ]
    D --> L[🔒 Privacy Policy]
```

### Key Features

- 🎥 **On-camera interview simulation** — timed questions with live camera preview and multi-camera toggle
- 🤖 **AI-powered evaluation** — automated scoring and personalised feedback per answer
- 📊 **Results dashboard** — total score, five tabs of detail, and the evolution over time
- 📄 **PDF reports** — report sent to the user's email
- 🧪 **Public demo** — `/#/demo/home`, the whole app with sample data and no account
- 🌗 **Light & dark themes** — manual toggle, remembered
- 🎓 **Onboarding tutorial** — 4-slide carousel guiding first-time users through the interview flow
- ❓ **FAQ page** — 8 questions & answers in Catalan with animated accordion
- 🔒 **Privacy policy** — GDPR-compliant, 10 sections in Catalan
- 📱 **Responsive** — works across desktop, tablet, and mobile browsers

### Screenshots & Visual Style

- Calm pages with one thing to do each, on a dot grid with two soft glows
- Short entrance animations; everything that moves by itself can be stopped, and follows the reduced-motion setting
- **Gambetta** (serif) for headlines, **Satoshi** (sans-serif) for body text, **Noto Sans** as fallback
- Indigo (`#6366F1`) as the primary accent colour

### Demo

`/#/demo/home` runs the same screens as a real account, with sample data and a simulated recording. It sends no request to the API or any other host, never opens the camera and stores nothing.

How it works: under `/demo`, `ApiService` uses `DemoClient` (`lib/services/demo_client.dart`), which answers every request from `lib/services/demo_data.dart`. Entering or leaving the demo loads the page again, so a page is always one or the other. `e2e/demo.spec.js` checks the promise in a browser.

---

## Architecture

### Screens

| Screen | Route | Description |
|--------|-------|-------------|
| Landing | `/landing` | One page: what it is, sign in, or try the demo; labelled example cards |
| Login / Register | `/login` | One card for signing in and creating an account |
| Dashboard | `/home` | Search, job categories and the visitor's figures |
| Interview | `/interview/:categoryId` | One question, camera, recording and upload, tutorial |
| Results | `/results/:sessionId` | Total score and five tabs: summary, answer, voice, language, expression |
| Report Sent | `/report-sent/:sessionId` | Confirmation that the answer has been sent |
| Profile | `/profile` | Evolution, reports, preferences and account deletion |
| Edit Profile | `/profile/edit` | Name, email and photo |
| FAQ | `/faq` | 8 questions in Catalan |
| Privacy Policy | `/privacy` | 10-section GDPR page in Catalan |

Every screen from the dashboard on, and the FAQ and the privacy policy, also exist under `/demo`.

### Reusable Widgets

| Widget | Purpose |
|--------|---------|
| `AppShell` | Frame of every screen: background, header, scrolling body, footer, theme button |
| `DotGridBackground` | Dot pattern with two soft glows |
| `AppButton`, `AppPressable` | Buttons, and the base of everything that can be pressed (focus ring, roles) |
| `AppField`, `Segmented`, `AppTabs`, `TabPanel` | Form field, choice of two, tabs and their card |
| `AppDialog`, `StepDialog`, `AppToast` | Dialog, dialog with several cards, short notice |
| `OnboardingDialog`, `HowItWorks` | The interview tutorial and the landing's explanation, both a `StepDialog` |
| `HomeTutorialOverlay` | Four-step spotlight tour of the dashboard |
| `MessageView` | A whole page that says one thing: errors, empty states |
| `HelpShell` | Frame of the FAQ and the privacy policy |
| `ScoreRing`, `ScoreChart`, `MetricRow` | Total score, evolution over time, one measured value |
| `ScreenTitle`, `BalancedText` | Title that takes the focus when a screen opens; text with lines of even length |
| `AppIcon` | The app's own line icons, drawn from paths |
| `FloatingGlassCard` | Example card of the landing |

### Theme & Design System

Centralised in `lib/theme/`:

| File | Exports | Description |
|------|---------|-------------|
| `app_colors.dart` | `AppColors` | `ThemeExtension` with light + dark palettes, gradients, score colours |
| `app_spacing.dart` | `AppSpacing` | Spacing tokens, radii, shadows, durations, curves |
| `app_text.dart` | `appText` | Text styles |
| `app_theme.dart` | `AppTheme` | `ThemeData` builder |
| `theme_notifier.dart` | `ThemeNotifier` | Live mode switching; the choice is remembered |
| `breakpoints.dart`, `motion.dart` | | Screen sizes; when things may move |

Access anywhere via the extension: `context.colors.bgBase`, `context.colors.textPrimary`, etc.

### Routing

Routing uses **GoRouter v14** defined in `main.dart`. All route transitions use a consistent fade animation (300 ms, none with reduced motion).

A dev bypass (`kDevBypassLogin` in `main.dart`) skips authentication for UI development. It can only be switched on in debug builds.

### Service Architecture

```mermaid
flowchart LR
    subgraph UI["UI Layer"]
        S[Screens] --> W[Widgets]
    end
    subgraph Logic["Logic Layer"]
        SV[ApiService]
        TH[ThemeNotifier]
    end
    subgraph Data["Data Layer"]
        M["Models\n(InterviewCategory,\nQuestion, Session, Result)"]
        SP[SharedPreferences]
    end
    S --> SV
    S --> TH
    SV --> M
    SV -->|"HTTP + JWT"| API["FastAPI Backend"]
    TH --> SP
```

`ApiService` handles all HTTP communication, JWT token storage, automatic session expiry, and result polling (retries up to 30 × 2 s while the backend runs AI analysis).

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.27.1 (Dart ≥ 3.6) |
| Routing | GoRouter 14.6 |
| Camera | `camera` plugin |
| Charts | fl_chart |
| HTTP | `http` + `http_parser` |
| Storage | SharedPreferences |
| File picking | file_picker |
| External links | url_launcher |
| Permissions | permission_handler |
| Backend | FastAPI + PostgreSQL *(separate repo)* |
| Dev server | Docker + Flutter web-server |
| Production | Docker + Nginx Alpine |
| CI/CD | GitHub Actions → GHCR → Docker Swarm |

---

## Requirements

- **Docker** (recommended) — Docker Desktop or Docker Engine
- **Or** Flutter SDK ≥ 3.27.1 with web support enabled
- A running instance of the [Entrevista't backend](https://github.com/Entrevista-t/Back) for full functionality

---

## Getting Started

### Docker (Recommended)

1. **Clone the repository:**

```bash
git clone https://github.com/Entrevista-t/Front.git
cd Front
```

2. **Create an `.env` file** with the backend URL:

```env
API_URL=http://localhost:5000
```

3. **Use the interactive launcher:**

```powershell
./start.ps1
```

This opens a menu with all common tasks (dev server, prod build, tests, APK build, etc.). Choose **option 1** to start the dev server with hot reload at `http://localhost:8080`.

Or start manually:

```bash
docker-compose -f docker-compose-dev.yml up -d --build
```

### Local Flutter

```bash
flutter pub get
flutter run -d web-server --web-port 8080 --dart-define=API_URL=http://localhost:5000
```

---

## Available Commands

All commands can be run via `./start.ps1` or directly:

| Task | Command |
|------|---------|
| **Dev server** (hot reload) | `docker-compose -f docker-compose-dev.yml up -d --build` |
| **Production build** | `docker build --build-arg API_URL=<url> -t entrevistat .` |
| **Run tests** | `docker run --rm -v "${PWD}:/app" -w /app ghcr.io/cirruslabs/flutter:3.27.1 bash -lc "flutter pub get && flutter test"` |
| **Lint / analyse** | `docker run --rm -v "${PWD}:/app" -w /app ghcr.io/cirruslabs/flutter:3.27.1 bash -lc "flutter pub get && flutter analyze"` |
| **Build APK** | `flutter build apk --release --dart-define=API_URL=<url>` |
| **View logs** | `docker logs -f flutter_hot_reload` |
| **Stop containers** | `docker-compose -f docker-compose-dev.yml down` |

### `start.ps1` Menu

| # | Option |
|---|--------|
| 1 | Run DEV mode (hot reload on `:8080`) |
| 2 | Run PROD mode (Nginx on `:8080`) |
| 3 | View live logs |
| 4 | Stop all containers |
| 5 | Run tests |
| 6 | Build Android APK |
| 7 | Generate app icons |
| 8 | Exit |

### Browser tests

`e2e/` holds Playwright tests of the web build. They answer the API themselves: no backend is needed and nothing real is called. Build with the test address, serve it with the repository's nginx files, and run them:

```bash
flutter build web --release --no-tree-shake-icons --no-web-resources-cdn --dart-define=API_URL=http://localhost:4422
docker run -d --name entrevistat-web -p 127.0.0.1:4421:80 \
  -v "$PWD/build/web:/usr/share/nginx/html:ro" \
  -v "$PWD/nginx.conf:/etc/nginx/conf.d/default.conf:ro" \
  -v "$PWD/security-headers.conf:/etc/nginx/snippets/security-headers.conf:ro" \
  nginx:alpine
cd e2e && npm ci && npx playwright install chromium-headless-shell && npx playwright test
```

---

## CI/CD

`.github/workflows/test.yml` analyzes, tests and builds every pull request and runs the browser tests on the build.

`.github/workflows/deploy-prod.yml` deploys to production:

1. **Trigger** — push to `main`
2. **Build** — multi-stage Docker image with the production `API_URL` baked in
3. **Push** — image is pushed to GitHub Container Registry (GHCR)
4. **Deploy** — SSH into the production swarm manager and update the running service

---

## Project Structure

```
Front/
├── assets/
│   ├── fonts/
│   │   ├── Gambetta/          # Serif — headlines
│   │   ├── Satoshi/           # Sans-serif — body text
│   │   └── Noto/              # Noto Sans — fallback / secondary
│   └── images/
│       └── logo_entrevistat.png
├── lib/
│   ├── main.dart              # Entry point, routes, theme toggle
│   ├── models/                # Data models (fromJson)
│   ├── screens/               # 10 routed screen widgets
│   ├── services/              # API service (HTTP, auth, polling), demo data, navigation
│   ├── theme/
│   │   ├── app_colors.dart    # Light + dark colour palettes
│   │   ├── app_spacing.dart   # Spacing, radius, shadow tokens
│   │   ├── app_text.dart      # Text styles
│   │   ├── app_theme.dart     # ThemeData builder
│   │   ├── breakpoints.dart   # Screen sizes
│   │   ├── motion.dart        # When things may move
│   │   └── theme_notifier.dart # Light / dark, remembered
│   └── widgets/               # Reusable UI components
├── web/                       # Flutter web shell (index.html, manifest, icons)
├── test/                      # Unit and widget tests
├── e2e/                       # Browser tests (Playwright)
├── Dockerfile                 # Production (multi-stage → Nginx)
├── DockerfileDev              # Development (hot reload)
├── docker-compose-dev.yml     # Dev compose config
├── nginx.conf                 # Nginx SPA fallback config
├── security-headers.conf      # Response headers
├── start.ps1                  # Interactive PowerShell launcher
├── pubspec.yaml               # Dependencies & asset declarations
└── .github/
    ├── copilot-instructions.md
    └── workflows/
        ├── deploy-prod.yml    # CI/CD: build → GHCR → Docker Swarm deploy
        └── test.yml           # Analyze, tests, browser tests
```

---

## Configuration

| Variable | Where | Purpose |
|----------|-------|---------|
| `API_URL` | `.env` / `--dart-define` | Backend API base URL |
| `kDevBypassLogin` | `lib/main.dart` | Skip auth for UI development (debug builds only) |

The `.env` file is read by Docker Compose and `start.ps1`. For local Flutter development, pass the URL via `--dart-define=API_URL=...`.

---

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

Please ensure `flutter analyze` reports **0 issues** before submitting.

---

## License

This project is licensed under the [GNU Affero General Public License v3.0](LICENSE).

You are free to use, modify, and distribute this software under the terms of the AGPL-3.0. Any modified version that is accessible over a network must also be made available under the same license.

See the [LICENSE](LICENSE) file for the full text.
