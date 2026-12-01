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
