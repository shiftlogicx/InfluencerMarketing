import 'web_auth_bridge_stub.dart'
    if (dart.library.js) 'web_auth_bridge_web.dart';

class GoogleAuthResult {
  final bool isSuccess;
  final String email;
  final String displayName;
  final String photoUrl;
  final String uid;
  final String? errorMessage;

  GoogleAuthResult({
    required this.isSuccess,
    this.email = "",
    this.displayName = "",
    this.photoUrl = "",
    this.uid = "",
    this.errorMessage,
  });
}

class GeoLocationResult {
  final bool isSuccess;
  final double latitude;
  final double longitude;
  final String? errorMessage;

  GeoLocationResult({
    required this.isSuccess,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.errorMessage,
  });
}

class WebAuthBridge {
  static Future<GoogleAuthResult> triggerGoogleSignIn() {
    return triggerGoogleSignInImpl();
  }

  static Future<GeoLocationResult> getCurrentCoordinates() {
    return getCurrentCoordinatesImpl();
  }
}
