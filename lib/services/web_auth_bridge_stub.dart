import 'web_auth_bridge.dart';

Future<GoogleAuthResult> triggerGoogleSignInImpl() async {
  return GoogleAuthResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  return GeoLocationResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}
