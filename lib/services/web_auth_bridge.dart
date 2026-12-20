import 'web_auth_bridge_stub.dart'
    if (dart.library.js) 'web_auth_bridge_web.dart';

class GoogleAuthResult {
  final bool isSuccess;
  final String email;
  final String displayName;
  final String photoUrl;
  final String uid;
  final String? role;
  final bool isRedirecting;
  final String? errorMessage;

  GoogleAuthResult({
    required this.isSuccess,
    this.email = "",
    this.displayName = "",
    this.photoUrl = "",
    this.uid = "",
    this.role,
    this.isRedirecting = false,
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

class SocialOAuthResult {
  final bool isSuccess;
  final String accessToken;
  final String code;
  final String email;
  final String? errorMessage;

  SocialOAuthResult({
    required this.isSuccess,
    this.accessToken = "",
    this.code = "",
    this.email = "",
    this.errorMessage,
  });
}

class WebAuthBridge {
  static Future<GoogleAuthResult> triggerGoogleSignIn({String? preferredRole}) {
    return triggerGoogleSignInImpl(preferredRole: preferredRole);
  }

  static GoogleAuthResult? consumePendingGoogleAuthResult() {
    return consumePendingGoogleAuthResultImpl();
  }

  static void signOutGoogle() {
    signOutGoogleImpl();
  }

  static Future<GeoLocationResult> getCurrentCoordinates() {
    return getCurrentCoordinatesImpl();
  }

  static Future<SocialOAuthResult> triggerYouTubeChannelOAuth() {
    return triggerYouTubeChannelOAuthImpl();
  }

  static Future<SocialOAuthResult> triggerSocialOAuthPopup(String authUrl) {
    return triggerSocialOAuthPopupImpl(authUrl);
  }

  static void openExternalUrl(String url) {
    openExternalUrlImpl(url);
  }
}
