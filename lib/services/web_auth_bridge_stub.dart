import 'package:url_launcher/url_launcher.dart';
import 'web_auth_bridge.dart';

Future<GoogleAuthResult> triggerGoogleSignInImpl({String? preferredRole}) async {
  return GoogleAuthResult(
    isSuccess: false,
    errorMessage: "Google Sign-In pop-up is only available on the web app.",
  );
}

GoogleAuthResult? consumePendingGoogleAuthResultImpl() => null;

void signOutGoogleImpl() {}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  return GeoLocationResult(isSuccess: false, errorMessage: "Location detection is only available on web.");
}

Future<SocialOAuthResult> triggerYouTubeChannelOAuthImpl() async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "Connecting YouTube requires the web app.");
}

Future<SocialOAuthResult> triggerSocialOAuthPopupImpl(String authUrl) async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "Connecting social accounts requires the web app.");
}

void openExternalUrlImpl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
}
