import 'web_auth_bridge.dart';

Future<GoogleAuthResult> triggerGoogleSignInImpl() async {
  return GoogleAuthResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  return GeoLocationResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}

Future<SocialOAuthResult> triggerYouTubeChannelOAuthImpl() async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}

Future<SocialOAuthResult> triggerSocialOAuthPopupImpl(String authUrl) async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "Not running on Web platform.");
}

void openExternalUrlImpl(String url) {}
