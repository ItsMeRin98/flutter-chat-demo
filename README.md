# Mental Health Companion App
## is a Flutter-based mobile application designed to bridge the gap between mental health patients and healthcare providers. It combines real-time communication with daily mood tracking and data analytics to support users on their path to wellness.

## 📱 App Overview

This application serves two main purposes:
1.  **For Patients:** A safe space to track daily moods, receive motivational quotes, chat with doctors, and access emergency help.
2.  **For Doctors:** A real-time interface to monitor patient progress and communicate securely.

## ✨ Key Features

* **🔐 Secure Authentication:** User login and registration powered by **Firebase Auth**.
* **💬 Real-Time Chat:** Instant messaging with doctors using **Cloud Firestore**. Includes text and image support.
* **😊 Mood Tracker:** Simple emoji-based interface for users to log their daily emotional state.
* **📊 Data Analytics:** Integration with **Power BI** to visualize mood trends over time via the "View Report" feature.
* **🚨 SOS Emergency System:** A floating action button that instantly dials local emergency services (SOS) for crisis situations.
* **🌿 Daily Inspiration:** A dynamic "Healing Header" that greets the user and provides motivational quotes.
* **📅 History Log:** A detailed list view of previous mood entries.

## 🛠️ Tech Stack

* **Frontend:** Flutter (Dart)
* **Backend:** Firebase (Core, Auth, Firestore, Storage)
* **State Management:** Provider
* **Analytics:** Microsoft Power BI Integration
* **External Plugins:**
    * `url_launcher` (For SOS calls and Reports)
    * `intl` (Date formatting)
    * `shared_preferences` (Local storage)
    * `image_picker` (Media handling)