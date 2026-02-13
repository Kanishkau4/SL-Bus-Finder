# SL Bus Finder 🚌🇱🇰

**SL Bus Finder** is a modern, high-performance mobile application built with Flutter, designed to revolutionize how commuters navigate the public bus transport system in Sri Lanka.

## 🌟 Key Features

-   **🔍 Route Search:** Find any bus route (CTB or Private) across the island by route number or destination.
-   **💰 Fare Calculator:** Instant fare estimates for both **Normal** and **Expressway** services based on the latest NTC rates.
-   **📅 Precise Timetables:** Access up-to-date departure and arrival schedules for long-distance and local routes.
-   **🗺️ Interactive Maps:** Visualize bus routes and stop locations using integrated OpenStreetMap support.
-   **💾 Saved Routes:** Save your frequent commutes for quick access, even when **offline**.
-   **🚨 Emergency Hub:** One-tap access to essential emergency services (Police, Ambulance, and Station Helplines).
-   **🌐 Bilingual Support:** Seamlessly switch between **Sinhala (සිංහල)** and **English**.
-   **🌗 Dynamic UI:** A premium look and feel with smooth animations and a clean user interface.

## 🛠️ Technology Stack

-   **Frontend:** Flutter & Dart
-   **Backend:** Firebase Firestore (Real-time data synchronization)
-   **State Management:** Provider (MVVM Architecture)
-   **Local Storage:** Hive (NoSQL) & Shared Preferences
-   **Mapping:** Flutter Map & LatLong2 (OpenStreetMap)
-   **Connectivity:** Connectivity Plus for smart offline/online transitions
-   **Animations:** Flutter Animate & Shimmer effects

## 🚀 Getting Started

### Prerequisites
-   Flutter SDK: `^3.1.0`
-   Dart SDK: `^3.1.0`

### Installation
1.  **Clone the repository:**
    ```bash
    git clone https://github.com/your-username/sl_bus_finder.git
    cd sl_bus_finder
    ```
2.  **Install dependencies:**
    ```bash
    flutter pub get
    ```
3.  **Run the app:**
    ```bash
    flutter run
    ```

## 📂 Project Structure

-   `lib/models/`: Data entities (Bus routes, Timetables, etc.)
-   `lib/screens/`: UI pages and navigation logic.
-   `lib/services/`: API calls, Firebase integration, and local storage logic.
-   `lib/providers/`: State management logic using the Provider pattern.
-   `lib/widgets/`: Reusable custom UI components.

## 📄 License
This project is for educational purposes as part of university coursework.

---
*Developed with ❤️ for the Sri Lankan Commuter.*
