# 🌿 Lumad Lingua (Mansaka Language Preservation Platform)

An interactive, gamified mobile application built in Flutter dedicated to preserving, teaching, and celebrating the indigenous **Mansaka language** and cultural heritage of Mindanao, Philippines.

---

## 🚀 Key Features

### 📚 Interactive Learning Path & Gamification
- **Serpentine Curriculum Map:** Winding unit maps with stage progress rings, unlocked lesson checkpoints, and unit reward chests.
- **Interactive Drills:** Multiple choice, listening comprehension, word arrangement, word matching, and pronunciation recording challenges.
- **Heart & Stamina System:** 5-heart lesson stamina system with crystal refills and quick practice regeneration.
- **Leveling & Cultural Badges:** XP-driven level progression with ancestral rank titles ranging from *Beginning Learner 📚* to *Datu Honor Elder 👑*.

### 📖 Mansaka Dictionary & Study Bookmarks
- **Search & Category Filters:** Search Mansaka and English translations across categories (*Noun*, *Verb*, *Greeting*, *Phrase*, *General*).
- **Persistent Study Bookmarks:** Bookmark vocabulary items to study in a dedicated *Saved* filter view.
- **Slow-Motion Reference Audio:** Native speaker reference audio player with `1.0x`, `0.75x`, and `0.5x` slow-motion speed controls.

### 🎙️ Pronunciation Lab & On-Device ML
- **16-bit PCM Audio Analysis:** Parses recorded audio bytes to extract RMS energy, Zero Crossing Rates (ZCR), and 13-coefficient MFCC feature vectors.
- **Acoustic Trajectory Evaluation:** Evaluates pronunciation accuracy via Dynamic Time Warping (DTW) and Hidden Markov Model (HMM) matrix alignment.
- **Sentiment & Text Classifiers:** On-device classifiers including Naive Bayes, Support Vector Machine (SVM), and Logistic Regression for text/sentiment processing.
- **Dynamic Admin Configuration:** Seamlessly switches active ML algorithms (`dtw_only`, `hmm_only`, `dtw_hmm`, `naive_bayes`, `svm`, `ensemble`) via Cloud Firestore `admin_config`.
- **Side-by-Side Re-listening:** Compare your past recorded voice attempts side-by-side with native elder reference audio, pitch contours, and audio waveforms.

### ⚔️ Lingua Duels PvP Arena
- **Live Matchmaking Timer:** 20-second active human listener countdown timer querying open waiting sessions in Cloud Firestore.
- **AI Bot Match Choice:** User choice modal prompting players to battle against the *AI Rival (Bot)* or search again if no human opponent joins within 20 seconds.
- **Dynamic Speed Scoring:** Speed-bonus scoring and HP damage meters.

### 💎 Crystal Shop & Customizations
- **Streak Freeze Protection (🧊):** Protects daily practice streaks if a learner misses a day due to travel or work.
- **Profile Cosmetics:** Unlockable Lumad ancestral avatar frames, tribal pattern banners, and seasonal *Royal Crimson & Gold* theme passes.
- **XP Double Boosters:** 24-hour 2x XP booster passes that double earned XP on all completed drills.

### 🏫 Educator Classrooms
- **Class Join Codes:** Enter teacher class codes (e.g. `MANSAKA101`) to link progress to an educator's roster.
- **Roster Enrollment:** Stream assigned learning units and classroom announcements.

### ⏰ Practice Reminders & Notifications
- **Scheduled Notifications:** Native OS practice reminders via `flutter_local_notifications`.
- **Custom Time Selection:** Time picker in App Settings to select custom practice times (e.g. `8:30 PM`).

### 👤 Authentication, Offline Sync & Guest Mode
- **Firebase Auth:** Email/password login, user registration, and live password reset email dispatch.
- **Supabase Storage:** High-performance audio asset delivery and cloud storage.
- **Offline Sync & Caching:** Robust local caching via `shared_preferences` and SQLite (`sqflite`) with offline queue sync.
- **Guest Exploration:** Full guest access to learning paths, dictionary, pronunciation lab, and PvP duels, with in-memory session tracking.

---

## 🛠️ Tech Stack & Architecture

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter SDK (Dart 3) |
| **State Management** | Riverpod (`flutter_riverpod`) |
| **Navigation** | GoRouter (`go_router`) |
| **Authentication & Backend** | Firebase Authentication (`firebase_auth`) & Cloud Firestore (`cloud_firestore`) |
| **Cloud Storage** | Supabase Storage (`supabase_flutter`) |
| **Local Database & Cache** | SQLite (`sqflite`), `shared_preferences` |
| **Audio Recording & Playback** | `record` & `just_audio` |
| **Connectivity & Notifications** | `connectivity_plus`, `flutter_local_notifications` |
| **UI & Animations** | `google_fonts`, `flutter_animate`, `confetti`, `flutter_svg`, `lottie` |

---

## 📂 Project Structure

```
lib/
├── algorithms/         # On-device ML algorithms (DTW, HMM, Pitch Contour, Naive Bayes, SVM, Logistic Regression)
├── config/             # App routing, themes, colors, typography, and spacing
├── data/               # Local fallback datasets (lessons, vocabulary, achievements, progress)
├── models/             # Data models (user, lesson, activity, quest, duel, shop, pronunciation, sentiment)
├── providers/          # Riverpod state notifiers & providers
├── repositories/       # Data repository implementations (Firebase Firestore, Auth, Sentiment, Dictionary)
├── screens/            # Application screens (home, learning, dictionary, arena, profile, shop, classroom, pronunciation)
├── services/           # Backend & local services (Admin config, classroom, database, duel, FastAPI, Firestore, local ML, notification, offline sync, Supabase audio)
├── utils/              # Helper utilities (localizations, audio cache, audio helper, formatters, level helper, validators)
└── widgets/            # Reusable UI components (audio players, waveforms, pitch contours, navigation bars, brand buttons/cards)
```

---

## ⚙️ Getting Started & Installation

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart ^3.13.7)
- Android Studio / VS Code with Flutter and Dart extensions
- JDK 17 with Java 8+ Core Library Desugaring enabled

### Setup Steps

1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-username/lumad_lingua.git
   cd lumad_lingua
   ```

2. **Install Flutter package dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase & Supabase:**
   - Ensure `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) are properly placed in your platform directories.
   - Configure Supabase credentials in `lib/services/supabase_audio_service.dart`.

4. **Run the application:**
   ```bash
   flutter run
   ```

---

## 🧪 Testing & Quality Assurance

Run unit tests and widget tests using:
```bash
flutter test
```

Run integration tests:
```bash
flutter test integration_test/app_flow_test.dart
```

---

## 📜 License
Built with passion for Lumad cultural preservation and indigenous language heritage learning in Mindanao, Philippines.
