# Church Ministry Planner

**Released by King City Church IT Ministry**

This application is released as an open-source project by the King City Church IT Ministry to support churches worldwide in planning, coordinating, and managing their services and volunteer teams. 

---

## Overview

The **Church Ministry Planner** is a cross-platform mobile scheduling app built with Flutter. It is designed to bring clarity, reduce scheduling conflicts, and streamline team coordination for leaders and volunteers.

### Key Features
- **Team Management & Scheduling**: Assign roles (e.g., Vocals, Camera, Usher) to volunteers for specific services.
- **Announcement Board**: Publish updates, schedules, and important information to all team members.
- **Documents & Media**: Share resources, training guides, and sheets securely with the team.
- **Google Calendar Sync**: Sync upcoming services directly with the user's personal Google Calendar.
- **Role-Based Access Control**:
  - **IT Admin**: Super admin privileges.
  - **Admin**: Overall schedule, team, and member management.
  - **Leaders**: Manage specific teams and coordinate service roles.
  - **Volunteers**: View schedules, respond to assignments, and access documents.

---

## Quick Start Guide

Since this repository contains only the core application source code (`lib/` and `assets/`), you will need to initialize a fresh Flutter project and copy these files into it. Follow the steps below to get the project running.

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version `3.10.3` or higher recommended)
- [Dart SDK](https://dart.dev/get-started)
- A Firebase project (for Authentication & Cloud Messaging)
- A Supabase project (for Database & Storage)

---

### Step-by-Step Initialization

#### 1. Create a New Flutter Project
Open your terminal and run the following command to create a fresh Flutter project:
```bash
flutter create --org com.yourchurch planner
cd planner
```

#### 2. Copy the Source Files
1. Delete the default `lib` folder and any `assets` folder in your newly created project.
2. Copy the `lib/` and `assets/` folders from this downloaded repository into your new project's root folder.

#### 3. Install Dependencies
Add the required dependencies to your new project. Run these commands in your project directory:

```bash
# Core & State Management
flutter pub add flutter_riverpod go_router google_fonts intl equatable json_annotation uuid table_calendar fl_chart shared_preferences connectivity_plus collection timezone

# Integration & Auth
flutter pub add firebase_core firebase_auth google_sign_in googleapis http supabase_flutter googleapis_auth extension_google_sign_in_as_googleapis_auth

# Notifications & Media
flutter pub add file_picker url_launcher path_provider flutter_local_notifications

# Firebase Core Services
flutter pub add firebase_crashlytics firebase_analytics firebase_messaging firebase_in_app_messaging firebase_app_installations

# Dev Dependencies
flutter pub add --dev build_runner json_serializable
```

#### 4. Configure Assets in `pubspec.yaml`
Open your newly generated `pubspec.yaml` file and add the asset paths under the `flutter:` block:
```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/
    - assets/privacy_policy.txt
```

#### 5. Configure Backend Services (Firebase & Supabase)

##### Firebase Setup
1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Email/Password** and **Google** Sign-In providers in Firebase Authentication.
3. Register your Android and iOS apps with the package name you used (e.g. `com.yourchurch.planner`).
4. Download the `google-services.json` (for Android) and `GoogleService-Info.plist` (for iOS) and place them in:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`
5. Replace the placeholder values in `lib/firebase_options.dart` with the configuration options provided by Firebase.

##### Supabase Setup
1. Create a project in the [Supabase Dashboard](https://supabase.com/).
2. Setup your database tables (e.g., `profiles`, `ministry_teams`, `team_members`, `announcements`, `media_items`).
3. Set up Rowan/RLS policies for secure access.
4. Replace the database credentials in `lib/main.dart` with your Supabase URL and Anonymous Key:
   ```dart
   await Supabase.initialize(
     url: 'https://your-project.supabase.co',
     anonKey: 'YOUR_SUPABASE_ANON_KEY',
   );
   ```

#### 6. Run the Project
Get your dependencies resolved and run the project:
```bash
flutter pub get
flutter run
```

---

## Editing & Customizing
- **Branding**: Change the generic icon located at `assets/church_logo.png` to your church's logo.
- **Privacy Policy**: Update the information in `assets/privacy_policy.txt` to match your church's details.
- **About Us Page**: Customize the description in `assets/about_us.txt`.
