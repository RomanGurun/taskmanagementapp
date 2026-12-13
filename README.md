# Task Management App

[![CI](https://github.com/RomanGurun/taskmanagementapp/actions/workflows/ci.yml/badge.svg)](https://github.com/RomanGurun/taskmanagementapp/actions/workflows/ci.yml)

A clean, offline-first task management application built with **Flutter**, **Cubit**, and encrypted **Hive** storage. It supports creating, viewing, editing, completing, deleting, searching, filtering, and sorting tasks, with local persistence, light/dark themes, and end-to-end tests.

This project was built as a technical assignment for a Junior Flutter Developer position.

---

## Demo & Screenshots

- **App walkthrough video:** [Watch screen recording on Google Drive](https://drive.google.com/file/d/1fhUfKiIfD7yc0NAGHkAsInqiuC-xcyvg/view?usp=sharing)
- **Screenshots:** [Open Google Drive folder](https://drive.google.com/drive/folders/1ERXh1j1psiQVjSjcynV1PFqfLnEWRz1c?usp=share_link)
- **Android Release APK:** [Download app-release.apk on Google Drive](https://drive.google.com/file/d/1zpzICRxpF6n6yTKF_mlHBWHZyZexviH5/view?usp=sharing)

| Task list | Dark mode |
|---|---|
| ![Task list](screenshots/task_list.jpeg) | ![Dark mode](screenshots/dark_mode.jpeg) |

| Empty state | New task form | Delete confirmation |
|---|---|---|
| ![Empty state](screenshots/empty_state.jpeg) | ![New task form](screenshots/new_task_form.jpeg) | ![Delete confirmation](screenshots/delete_confirmation.jpeg) |

---

## Features

### Required

- **Task listing** with title, short description, priority (`Low`, `Medium`, `High`), due date, and explicit status badge (`Pending` / `Completed`).
- **Create task** with validated required title, optional description, priority selector, and required due date (with past-date overdue notice).
- **Task details & edit task**: tapping a task card opens `TaskDetailScreen` with full un-truncated notes and quick actions; tapping Edit opens `TaskFormScreen` pre-populated with existing values.
- **Delete task** with an explicit confirmation dialog from either the task list or detail screen.
- **Mark complete / pending** with immediate visual differentiation (circular checkbox, strikethrough title, `StatusBadge`, and subtle card tint).
- **Search by title**, **filter by status**, and **filter by priority** working together cleanly.
- **Encrypted local persistence** with Hive (`HiveAesCipher`) and hardware-backed key storage (`flutter_secure_storage`).
- **Empty & error states** for empty storage, empty filtered search results (with **Clear filters**), and retryable storage errors.

### Bonus

- Dark mode with a persisted preference (`ThemeCubit`).
- Deterministic sorting by due date, priority, or recently added (keeping pending tasks above completed ones).
- Overdue task indicators calculated by calendar day.
- Pull-to-refresh without clobbering existing content.
- Task statistics summary (total, pending, done).
- `TaskDetailScreen` for viewing complete task metadata and actions.
- Responsive, max-width-constrained layout for phones, tablets, and desktop.
- Integration test (`integration_test/app_test.dart`) and GitHub Actions CI (`.github/workflows/ci.yml`).

---

## Architecture

The project follows a **feature-first** structure with three layers inside the `tasks` feature:

```text
lib/
  main.dart                                   # Bootstrap with startup error recovery
  app.dart                                    # MaterialApp, BlocProviders, StartupErrorApp
  core/
    di/injection_container.dart               # get_it composition root & encrypted Hive setup
    errors/app_exception.dart                 # AppException, TaskStorageException, TaskValidationException
    security/
      encryption_key_provider.dart            # 256-bit AES key management via FlutterSecureStorage
      hive_box_opener.dart                    # Encrypted Hive box opener + legacy plaintext migration
    theme/app_theme.dart                      # Light and dark Material 3 themes
    theme/theme_cubit.dart                    # Persisted theme preference
    utils/date_formatter.dart
    widgets/                                  # Reusable snackbar, confirm dialog, empty & error views
  features/tasks/
    domain/
      entities/task.dart                      # Immutable Task entity, Priority enum, validation limits
      entities/task_filters.dart              # Status/priority/sort enums
      repositories/task_repository.dart       # Storage-agnostic repository interface
    data/
      models/task_model.dart                  # Versioned Map <-> Entity DTO with strict type checks
      datasources/task_local_data_source.dart
      datasources/hive_task_local_data_source.dart
      repositories/task_repository_impl.dart
    presentation/
      cubit/task_cubit.dart                   # CRUD, domain validation, concurrency guard, filter controls
      cubit/task_state.dart                   # Immutable state + pure visibleTasks derivation
      screens/task_list_screen.dart
      screens/task_detail_screen.dart
      screens/task_form_screen.dart
      utils/task_actions.dart                 # Shared navigation and confirmed delete helpers
      widgets/                                # TaskCard, StatusBadge, PriorityBadge, TaskActionErrorListener, filters, stats, search
```

### Dependency flow

```mermaid
flowchart LR
  UI[Widgets / Screens] --> Cubit[TaskCubit]
  Cubit --> Repo[TaskRepository interface]
  Repo --> DS[TaskLocalDataSource]
  DS --> Hive[(Encrypted Hive box)]
  KeyProvider[EncryptionKeyProvider] --> Hive
```

- **Domain** contains no Flutter or Hive imports.
- **Data** validates stored maps strictly in `TaskModel.fromMap`, isolates corrupt records in `HiveTaskLocalDataSource`, and wraps storage failures in `TaskStorageException`.
- **Presentation** talks only to `TaskRepository` via `TaskCubit`, keeping widgets free of business logic.
- **DI** wires encrypted storage and dependencies in `configureDependencies()`.

---

## Security & Data Integrity

- **Encryption at rest**: `tasks_box_v2` and `settings_box_v2` are encrypted with `HiveAesCipher` using a 256-bit random key stored in Android Keystore / iOS Keychain via `flutter_secure_storage` (`resetOnError: false`, `first_unlock_this_device`).
- **Safe plaintext migration**: `openEncryptedHiveBox` automatically migrates any legacy unencrypted box entries into the encrypted box and deletes the legacy plaintext file from disk.
- **Backup exclusion**: `android/app/src/main/AndroidManifest.xml` sets `android:allowBackup="false"` along with `backup_rules.xml` and `data_extraction_rules.xml` to block ADB/cloud extraction of local files.
- **Corrupt-record isolation**: A single malformed map in Hive is safely isolated rather than failing the entire task list load.
- **Concurrency & validation guards**: `TaskCubit` validates/normalizes inputs before persistence and tracks `busyTaskIds` to prevent duplicate overlapping writes on the same task.
- **Startup recovery**: `main.dart` catches initialization failures and presents `StartupErrorApp` with a retry path instead of crashing on launch.

---

## State management

**Flutter Bloc (Cubit)** is used throughout.

### `TaskCubit`

| Method | Responsibility |
|---|---|
| `loadTasks` / `refresh` | Read tasks from the repository; separate load errors from transient action errors |
| `saveTask` | Normalize due date, assign ID/created timestamp on create, and delegate to `addTask` / `updateTask` |
| `addTask` | Validate/normalize task, persist via repository, append to state |
| `updateTask` | Guard overlapping writes by task ID, validate, persist, replace by ID |
| `deleteTask` | Persist deletion, remove from state, clear filters if the last task was removed |
| `toggleCompletion` | Toggle completion status and persist through `updateTask` |
| `searchChanged` | Update the title search query |
| `statusFilterChanged` | Update the status filter (`All`, `Pending`, `Completed`) |
| `priorityFilterChanged` | Update the priority filter (`All`, `Low`, `Medium`, `High`) |
| `sortChanged` | Update the sort option (`Due date`, `Priority`, `Recently added`) |
| `clearFilters` | Reset search query and both filters |

### `ThemeCubit`

Stores the dark-mode flag in the encrypted settings box and degrades gracefully if persisting the preference fails.

---

## Packages

| Package | Purpose |
|---|---|
| `flutter_bloc` | Cubit state management |
| `equatable` | Value equality for entities and state |
| `get_it` | Dependency injection / service locator |
| `hive_ce` / `hive_ce_flutter` | Local persistence with AES-256 encryption |
| `flutter_secure_storage` | Hardware-backed storage for the Hive encryption key |
| `uuid` | Unique task IDs |
| `intl` | Due-date formatting |
| `bloc_test` | Cubit unit tests |
| `mocktail` | Test doubles |
| `integration_test` | End-to-end integration tests |
| `flutter_lints` | Static analysis rules |

---

## Setup and installation

### Requirements

- Flutter SDK with Dart `>=3.8.0`
- An Android/iOS emulator, simulator, or physical device

### Run the app

```bash
flutter pub get
flutter run
```

To run on a specific device:

```bash
flutter devices
flutter run -d <device-id>
```

### Build release APK

```bash
flutter build apk --release
```

---

## Running tests & checks

```bash
# Formatting check
dart format --output=none --set-exit-if-changed lib test integration_test

# Static analysis
flutter analyze

# All unit, repository and widget tests
flutter test

# With coverage
flutter test --coverage

# Integration test (on connected device/emulator or desktop test runner)
flutter test integration_test/app_test.dart
```

### Test suite overview

| Layer | Files | Coverage highlights |
|---|---|---|
| Security & Core | `test/core/security/`, `test/core/theme/` | Key generation/validation/errors, AES box cipher & plaintext migration, `ThemeCubit` persistence & error tolerance |
| Domain & Model | `test/features/tasks/domain/entities/task_test.dart`, `test/features/tasks/data/models/task_model_test.dart` | Calendar-day overdue logic, status labels, schema roundtrips, malformed field validation |
| Repository | `test/features/tasks/data/repositories/task_repository_impl_test.dart` | Real Hive CRUD, reopen persistence, corrupt entry isolation, closed-box & mocked `TaskStorageException` wrapping |
| Cubit | `test/features/tasks/presentation/cubit/task_cubit_test.dart` | All 10 required cases plus validation, update/delete errors, refresh preservation, concurrency lock, deterministic sort tie-breakers |
| Widget | `test/features/tasks/presentation/screens/` | List rendering, empty & no-results states, error retry, filters, sort, dark mode, end-to-end create/edit, delete dialog, `TaskDetailScreen` actions |
| Integration | `integration_test/app_test.dart` | Full end-to-end create, encrypted restart persistence, detail view, toggle, and delete flow |

All 67 unit, repository, security, theme, and widget tests pass alongside `dart format` and `flutter analyze` (0 issues) — view live workflow runs on [GitHub Actions](https://github.com/RomanGurun/taskmanagementapp/actions/workflows/ci.yml).
