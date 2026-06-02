# AlertX — Smart Emergency Health Alert System

AlertX is a mobile-based emergency health alert system designed to solve delayed communication and response times during sudden medical emergencies (such as heart attacks, falls, strokes, or unconsciousness) for elderly people, individuals with chronic conditions, and those living alone.

---

## 📋 Table of Contents
1. [The Problem](#-the-problem)
2. [Target Audience](#-target-audience)
3. [Proposed Production Tech Stack](#-proposed-production-tech-stack)
4. [Current Web Prototype (PWA)](#-current-web-prototype-pwa)
5. [How to Run the Prototype](#-how-to-run-the-prototype)

---

## 🚨 The Problem

Within the healthcare and emergency response theme, the project aims to solve the problem of delayed communication and lack of immediate assistance during sudden medical emergencies. Many patients, especially elderly individuals and people with chronic illnesses such as heart disease, diabetes, epilepsy, or hypertension, may become unable to contact others during critical situations.

Existing emergency systems mainly focus on treatment after reaching hospitals and do not provide a fast, simple, and health-aware alert mechanism that can instantly notify caregivers or family members. In many cases, valuable time is lost because the patient cannot make a phone call or explain their medical condition during an emergency.

### The Solution
AlertX addresses this gap by providing an emergency alert system that allows users to trigger alerts through simple actions such as shaking the phone or pressing an emergency button. The system automatically sends notifications, live location, and important medical information to predefined emergency contacts, enabling quicker response and improving patient safety during critical situations.

---

## 👥 Target Audience

* **Patients at Risk**: Elderly people, individuals living alone, and patients with chronic health conditions (e.g., heart disease, epilepsy, diabetes, hypertension).
* **Caregivers & Family Members**: Relatives and medical professionals who need instant health alerts and real-time location updates to provide quick assistance during critical situations.

---

## 🛠️ Proposed Production Tech Stack

For the production-ready implementation, the following architecture is recommended:

```mermaid
graph TD
    A[Flutter Mobile App - iOS/Android] -->|HTTPS REST APIs| B[Spring Boot Backend]
    A -->|Live Sync & Notifications| C[Firebase Cloud Messaging/Firestore]
    B -->|Relational Data| D[(MySQL Database)]
    C -->|Real-time SOS Events| E[Caregiver Mobile App]
```

### 1. Frontend (Mobile App): **Flutter**
* **Why**:
  * **Single Codebase**: Develop once for both iOS and Android, maximizing development speed.
  * **Hardware Integration**: Easy access to native mobile hardware APIs, including the accelerometer (for shake/fall detection) and GPS (for live location tracking).
  * **Rich UI & Micro-animations**: Build highly polished, premium interfaces with fast rendering speeds.
  * **Industry Standard**: High market demand and strong resume value for developers.

### 2. Backend API: **Spring Boot**
* **Why**:
  * **Enterprise Ready**: Leverage Java's robust environment, dependency injection, and security filters (Spring Security).
  * **RESTful Services**: Easy mapping of secure endpoints for patient registration, medical profile management, and contact records.
  * **Employment Value**: Industry-standard backend framework highly favored by enterprise employers.

### 3. Database: **Firebase & MySQL (Hybrid)**
* **Why**:
  * **Firebase (Real-time Operations)**: Handles instant push notifications, real-time live location coordinate sync, and active SOS alerting events with sub-second latency.
  * **MySQL (Relational Storage)**: Safely archives historical medical profiles, emergency logs, caregiver linkages, and relational contact information.

---

## 📱 Current Web Prototype (PWA)

To demonstrate the core concept immediately in any web browser, the current workspace contains a standalone **Progressive Web App (PWA)** prototype implementing the real-time sync between a Patient's phone and a Caregiver's dashboard.

### Core Prototype Features:
* **SOS Button with Countdown**: A glowing, pulsing emergency trigger button with a 5-second cancel timer.
* **Audio & Haptic Feedback**: Dynamic siren synthesizer using HTML5 Web Audio API and device haptic vibrations.
* **Sensor Simulation**: Accelerometer-based shake detection and fall simulation triggers.
* **Real-time Synchronization**: Pub/Sub real-time communication between separate browser windows/devices using a public WebSocket/MQTT broker.
* **Interactive Live Map**: Leaflet.js rendering live coordinates and showing a path tracing patient movement.
* **Digital Health Card**: Local profile setup stored in `localStorage` for offline persistence.

---

## ⚙️ How to Run the Prototype

1. Navigate to the project root directory and start a local HTTP server:
   ```bash
   npx -y http-server -p 8080
   ```
2. Open **[http://localhost:8080](http://localhost:8080)** on your computer or mobile device.
3. Review the complete testing flow inside the [Walkthrough Document](file:///C:/Users/Ecclesiastes/.gemini/antigravity/brain/4dff71cf-84dd-48d5-ac72-4245bbc21549/walkthrough.md).
