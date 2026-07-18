import 'package:flutter/foundation.dart';

class AppConstants {
  // Developer machine's LAN IP address
  static const String developerMachineIp = "192.168.29.167";
  static const String serverPort = "3000";

  // Using the LAN IP works for both physical devices and emulators,
  // as the Node server binds to all interfaces.
  static String get baseUrl => "http://$developerMachineIp:$serverPort";

  static String get socketUrl => baseUrl;
}
