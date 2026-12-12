# Task Management App

A clean, offline-first task management application built with **Flutter**, **Cubit**
and **Hive**. It supports creating, editing, completing, deleting, searching,
filtering and sorting tasks, with local persistence and light/dark themes.

This project was built as a technical assignment for a Junior Flutter Developer
position.

---

## Screenshots

| Task list | Empty state |
|---|---|
| ![Task list](screenshots/task_list.png) | ![Empty state](screenshots/empty_state.png) |

| New task form | Delete confirmation | Dark mode |
|---|---|---|
| ![New task form](screenshots/new_task_form.png) | ![Delete confirmation](screenshots/delete_confirmation.png) | ![Dark mode](screenshots/dark_mode.png) |

> Screenshots are generated from the real widget tree with:
> `flutter test tool/generate_screenshots_test.dart`
> (regenerate after UI changes).

---

## Features

### Required

- **Task listing** with title, description, priority, due date and status.
- **Create task** with validated title and required due date.
- **Edit task** with the existing values pre-filled.
- **Delete task** with a confirmation dialog.
- **Mark complete / pending** from the task card.
- **Search by title**, **filter by status** and **filter by priority**.
  Search and both filters work together.
- **Local persistence** with Hive; tasks survive app restarts.
- **Empty state** when storage is empty and a separate "no results" state for
  active filters.

### Bonus

- Dark mode with a persisted preference.
- Sorting by due date, priority or recently added.
- Overdue task indicator.
- Pull-to-refresh.
- Task statistics (total / pending / completed).
- Responsive, max-width-constrained layout for tablets and desktop.

---


## Architecture

The project follows a **feature-first** structure with three layers inside the
`tasks` feature:

```text
lib/
  main.dart                          # Bootstrap: Hive init, DI, runApp
  app.dart                           # MaterialApp, providers, themes
  core/
    di/injection_container.dart      # get_it service locator
    errors/app_exception.dart        # Domain-safe exceptions
    theme/app_theme.dart             # Light and dark Material 3 themes
    theme/theme_cubit.dart           # Persisted theme preference
    utils/date_formatter.dart
    widgets/                         # Reusable app-wide widgets
  features/tasks/
    domain/
      entities/task.dart             # Immutable entity, Priority enum
      entities/task_filters.dart     # Status/priority/sort enums
      repositories/task_repository.dart
    data/
      models/task_model.dart         # Map <-> entity conversion
      datasources/task_local_data_source.dart
      datasources/hive_task_local_data_source.dart
      repositories/task_repository_impl.dart
    presentation/
      cubit/task_cubit.dart
      cubit/task_state.dart
      screens/task_list_screen.dart
      screens/task_form_screen.dart
      widgets/                       # Task card, filters, stats, search
```

### Dependency flow

```mermaid
flowchart LR
  UI[Widgets / Screens] --> Cubit[TaskCubit]
  Cubit --> Repo[TaskRepository interface]
  Repo --> DS[TaskLocalDataSource]
  DS --> Hive[(Hive box)]
```

- **Domain** contains no Flutter or Hive imports.
- **Data** converts `Task` entities to `TaskModel` maps and wraps storage
  failures in `TaskStorageException`.
- **Presentation** only talks to the `TaskRepository` contract, so Cubits are
  easy to unit test and storage can be replaced without touching the UI.
- **DI** uses `get_it`; Hive boxes and dependencies are wired in a single
  composition root (`configureDependencies`).

### Why this architecture?

- It keeps business rules (filtering, sorting, CRUD sequencing) out of widgets.
- The repository interface enables fast fakes/mocks in Cubit and widget tests.
- The `TaskModel` mapping isolates the persistence format from the domain.
- One `TaskCubit` owns the list and all list controls; filter results are a pure
  getter on `TaskState`, avoiding duplicated filtering logic in the UI.

---

## State management

**Flutter Bloc (Cubit)** is used throughout.

### `TaskCubit`

| Method | Responsibility |
|---|---|
| `loadTasks` / `refresh` | Read tasks from the repository, emit loading/success/failure |
| `addTask` | Persist a new task, insert it into state, return success |
| `updateTask` | Persist an edit, replace the task in state, return success |
| `deleteTask` | Persist deletion, remove from state, return success |
| `toggleCompletion` | Toggle status and persist through `updateTask` |
| `searchChanged` | Update the title query |
| `statusFilterChanged` | Update the status filter |
| `priorityFilterChanged` | Update the priority filter |
| `sortChanged` | Update the sort option |
| `clearFilters` | Reset search and both filters |

