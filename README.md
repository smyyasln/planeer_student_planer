<div align="center">
  <img src="assets/images/planer_logo.png" alt="Planer Logo" width="110" />
  <h1>Planer</h1>
  <p><strong>A simple student planner mobile application built with Flutter, Dart, and SQLite.</strong></p>
</div>

---

## 1. Overview

**Planer** is a clean, offline-first mobile application designed to help university students organize their courses and track assignment deadlines without requiring an account, internet connection, or external cloud services.

## 2. Purpose

Managing multiple courses, course codes, and assignment due dates across an academic semester can easily become disorganized when scattered across notes or paper planners. Planer was developed to provide a straightforward, local-storage solution focused strictly on essential academic tracking: **Courses → Assignments → Deadlines & Completion Status**.

## 3. Features

- **Home Dashboard (`HomeScreen`)**
  - Displays 4 dynamic summary cards: **Total Courses**, **Total Assignments**, **Pending Assignments**, and **Completed Assignments**.
  - Lists upcoming incomplete assignments sorted from earliest to latest deadline.
  - Calculates remaining or overdue calendar days using a timezone- and DST-safe UTC calendar-day comparison (`X gün kaldı`, `Bugün teslim`, `X gün gecikti`).
  - Highlights overdue items with a warning icon and `Gecikmiş` badge.
- **Courses Management (`CoursesScreen`)**
  - Add new courses with a course name and course code using form validation (empty inputs are blocked).
  - View all saved courses in a clean card layout with a helpful empty-state message when no courses exist.
  - Delete courses through a confirmation dialog (`Vazgeç` / `Dersi Sil`) with double-tap protection (`isDeleting`).
- **Assignments Management (`AssignmentsScreen`)**
  - Add assignments linked to an existing course via a required dropdown selector (`DropdownButton<String>`).
  - Prompts the user if no course exists yet before adding an assignment.
  - Pick due dates with Flutter's built-in Material 3 `showDatePicker`.
  - Edit existing assignments while preserving their `id` and completion status.
  - Toggle completion status with a `Checkbox` (completed assignments appear crossed out with a `Tamamlandı` badge).
  - Delete assignments through a confirmation dialog with double-tap protection.
- **Local SQLite Persistence (`DatabaseHelper`)**
  - Stores data locally in `ders_takip.db` on the device using a Singleton helper class.
  - Enables `PRAGMA foreign_keys = ON` and defines `ON DELETE CASCADE` between `courses` and `assignments` so deleting a course removes its related assignments automatically.
  - Uses parameterized `whereArgs` queries and `ConflictAlgorithm.abort` for safer inserts and updates.
  - Serializes database operations through a sequential async queue (`_enqueueOperation`) in `MainScreen` and keeps in-memory state unchanged if a database write fails.
- **Turkish Character Support & UI Polish**
  - Preserves Turkish characters (`ç, ğ, ı, İ, ö, ş, ü, Ç, Ğ, İ, Ö, Ş, Ü`) in inputs (`autocorrect: false`, `enableSuggestions: false`), UI rendering, and UTF-8 SQLite storage.
  - Includes `NoStretchScrollBehavior` to disable Android's default overscroll stretch deformation while preserving normal scrolling.

## 4. Technologies Used

| Technology | Role |
| :--- | :--- |
| **Flutter (`3.47.6`)** | Cross-platform UI toolkit and widget architecture |
| **Dart (`3.13.5`)** | Programming language with sound null safety and `async`/`await` |
| **SQLite** | Local embedded relational database supporting ACID transactions |
| **`sqflite` (`^2.4.7`)** | Flutter plugin for local SQLite access |
| **`path` (`^1.9.1`)** | Cross-platform database path handling |
| **`sqflite_common_ffi` (`^2.4.8`)** | Dev dependency for in-memory (`:memory:`) SQLite automated tests |
| **Material Design 3** | Modern UI components and Indigo color scheme |

## 5. Project Structure

