// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:js' as js;
import 'web_auth_bridge.dart';

int _cbCounter = 0;

String _nextCallbackName(String prefix) {
  _cbCounter += 1;
  return "${prefix}_${DateTime.now().millisecondsSinceEpoch}_$_cbCounter";
}

GoogleAuthResult _parseGoogleAuthJson(String jsonStr) {
  final Map<String, dynamic> data = jsonDecode(jsonStr);
  final status = data['status']?.toString() ?? '';
  if (status == 'success') {
    final email = (data['email'] ?? '').toString().trim();
    if (email.isEmpty) {
      return GoogleAuthResult(
        isSuccess: false,
        errorMessage: "Google did not return an email address for your account.",
      );
    }
    final roleRaw = (data['role'] ?? '').toString().trim();
    return GoogleAuthResult(
      isSuccess: true,
      email: email,
      displayName: (data['displayName'] ?? '').toString(),
      photoUrl: (data['photoURL'] ?? '').toString(),
      uid: (data['uid'] ?? '').toString(),
      role: roleRaw.isNotEmpty ? roleRaw : null,
    );
  }
  if (status == 'redirecting') {
    return GoogleAuthResult(
      isSuccess: false,
      isRedirecting: true,
      errorMessage: data['message']?.toString() ?? "Redirecting to Google Sign-In...",
    );
  }
  return GoogleAuthResult(
    isSuccess: false,
    errorMessage: data['message']?.toString() ??
        "Google sign-in was cancelled or unavailable. Please try again.",
  );
}

Future<GoogleAuthResult> triggerGoogleSignInImpl({String? preferredRole}) async {
  final completer = Completer<GoogleAuthResult>();
  final callbackName = _nextCallbackName("googleAuthCb");

  final timer = Timer(const Duration(seconds: 120), () {
    if (!completer.isCompleted) {
      js.context.deleteProperty(callbackName);
      completer.complete(
        GoogleAuthResult(
          isSuccess: false,
          errorMessage: "Google sign-in timed out. Please try again.",
        ),
      );
    }
  });

  js.context[callbackName] = js.allowInterop((String jsonStr) {
    timer.cancel();
    try {
      if (!completer.isCompleted) {
        completer.complete(_parseGoogleAuthJson(jsonStr));
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(
          GoogleAuthResult(isSuccess: false, errorMessage: "Sign-in response error: $e"),
        );
      }
    } finally {
      js.context.deleteProperty(callbackName);
    }
  });

  try {
    js.context.callMethod('triggerGoogleSSO', [callbackName, preferredRole ?? '']);
  } catch (e) {
    timer.cancel();
    js.context.deleteProperty(callbackName);
    if (!completer.isCompleted) {
      completer.complete(
        GoogleAuthResult(
          isSuccess: false,
          errorMessage: "Could not start Google Sign-In. Please refresh the page and try again.",
        ),
      );
    }
  }

  return completer.future;
}

GoogleAuthResult? consumePendingGoogleAuthResultImpl() {
  try {
    final res = js.context.callMethod('consumePendingGoogleAuthResult');
    if (res is String && res.isNotEmpty) {
      return _parseGoogleAuthJson(res);
    }
  } catch (_) {}
  return null;
}

void signOutGoogleImpl() {
  try {
    js.context.callMethod('triggerGoogleSignOut');
  } catch (_) {}
}

Future<GeoLocationResult> getCurrentCoordinatesImpl() async {
  final completer = Completer<GeoLocationResult>();
  final callbackName = _nextCallbackName("geoCb");

  final timer = Timer(const Duration(seconds: 15), () {
    if (!completer.isCompleted) {
      js.context.deleteProperty(callbackName);
      completer.complete(
        GeoLocationResult(isSuccess: false, errorMessage: "Location request timed out."),
      );
    }
  });

  js.context[callbackName] = js.allowInterop((String jsonStr) {
    timer.cancel();
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (!completer.isCompleted) {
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
              errorMessage: data['message']?.toString() ?? "Location permission was denied.",
            ),
          );
        }
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(
          GeoLocationResult(isSuccess: false, errorMessage: e.toString()),
        );
      }
    } finally {
      js.context.deleteProperty(callbackName);
    }
  });

  try {
    js.context.callMethod('getCurrentGeolocation', [callbackName]);
  } catch (e) {
    timer.cancel();
    js.context.deleteProperty(callbackName);
    if (!completer.isCompleted) {
      completer.complete(
        GeoLocationResult(isSuccess: false, errorMessage: "Failed to request location: $e"),
      );
    }
  }

  return completer.future;
}

Future<SocialOAuthResult> triggerYouTubeChannelOAuthImpl() async {
  final completer = Completer<SocialOAuthResult>();
  final callbackName = _nextCallbackName("ytOAuthCb");

  final timer = Timer(const Duration(seconds: 120), () {
    if (!completer.isCompleted) {
      js.context.deleteProperty(callbackName);
      completer.complete(
        SocialOAuthResult(isSuccess: false, errorMessage: "YouTube connection timed out."),
      );
    }
  });

  js.context[callbackName] = js.allowInterop((String jsonStr) {
    timer.cancel();
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (!completer.isCompleted) {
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
              errorMessage: data['message']?.toString() ?? "YouTube connection cancelled.",
            ),
          );
        }
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: e.toString()));
      }
    } finally {
      js.context.deleteProperty(callbackName);
    }
  });

  try {
    js.context.callMethod('triggerYouTubeChannelOAuth', [callbackName]);
  } catch (e) {
    timer.cancel();
    js.context.deleteProperty(callbackName);
    if (!completer.isCompleted) {
      completer.complete(
        SocialOAuthResult(isSuccess: false, errorMessage: "Could not connect YouTube right now."),
      );
    }
  }

  return completer.future;
}

Future<SocialOAuthResult> triggerSocialOAuthPopupImpl(String authUrl) async {
  final completer = Completer<SocialOAuthResult>();
  final callbackName = _nextCallbackName("socialOAuthCb");

  final timer = Timer(const Duration(seconds: 120), () {
    if (!completer.isCompleted) {
      js.context.deleteProperty(callbackName);
      completer.complete(
        SocialOAuthResult(isSuccess: false, errorMessage: "Account connection timed out."),
      );
    }
  });

  js.context[callbackName] = js.allowInterop((String jsonStr) {
    timer.cancel();
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);
      if (!completer.isCompleted) {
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
              errorMessage: data['message']?.toString() ?? "Account connection cancelled.",
            ),
          );
        }
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.complete(SocialOAuthResult(isSuccess: false, errorMessage: e.toString()));
      }
    } finally {
      js.context.deleteProperty(callbackName);
    }
  });

  try {
    js.context.callMethod('triggerSocialOAuthPopup', [authUrl, callbackName]);
  } catch (e) {
    timer.cancel();
    js.context.deleteProperty(callbackName);
    if (!completer.isCompleted) {
      completer.complete(
        SocialOAuthResult(isSuccess: false, errorMessage: "Could not open sign-in window."),
      );
    }
  }

  return completer.future;
}

void openExternalUrlImpl(String url) {
  try {
    js.context.callMethod('open', [url, '_blank']);
  } catch (_) {}
}
