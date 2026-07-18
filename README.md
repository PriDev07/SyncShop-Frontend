# SyncShop Frontend: Real-Time Collaborative Ordering Flutter App

SyncShop Frontend is a cross-platform mobile/web application built with **Flutter** and **Dart** using **Riverpod** for state management and **Socket.IO** for real-time synchronization.

It connects to the SyncShop Backend to coordinate group ordering lobbies, display live product catalog stock counts, attribute cart additions to specific users, and manage participant checkout readiness states.

---

## 1. Application Architecture

The app uses a modular structure with clean separation of features, models, core networking services, and state providers:

```
lib/
├── core/
│   ├── api_client.dart       # REST API endpoints (Dio)
│   ├── socket_client.dart    # WebSocket event triggers and listeners (Socket.IO)
│   └── constants.dart        # Server host mappings (Emulators/LAN/WiFi)
├── models/
│   └── models.dart           # Immutable Freezed models (Product, Participant, CartItem, Session)
├── providers/
│   └── providers.dart        # Riverpod providers managing reactive application state
└── features/
    ├── home/                 # Landing Screen (Solo vs. Collaborative selection)
    ├── solo_order/           # Solo Catalog, Cart, and Checkout flows
    └── group_session/        # Lobby Creation, Code Entry, Shared Cart, and Ready/Checkout Statuses
```

---

## 2. Real-Time Synchronization & Riverpod State

### State Providers Definition
The application separates concerns by dividing lobby state into independent Riverpod providers:
* **`sessionProvider`**: Manages the details of the active session (join code, lobby status, dates).
* **`participantsProvider`**: Tracks group participants, their online status, and ready states.
* **`cartProvider`**: Tracks the shared group cart.
* **`stockProvider`**: Manages a key-value mapping of product IDs to live available stock.
* **`soloCartProvider`**: Manages a local-only cart list for standard solo checkouts.
* **`socketConnectedProvider`**: Tracks connection states to notify the user of connection losses.

### Scroll Performance & Rebuild Optimizations (Conflict Handling)
In high-frequency real-time applications, receiving constant cart and stock updates can trigger full list views to rebuild, interrupting user interaction (e.g. disrupting active scrolling or causing frame drops).
To achieve smooth scroll performance and avoid redundant layouts:
* Individual tiles (`CatalogProductTile` and `CartItemTile`) are wrapped in isolated Riverpod `Consumer` widgets.
* State queries are scoped to the narrowest possible path using `.select()` selectors:
  ```dart
  final availableStock = ref.watch(stockProvider.select((s) => s[product.id] ?? product.totalStock));
  final myCartQty = ref.watch(cartProvider.select((cart) => cart
      .where((item) => item.productId == product.id && item.participantId == participantId)
      .fold<int>(0, (sum, item) => sum + item.quantity)));
  ```
  With this approach, an update to product A's stock or cart quantity will **only** trigger a rebuild of product A's tile. Tiles for other products remain untouched, keeping list scrolling completely smooth.

---

## 3. Network Configuration & Multi-Target Routing

To facilitate seamless development across emulators, simulators, and physical testing hardware, server URLs are dynamically configured in [lib/core/constants.dart](file:///Users/priyanshulohani/Desktop/Projects/syncshop/syncshop-frontend/lib/core/constants.dart):
* **Android Emulator**: Resolves connections to `10.0.2.2:3000`.
* **iOS Simulator**: Resolves connections to `localhost:3000`.
* **Web Target & Physical APKs**: Resolves to the host computer's developer machine LAN IP.

### Configuring LAN IP for Local WiFi Testing
Before compiling the app for a physical test device or building the release APK, set `developerMachineIp` inside `constants.dart` to your computer's LAN IP:
```dart
static const String developerMachineIp = "192.168.1.100"; // Replace with your developer machine's local IP
```
Ensure both your testing device and local development server are connected to the same Wi-Fi subnet.

---

## 4. Key Packages Used

* **`flutter_riverpod`**: Robust reactive state management with dependency injection support.
* **`socket_io_client`**: Native Dart WebSocket wrapper client that matches the backend's Socket.IO protocol.
* **`dio`**: Feature-rich HTTP client used for REST API requests (lobby creation, product retrieval, solo order checkout).
* **`freezed` & `freezed_annotation`**: Code-generator for modeling type-safe, immutable data structures.
* **`json_serializable`**: Auto-generates JSON serialization methods for the data models.

---

## 5. Development Assumptions

* **Authentication**: There is no authentication layer. Users are identified solely by temporary, server-generated UUIDs that correspond to their chosen Display Names.
* **Lobby Isolation**: A user can only participate in one active collaborative group lobby at a time. To join or start a different lobby, they must leave the active lobby or disband it.

---

## 6. Setup & Compilation

### Setup Steps
1. **Navigate to Directory**:
   ```bash
   cd syncshop-frontend
   ```
2. **Install Flutter Dependencies**:
   ```bash
   flutter pub get
   ```
3. **Run Code Generation**:
   Generates the JSON serialization and Freezed models:
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```
4. **Launch Application**:
   * Run on connected Simulator / Emulator:
     ```bash
     flutter run
     ```
   * Run on Chrome:
     ```bash
     flutter run -d chrome
     ```
5. **Build Release APK**:
   ```bash
   flutter build apk --debug # Or --release
   ```
   The compiled APK file will be written to `build/app/outputs/flutter-apk/app-debug.apk`.
