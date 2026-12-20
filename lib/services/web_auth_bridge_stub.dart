import 'package:url_launcher/url_launcher.dart';
import 'web_auth_bridge.dart';

Future<GoogleAuthResult> triggerGoogleSignInImpl() async {
  return GoogleAuthResult(isSuccess: false, errorMessage: "Google web popup is only on Web. Use Creator/Brand mobile flow or Web.");
}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  return GeoLocationResult(isSuccess: false, errorMessage: "Browser geolocation is only active on Web.");
}

Future<SocialOAuthResult> triggerYouTubeChannelOAuthImpl() async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "YouTube OAuth popup requires Web or configured mobile OAuth.");
}

Future<SocialOAuthResult> triggerSocialOAuthPopupImpl(String authUrl) async {
  return SocialOAuthResult(isSuccess: false, errorMessage: "OAuth popup requires Web.");
}

void openExternalUrlImpl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
}
