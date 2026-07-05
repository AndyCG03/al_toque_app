# Repository Guidelines

## Project Structure & Module Organization
This is a Flutter app. Source code lives in `lib/`, with feature screens under `lib/features/` and shared code under `lib/core/`:
- `lib/main.dart` and `lib/app.dart` bootstrap the app.
- `lib/core/` contains shared services, cubits, models, and theme code.
- `lib/features/` contains UI by feature, such as `calculator`, `rates`, and `settings`.
- `assets/` stores images and other bundled files. The `.env` file is also declared as an asset.
- Platform folders are standard Flutter outputs: `android/`, `ios/`, `web/`, `linux/`, `macos/`, and `windows/`.
- Tests belong in `test/`.

## Build, Test, and Development Commands
Run all commands from `C:\Almacen\Proyectos\Proyectos Flutter\al_toque\app`.
- `flutter pub get`: install dependencies.
- `flutter run`: start the app on the connected device or emulator.
- `flutter analyze`: run static analysis with `flutter_lints`.
- `flutter test`: execute widget/unit tests in `test/`.
- `dart run build_runner build --delete-conflicting-outputs`: regenerate code for files like `lib/core/models/rate_model.g.dart`.

## Coding Style & Naming Conventions
Follow the default Flutter/Dart style enforced by `analysis_options.yaml`.
- Use 2-space indentation and trailing commas where they improve formatting.
- Use `snake_case.dart` for file names and `PascalCase` for classes, widgets, cubits, and models.
- Keep feature-specific UI inside the matching feature directory.
- Prefer small, focused widgets and services over large monolithic files.

## Testing Guidelines
There are no custom test helpers in the repo yet, so use standard Flutter tests in `test/`.
- Name test files `*_test.dart`.
- Group widget tests by screen or behavior, for example `calculator_screen_test.dart`.
- Add tests for state changes, API parsing, and UI rendering when changing shared logic.

## Commit & Pull Request Guidelines
Git history shows short imperative commits such as `Initial commit`, `update README.md`, and `add .env, fix calculator`.
- Keep commit messages brief and action-oriented.
- PRs should describe the change, mention any config or environment updates, and include screenshots for UI changes.
- If a PR affects assets or `.env` usage, note the required setup steps clearly.

## Configuration Notes
Do not commit secrets. Copy `.env.example` to `.env` locally and keep API tokens out of version control.
