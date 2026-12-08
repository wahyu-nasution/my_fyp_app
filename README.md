# Smart ePark 🚗🅿️

A smart employee parking availability and space-sharing mobile application built with **Flutter** and **Firebase**, designed for corporate buildings and campuses.

## ✨ Key Features

### User Role
- **Company / Building Selection:** Browse available parking by location with real-time GPS distance detection (`Geolocator`).
- **Live Slot Availability:** Real-time parking slot status (`Available`, `Full`, `Closed`, `Unavailable`) synced with Cloud Firestore.
- **Time-Slot Reservation:** Book parking spaces in 30-minute intervals with active-booking conflict prevention (1 active booking per account).
- **Booking Management:** Track ongoing/upcoming reservations and cancel bookings cleanly.

### Staff Role
- **Space Sharing:** Share unused assigned parking spaces on specific dates and time windows.
- **Points & Rewards System:** Earn contribution points for verified space sharing and redeem rewards (eWallet & cafeteria vouchers).

## 🛠️ Tech Stack
- **Frontend:** Flutter (Dart), Material & Cupertino UI
- **Backend & Auth:** Firebase Authentication, Cloud Firestore
- **Location Services:** Geolocator

## 🚀 Getting Started
1. Clone this repository:
   ```bash
   git clone [https://github.com/wahyu-nasution/smart-epark.git](https://github.com/wahyu-nasution/smart-epark.git)