```text
planeer_student_planer/
├── assets/
│   └── images/
│       └── planer_logo.png          # App logo used on the Home welcome card
├── lib/
│   ├── main.dart                    # App entry point, Material 3 theme & NoStretchScrollBehavior
│   ├── models/
│   │   ├── assignment.dart          # Assignment model with toMap() / fromMap()
│   │   └── course.dart              # Course model with toMap() / fromMap()
│   ├── screens/
│   │   ├── main_screen.dart         # Central StatefulWidget (State Lifting + BottomNavigationBar + async DB queue)
│   │   ├── home_screen.dart         # Summary cards, upcoming assignments & UTC remaining-day logic
│   │   ├── courses_screen.dart      # Course list, add dialog & delete confirmation dialog
│   │   └── assignments_screen.dart  # Assignment list, form dialog, DatePicker & completion toggle
│   └── services/
│       └── database_helper.dart     # Singleton SQLite manager (schema, FK/CASCADE & CRUD methods)
├── screenshots/                     # App screenshots captured from Pixel 7 Android emulator
├── test/
│   └── widget_test.dart             # 18 automated tests (9 widget tests + 9 unit tests)
├── android/                         # Android platform configuration & adaptive launcher icons
├── pubspec.yaml                     # Project metadata, dependencies & assets
└── README.md
```

## 6. Prerequisites

Before running this project locally, make sure you have:

- **Flutter SDK** (3.47+ recommended)
- **Dart SDK** (bundled with Flutter, 3.13+)
- **Android Studio / Android SDK** with an Android emulator (or a physical Android device with USB debugging enabled)
- **Git**

Verify your environment with:

```bash
flutter doctor
```

## 7. Getting Started (Running Locally)

1. **Clone the repository**

   ```bash
   git clone https://github.com/smyyasln/planeer_student_planer.git
   cd planeer_student_planer
   ```

2. **Install dependencies**

   ```bash
   flutter pub get
   ```

3. **Run static analysis**

   ```bash
   flutter analyze
   ```

4. **Run automated tests** (9 widget tests + 9 unit tests using in-memory SQLite)

   ```bash
   flutter test
   ```

5. **Launch the app** on a connected Android device or emulator

   ```bash
   flutter run
   ```

## 8. Building an Android APK

To build a **debug APK**:

```bash
flutter build apk --debug
```

Output path: `build/app/outputs/flutter-apk/app-debug.apk`

To build a **release APK**:

```bash
flutter build apk --release
```

Output path: `build/app/outputs/flutter-apk/app-release.apk`

*(For an existing debug install where you want to keep your local SQLite data, update in place with `adb install -r build/app/outputs/flutter-apk/app-debug.apk`.)*

## 9. Screenshots

<p align="center">
  <table>
    <tr>
      <td align="center"><img src="screenshots/app_icon.png" width="180" alt="App Icon" /><br /><sub>App Launcher Icon</sub></td>
      <td align="center"><img src="screenshots/home.png" width="180" alt="Home Dashboard" /><br /><sub>Home Dashboard</sub></td>
      <td align="center"><img src="screenshots/courses.png" width="180" alt="Courses Screen" /><br /><sub>Courses List</sub></td>
      <td align="center"><img src="screenshots/add_course.png" width="180" alt="Add Course Dialog" /><br /><sub>Add Course</sub></td>
    </tr>
    <tr>
      <td align="center"><img src="screenshots/delete_course.png" width="180" alt="Delete Course Confirmation" /><br /><sub>Delete Course Dialog</sub></td>
      <td align="center"><img src="screenshots/assignments.png" width="180" alt="Assignments Screen" /><br /><sub>Assignments List</sub></td>
      <td align="center"><img src="screenshots/add_assignment.png" width="180" alt="Add Assignment Dialog" /><br /><sub>Add Assignment</sub></td>
      <td align="center"><img src="screenshots/datepicker.png" width="180" alt="DatePicker" /><br /><sub>Due Date Picker</sub></td>
    </tr>
  </table>
</p>

## 10. Future Enhancements

- Local push notifications for upcoming assignment deadlines
- Course editing screen *(the `updateCourse` method is already implemented and unit-tested in `DatabaseHelper`)*
- Dark Mode theme toggle
- JSON / CSV export for local data backup
- iOS build and platform testing