### `TaskState`

`TaskState` keeps:

- load status (`initial`, `loading`, `success`, `failure`),
- all tasks,
- search query,
- status/priority filter values,
- sort option,
- an optional user-facing error message.

`visibleTasks` applies search + status + priority filters and sorting as a pure
derivation. It also keeps pending tasks before completed ones. Statistics
(`totalCount`, `pendingCount`, `completedCount`) are derived from the same
source of truth.

Actions return `Future<bool>` so the form screen can decide whether to close,
while failures are surfaced through the Cubit and shown as a SnackBar by the
list screen's `BlocListener`.

### `ThemeCubit`

Stores the dark-mode preference in a Hive `settings_box`. The theme mode is
optional-box aware so widget tests can instantiate it without Hive.

---

## Local data persistence

Tasks are stored in a Hive box named `tasks_box`.

- Each task is stored as a plain `Map<String, dynamic>` keyed by task id.
- Dates are stored as ISO-8601 strings.
- No generated Hive adapters are required.
- Missing/unknown priority values fall back to `Medium`.
- Corrupt maps throw a `FormatException`, which the data source wraps in
  `TaskStorageException`.
- Empty storage returns an empty list and is treated as a successful load.

`Hive.initFlutter()` is called once in `configureDependencies()`.

---

## Packages

| Package | Purpose |
|---|---|
| `flutter_bloc` | Cubit state management |
| `equatable` | Value equality for entities and state |
| `get_it` | Dependency injection / service locator |
| `hive_ce` / `hive_ce_flutter` | Local persistence |
| `uuid` | Unique task ids |
| `intl` | Due-date formatting |
| `bloc_test` | Cubit tests |
| `mocktail` | Test doubles |
| `flutter_lints` | Lint rules |

---

## Setup and installation

### Requirements

- Flutter SDK with Dart `>=3.6.0` (developed with Flutter 3.52 / Dart 3.12)
- An emulator, simulator or physical device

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

The app starts with an empty task list. Use the **New task** button to create
your first task.

---

## Running tests

```bash
# Static analysis
flutter analyze

# All unit, repository and widget tests
flutter test

# With coverage
flutter test --coverage

# Regenerate README screenshots (optional)
flutter test tool/generate_screenshots_test.dart
```

### Test coverage

| Layer | File | Cases |
|---|---|---|
| Cubit | `test/features/tasks/presentation/cubit/task_cubit_test.dart` | Initial state, load success/empty/failure, add, update, delete, status filter, priority filter, search, combined search + filters, completion toggle, action failure, clear filters |
| Repository | `test/features/tasks/data/repositories/task_repository_impl_test.dart` | Fetch empty storage, add, multiple tasks, update, delete, persistence across box reopen, load/add/delete storage exceptions |
| Widget | `test/features/tasks/presentation/screens/task_list_screen_test.dart` | Task rendering, empty state, status filter, priority filter, search, no-results + clear, completion interaction, delete confirmation (cancel + confirm), form validation, edit pre-fill |

Widget tests use an in-memory `FakeTaskRepository`; repository tests use a real
temporary Hive box (plus a mocked data source for error paths).

---

## Error handling and edge cases

- Storage reads/writes are wrapped in `TaskStorageException`.
- Failed loads show a retryable error view; failed actions show a SnackBar and
  keep the current list intact.
- Empty storage is a success, not an error.
- Empty filter results show a dedicated state with a **Clear filters** action.
- Deleting requires explicit confirmation.
- Due dates are compared by calendar day, so "today" is not overdue even late
  in the day.
- Text controllers and Cubits are disposed correctly.
- `BuildContext` is re-checked after async gaps before navigation/SnackBars.

---

## Design decisions

- **Cubit over full Bloc**: each interaction maps to one clear method and there
  is no need for an event class per action.
- **Hive over SQLite/Isar**: offline-first, very small setup, no code
  generation, and easy to test with a temporary directory.
- **Repository interface**: keeps the Cubit independent of Hive and makes the
  test suite fast and deterministic.
- **Filtering in state**: `visibleTasks` is a pure getter, which makes combined
  search/filter/sort easy to test and impossible to desynchronise.
- **Single source of truth**: after a successful write the Cubit updates the
  in-memory list from the persisted entity rather than re-reading storage.

---

## Project status

- [x] Required CRUD, status, search, filters and persistence
- [x] Cubit + repository + widget tests
- [x] Empty and error states
- [x] Dark mode, sorting, overdue indicator, pull-to-refresh, statistics
- [x] README and screenshots
