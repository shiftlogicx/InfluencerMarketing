// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:js' as js;
import 'web_auth_bridge.dart';

Future<GoogleAuthResult> triggerGoogleSignInImpl() async {
  final completer = Completer<GoogleAuthResult>();
  final callbackName = "googleAuthCb_${DateTime.now().millisecondsSinceEpoch}";

  js.context[callbackName] = (String jsonStr) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (data['status'] == 'success') {
        completer.complete(
          GoogleAuthResult(
            isSuccess: true,
            email: data['email'] ?? "",
            displayName: data['displayName'] ?? "",
            photoUrl: data['photoURL'] ?? "",
            uid: data['uid'] ?? "",
          ),
        );
      } else {
        completer.complete(
          GoogleAuthResult(
            isSuccess: false,
            errorMessage: data['message'] ?? "Google SSO window was closed or cancelled.",
          ),
        );
      }
    } catch (e) {
      completer.complete(
        GoogleAuthResult(isSuccess: false, errorMessage: e.toString()),
      );
    } finally {
      js.context.deleteProperty(callbackName);
    }
  };

  try {
    js.context.callMethod('triggerGoogleSSO', [callbackName]);
  } catch (e) {
    completer.complete(
      GoogleAuthResult(isSuccess: false, errorMessage: "Failed to invoke Google SSO: $e"),
    );
  }

  return completer.future;
}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  final completer = Completer<GeoLocationResult>();
  final callbackName = "geoCb_${DateTime.now().millisecondsSinceEpoch}";

  js.context[callbackName] = (String jsonStr) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (data['status'] == 'success') {
        final lat = double.tryParse(data['latitude'].toString()) ?? 0.0;
        final lng = double.tryParse(data['longitude'].toString()) ?? 0.0;
        completer.complete(
          GeoLocationResult(isSuccess: true, latitude: lat, longitude: lng),
        );
      } else {
        completer.complete(
          GeoLocationResult(
            isSuccess: false,
            errorMessage: data['message'] ?? "Geolocation permission was denied.",
          ),
        );
      }
    } catch (e) {
      completer.complete(
        GeoLocationResult(isSuccess: false, errorMessage: e.toString()),
      );
    } finally {
      js.context.deleteProperty(callbackName);
    }
  };

  try {
    js.context.callMethod('getCurrentGeolocation', [callbackName]);
  } catch (e) {
    completer.complete(
      GeoLocationResult(isSuccess: false, errorMessage: "Failed to request geolocation: $e"),
    );
  }

  return completer.future;
}

Future<SocialOAuthResult> triggerYouTubeChannelOAuthImpl() async {
  final completer = Completer<SocialOAuthResult>();
  final callbackName = "ytOAuthCb_${DateTime.now().millisecondsSinceEpoch}";

  js.context[callbackName] = (String jsonStr) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (data['status'] == 'success') {
        completer.complete(
          SocialOAuthResult(
            isSuccess: true,
            accessToken: data['accessToken']?.toString() ?? "",
            email: data['email']?.toString() ?? "",
          ),
        );
      } else {
        completer.complete(
          SocialOAuthResult(
            isSuccess: false,
            errorMessage: data['message']?.toString() ?? "YouTube OAuth cancelled.",
          ),
        );
      }
    } catch (e) {
      completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: e.toString()));
    } finally {
      js.context.deleteProperty(callbackName);
    }
  };

  try {
    js.context.callMethod('triggerYouTubeChannelOAuth', [callbackName]);
  } catch (e) {
    completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: "Failed to invoke YouTube OAuth: $e"));
  }

  return completer.future;
}

Future<SocialOAuthResult> triggerSocialOAuthPopupImpl(String authUrl) async {
  final completer = Completer<SocialOAuthResult>();
  final callbackName = "socialOAuthCb_${DateTime.now().millisecondsSinceEpoch}";

  js.context[callbackName] = (String jsonStr) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (data['status'] == 'success') {
        completer.complete(
          SocialOAuthResult(
            isSuccess: true,
            code: data['code']?.toString() ?? "",
          ),
        );
      } else {
        completer.complete(
          SocialOAuthResult(
            isSuccess: false,
            errorMessage: data['message']?.toString() ?? "Social OAuth cancelled.",
          ),
        );
      }
    } catch (e) {
      completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: e.toString()));
    } finally {
      js.context.deleteProperty(callbackName);
    }
  };

  try {
    js.context.callMethod('triggerSocialOAuthPopup', [authUrl, callbackName]);
  } catch (e) {
    completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: "Failed to open OAuth popup: $e"));
  }

  return completer.future;
}

void openExternalUrlImpl(String url) {
  try {
    js.context.callMethod('open', [url, '_blank']);
  } catch (_) {}
}
