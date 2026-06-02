<div align="center">

<img src="icon.svg" alt="AlertX Logo" width="96"/>

# AlertX
### Smart Emergency Health Alert System

[![License: MIT](https://img.shields.io/badge/License-MIT-red.svg)](./LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Enabled-FFCA28?logo=firebase)](https://firebase.google.com)
[![PWA](https://img.shields.io/badge/PWA-Ready-5A0FC8?logo=pwa)](https://web.dev/progressive-web-apps/)
[![Platform](https://img.shields.io/badge/Platform-Web%20%7C%20Android%20%7C%20iOS-informational)](https://github.com/ecclesiastescherubin1-spec/AlertX)

*Instant emergency alerts. Real-time location. Life-saving speed.*

[Live Demo](#-running-the-web-prototype) · [Features](#-features) · [Tech Stack](#-tech-stack) · [Setup](#-setup--installation) · [Contributing](#-contributing)

</div>

---

## 🚨 The Problem

Every second counts in a medical emergency. Yet millions of elderly people, individuals with chronic conditions, and those living alone face a terrifying reality: when a heart attack, stroke, fall, or seizure strikes, they may be **completely unable to call for help**.

Existing emergency systems focus on treatment *after* hospital arrival — not on the critical minutes before. AlertX bridges this gap.

---

## 💡 The Solution

AlertX is a **cross-platform emergency health alert system** that lets users trigger SOS alerts through a single tap or an automatic shake/fall detection. The moment an alert fires, it:

- 📍 **Shares live GPS location** with all emergency contacts
- 🏥 **Transmits the patient's medical profile** (blood type, allergies, medications, chronic conditions)
- 🔔 **Pushes real-time notifications** to caregivers via Firebase Cloud Messaging
- 🗺️ **Streams a live location map** so caregivers can navigate directly to the patient
- ⏱️ **Logs every alert** with timestamps for medical review

---

## 👥 Target Audience

| Group | Need |
|---|---|
| 🧓 Elderly individuals | Simple one-touch SOS without complex navigation |
| 🏠 People living alone | Automatic fall/shake detection as a safety net |
| 💊 Patients with chronic conditions | Instant sharing of medical history with responders |
| 👨‍⚕️ Caregivers & family members | Real-time alerts, live map, and health card access |

---

## ✨ Features

### 🌐 Web Prototype (PWA)
- **Pulsing SOS Button** with 5-second cancel countdown
- **Audio Siren** via Web Audio API + haptic vibration feedback
- **Shake / Fall Detection** using device accelerometer
- **Real-time Sync** between patient and caregiver views (WebSocket/MQTT)
- **Live Map** powered by Leaflet.js with coordinate path tracing
- **Digital Health Card** stored offline in `localStorage`
- **Installable PWA** — works on mobile and desktop browsers

### 📱 Flutter Mobile App
- **Firebase Authentication** — secure email/password login
- **Firestore Database** — patient and caregiver profile storage
- **Firebase Realtime Database** — live GPS coordinate streaming
- **Firebase Cloud Messaging** — push notifications to caregivers
- **Caregiver Linking** — sync via unique 6-character code
- **Patient Dashboard** — one-touch SOS, vitals display, alert history
- **Caregiver Dashboard** — linked patient list with live status
- **Emergency Contacts Manager** — store and manage contacts
- **Dark Premium UI** — glassmorphism design with micro-animations

---

## 🛠️ Tech Stack

```mermaid
graph TD
    A["📱 Flutter App (iOS / Android)"] -->|Auth & Profiles| B["🔥 Firebase Auth + Firestore"]
    A -->|Live GPS Stream| C["📡 Firebase Realtime Database"]
    A -->|Push Alerts| D["🔔 Firebase Cloud Messaging"]
    E["🌐 Web PWA (HTML/CSS/JS)"] -->|Real-time Sync| F["📶 MQTT / WebSocket Broker"]
    B & C & D --> G["👨‍⚕️ Caregiver App / Dashboard"]
```

| Layer | Technology | Purpose |
|---|---|---|
| Mobile Frontend | Flutter 3.x | Cross-platform iOS & Android app |
| Web Frontend | HTML5 / CSS3 / Vanilla JS | PWA prototype |
| Authentication | Firebase Auth | Secure email/password login |
| Database | Cloud Firestore | Patient & caregiver profiles |
| Real-time | Firebase Realtime DB | Live GPS coordinate sync |
| Notifications | Firebase Cloud Messaging | Push alerts to caregivers |
| Maps | Leaflet.js / flutter_map | Live location visualization |
| Fonts | Google Fonts (Inter + Outfit) | Premium typography |

---

## 📁 Project Structure

```
AlertX/
├── index.html          # Web PWA entry point
├── app.js              # Web app logic (SOS, map, sensors, sync)
├── style.css           # Premium dark UI styles
├── sw.js               # Service Worker (offline PWA support)
├── manifest.json       # PWA manifest (install metadata)
├── icon.svg            # App icon
├── README.md           # This file
├── LICENSE             # MIT License
└── mobile/             # Flutter mobile app
    ├── pubspec.yaml    # Flutter dependencies
    └── lib/
        ├── main.dart                   # App entry & Firebase init
        ├── firebase_options.dart       # ⚠️ Not committed (add locally)
        ├── theme/
        │   └── app_theme.dart          # Dark theme, colors, fonts
        ├── screens/
        │   ├── splash_screen.dart      # Animated splash
        │   ├── login_screen.dart       # Login & registration
        │   ├── patient_dashboard.dart  # Patient home screen
        │   ├── caregiver_screen.dart   # Caregiver home screen
        │   ├── sos_screen.dart         # SOS alert trigger
        │   ├── contacts_screen.dart    # Emergency contacts
        │   └── profile_screen.dart     # Health profile
        └── services/
            ├── auth_service.dart       # Firebase Auth logic
            ├── alert_service.dart      # SOS alert management
            ├── location_service.dart   # GPS tracking
            └── sensor_service.dart     # Accelerometer / fall detection
```

---

## ⚙️ Setup & Installation

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) ≥ 3.2.0
- [Firebase CLI](https://firebase.google.com/docs/cli)
- [Node.js](https://nodejs.org/) (for web dev server)
- A Firebase project (see below)

---

### 🌐 Run the Web Prototype

```bash
# Clone the repository
git clone https://github.com/ecclesiastescherubin1-spec/AlertX.git
cd AlertX

# Start a local server
npx -y http-server -p 8080

# Open in browser
# http://localhost:8080
```

The web prototype works **entirely offline** — no Firebase setup required.

---

### 📱 Run the Flutter Mobile App

#### 1. Firebase Setup

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com)
2. Enable **Authentication → Email/Password**
3. Create a **Firestore Database** (start in test mode)
4. Create a **Realtime Database** (start in test mode)
5. Install the [FlutterFire CLI](https://firebase.flutter.dev/docs/cli):
   ```bash
   dart pub global activate flutterfire_cli
   ```
6. Generate `firebase_options.dart`:
   ```bash
   cd mobile
   flutterfire configure --project=YOUR_PROJECT_ID
   ```

#### 2. Install Dependencies

```bash
cd mobile
flutter pub get
```

#### 3. Run the App

```bash
# Web
flutter run -d chrome

# Android (emulator or device)
flutter run -d android

# iOS (requires macOS)
flutter run -d ios
```

#### 4. Build for Production

```bash
flutter build web    # → build/web/
flutter build apk    # → build/app/outputs/flutter-apk/
flutter build ios    # → build/ios/
```

---

## 🔐 Firebase Security Rules

Add these Firestore rules in your Firebase Console:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /patients/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
      allow read: if request.auth != null;
    }
    match /caregivers/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
    match /alerts/{alertId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

---

## 🗺️ Roadmap

- [x] Web PWA prototype with real-time sync
- [x] Flutter app with Firebase Auth & Firestore
- [x] Patient & Caregiver registration flows
- [x] SOS alert trigger with countdown
- [x] Emergency contacts manager
- [ ] Push notifications via FCM
- [ ] Automatic fall detection (accelerometer threshold)
- [ ] Spring Boot REST API backend
- [ ] MySQL historical data archiving
- [ ] Apple Watch / WearOS companion app
- [ ] SMS fallback when internet is unavailable
- [ ] AI-powered vitals anomaly detection

---

## 🤝 Contributing

Contributions are welcome! Here's how to get started:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/YourFeature`
3. Commit your changes: `git commit -m "Add YourFeature"`
4. Push to the branch: `git push origin feature/YourFeature`
5. Open a Pull Request

Please make sure your code follows the existing style and includes appropriate comments.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](./LICENSE) file for details.

---

## 👤 Author

**Ecclesiastes Cherubin S**
- GitHub: [@ecclesiastescherubin1-spec](https://github.com/ecclesiastescherubin1-spec)

---

<div align="center">

Made with ❤️ to save lives — *AlertX: Because every second matters.*

</div>
