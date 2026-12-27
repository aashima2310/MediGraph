# MediGraph

Flutter frontend for organizing family medical records and opening answers with document and page references. MediGraph does not diagnose or prescribe.

## Run

From this directory, run `flutter run`. To run in Chrome, use `flutter run -d chrome`. The app opens the welcome screen and uses fictional local data by default.

Run `dart format .`, `flutter analyze`, and `flutter test` to verify the project.

## Demo flows

- Welcome and local demo sign-in lead to the home and profile selector.
- Add a document using the file picker, camera, or sample report. Review and approve or correct the fictional extracted value before saving.
- Timeline entries, comparison results, visit records, and answers open their source page.
- MediRoute links the timeline, documents, and visit preparation. Tasks require confirmation.
- The raised microphone opens recording, playback, and submission. Browser recording requires microphone permission.
- Family profiles, insurance, emergency details, document deletion, and language settings are available from the family and settings screens.

Demo changes live in memory and reset when the app restarts. Demo sign-in does not send or verify codes. Demo uploads do not perform OCR, and demo audio is not transcribed. Source pages are fictional representations.

## API integration

Use `flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=<base-url>` to select the FastAPI repository. The app communicates with the configured HTTP API only.

The request and response envelopes are provisional. Confirm them with the backend before using real records. Profile and document lists, deletion, insurance, emergency details, reminder lists, and settings still use local demo data. Do not use demo profile IDs with real records. Original-file preview and persistent storage await backend contracts. Search for `TODO(backend)` and `TODO(db)` for integration points.

## Layout

- `lib/core/` contains configuration, theme, language strings, and routing.
- `lib/data/` contains models, repositories, providers, and local workspace state.
- `lib/widgets/` contains shared controls, navigation, motion, and custom painters.
- `lib/features/` contains the screens.
- `assets/mock/` contains fictional records and workspace data.
- `assets/fonts/` contains Outfit and Noto Sans Devanagari with their OFL licenses.
- `test/` contains widget, repository, language, and audio-format tests.

## Design references

The requested `design_reference/` folder was absent from the workspace. Screens use the supplied design tokens and screen descriptions. Compare them with the reference PNGs and HTML when those files become available.
