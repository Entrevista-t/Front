# Copilot Instructions — Entrevista't (Flutter Frontend)

## Project overview

Flutter web app (also targeting mobile) for interview practice. Users pick a job category, answer timed questions on camera, and receive AI-evaluated feedback with scores and a PDF report. Backend is FastAPI + PostgreSQL (separate repo). **All UI text must be in Catalan. Code, comments, and docs in English.**

---

## Commands

### Development (Docker)
```powershell
# Interactive launcher — covers all common tasks
./start.ps1

# Start dev server with hot reload (option 1)
docker-compose -f docker-compose-dev.yml up -d --build
# App runs at http://localhost:8080

# Run tests (option 5)
docker run --rm -v "${PWD}:/app" -w /app ghcr.io/cirruslabs/flutter:3.27.1 bash -lc "flutter pub get && flutter test"

# Lint / analyze (option 6 or manual)
docker run --rm -v "${PWD}:/app" -w /app ghcr.io/cirruslabs/flutter:3.27.1 bash -lc "flutter pub get && flutter analyze"
```

### Local Flutter (no Docker)
```bash
flutter pub get
flutter run -d web-server --web-port 8080 --dart-define=API_URL=http://localhost:5000
flutter test                          # full suite
flutter test test/widget_test.dart    # single test file
flutter analyze                       # lint
flutter build apk --release --dart-define=API_URL=<url>
```

### Environment
Requires a `.env` file (copy from `.env.example`):
```
API_URL=http://localhost:5000
```

---

## Architecture

```
lib/
├── main.dart               # App entry, GoRouter config, ThemeData, theme toggle
├── models/
│   └── interview_models.dart   # All data classes (Question, InterviewResult, etc.)
├── screens/                # One file per screen
│   ├── landing_screen.dart         # Sign in or try the demo, labelled example cards, footer links
│   ├── login_screen.dart           # Login & register card (?mode=register)
│   ├── home_screen.dart            # Search, categories, figures
│   ├── interview_screen.dart       # Question, camera, recording, upload, its errors (+ interview_view.dart)
│   ├── report_sent_screen.dart     # Confirmation after sending
│   ├── results_screen.dart         # Report with five tabs (+ results_panels.dart)
│   ├── profile_screen.dart         # Evolution, reports, preferences, account deletion
│   ├── edit_profile_screen.dart
│   ├── faq_screen.dart             # 8 questions in Catalan
│   └── privacy_policy_screen.dart  # RGPD privacy policy (10 sections in Catalan)
├── services/
│   ├── api_service.dart        # All HTTP calls, token management
│   ├── demo_client.dart        # Answers the same calls in the demo, without a network
│   ├── demo_data.dart          # The demo's sample data
│   ├── nav.dart                # goApp(): stays in the demo or in the account
│   └── web_bridge.dart         # The few things that need the browser itself
├── theme/                      # Centralised design system
│   ├── app_colors.dart         # AppColors ThemeExtension (light + dark palettes)
│   ├── app_spacing.dart        # Spacing, radius, shadow, duration, curve tokens
│   ├── app_text.dart           # appText(): text styles
│   ├── app_theme.dart          # ThemeData builder (light + dark), font constants
│   ├── breakpoints.dart        # isPhone, isSide, isTiny
│   ├── motion.dart             # When things may move
│   └── theme_notifier.dart     # Light/dark mode toggle (ChangeNotifier)
└── widgets/                    # Reusable components
    ├── app_shell.dart              # Frame of every screen; one per screen
    ├── screen_title.dart           # The screen's title, takes the focus on opening; one per screen
    ├── app_pressable.dart          # Base of everything that can be pressed: focus ring, roles
    ├── app_button.dart, app_field.dart, segmented.dart, app_tabs.dart, tab_panel.dart
    ├── app_dialog.dart, step_dialog.dart, app_toast.dart
    ├── onboarding_dialog.dart, how_it_works.dart, home_tutorial_overlay.dart
    ├── message_view.dart           # Whole page that says one thing (errors)
    ├── help_shell.dart, footer_link.dart, account_menu.dart, profile_avatar.dart
    ├── score_ring.dart, score_chart.dart, metric_row.dart
    ├── app_icons.dart              # The app's own icons; no emoji, no Material icons
    └── balanced_text.dart, dot_grid_background.dart, floating_glass_card.dart
```

**No state management library** — all screens use `StatefulWidget` + `setState`. Auth token and user info are persisted via `SharedPreferences`.

**Navigation** uses GoRouter v14. Routes are defined in `main.dart`:
- `/landing` — landing page (initial route)
- `/login` — login/register (query param `?mode=register`)
- `/home` — main dashboard
- `/interview/:categoryId` — interview flow (query param `?name=`)
- `/results/:sessionId` — results view
- `/report-sent/:sessionId` — confirmation
- `/profile`, `/profile/edit` — user profile
- `/faq` — FAQ page
- `/privacy` — privacy policy

The screens from `/home` on, `/faq` and `/privacy` also exist under `/demo`, open to everybody.

The router redirects visitors without an account to `/landing`. A dev bypass (`kDevBypassLogin`, debug builds only) skips auth for UI review.

**API** calls live exclusively in `ApiService`. Results polling is handled there (30 attempts × 2 s). **Never call the network outside `ApiService._client`; the demo depends on it.** In the demo that client is `DemoClient`: no request, no camera, nothing stored.

---

## Theme & design conventions

**Light + dark theme** with a toggle button (bottom-right, on a phone in the header). Theme is managed by `ThemeNotifier` and `AppTheme.light()` / `AppTheme.dark()`.

### Design tokens (centralised in `lib/theme/`)

| Token | Purpose |
|---|---|
| `kAccent` (`#6366F1`) | Primary indigo accent |
| `kAccentTeal`, `kAccentAmber`, `kAccentRose`, `kAccentSky` | Secondary accent palette |
| `AppColors.light` / `AppColors.dark` | Full light/dark palettes (bg, glass, text, border, glow) |
| `kFontSerif` (`Gambetta`) | Headlines, display text |
| `kFontSans` (`Satoshi`) | Body text, labels, buttons |
| `kRadiusSm/Md/Lg/Xl/Glass/Pill/Full` | Border radius tokens |
| `kShadowSm/Md/Lg/Glass/Glow` | Box shadow presets |
| `kDurationFast/Normal/Slow/Entrance` | Animation duration presets |

Access theme-aware colours via `context.colors.bgBase`, `context.colors.textPrimary`, etc. (extension method on `BuildContext`).

### Visual style
- Calm pages with one thing to do each, on `DotGridBackground` (part of `AppShell`)
- **Animations** — short entrances; loops only through `MotionScope`, so that they stop with the reduced-motion setting and the "Atura el moviment" button
- **Responsive** — `context.isPhone`, `isSide` (a phone held sideways), `isTiny` from `breakpoints.dart`

---

## Code conventions

- **Files**: `snake_case.dart` — **Classes**: `PascalCase` — **Private members/methods**: `_prefixed`
- Screen class order: fields → `initState` → `dispose` → `build` → private helper methods
- Complex `build()` methods are broken into private `_buildXxx()` helpers
- Error messages shown to users must be in Catalan; throw `Exception('Catalan message')` from services
- Models define `fromJson()` factories
- Use existing design tokens from `app_colors.dart`, `app_spacing.dart`, and `app_theme.dart` — do not hardcode colours or dimensions
- Reusable widgets go in `lib/widgets/`, screen-specific widgets stay as private classes in the screen file