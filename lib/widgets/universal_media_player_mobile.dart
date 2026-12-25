import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import '../models/platform_media.dart';
import '../services/web_auth_bridge.dart';

class PlatformEmbeddedMediaView extends StatefulWidget {
  final PlatformMedia media;
  final bool muted;

  const PlatformEmbeddedMediaView({
    super.key,
    required this.media,
    this.muted = false,
  });

  @override
  State<PlatformEmbeddedMediaView> createState() => _PlatformEmbeddedMediaViewState();
}

class _PlatformEmbeddedMediaViewState extends State<PlatformEmbeddedMediaView> {
  WebViewController? _controller;

  bool get _supportsWebView =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(covariant PlatformEmbeddedMediaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.id != widget.media.id || oldWidget.muted != widget.muted) {
      _controller?.loadRequest(Uri.parse(widget.media.embedUrlWith(muted: widget.muted)));
    }
  }

  void _initController() {
    if (!_supportsWebView) return;
    final PlatformWebViewControllerCreationParams params =
        defaultTargetPlatform == TargetPlatform.iOS
            ? WebKitWebViewControllerCreationParams(
                allowsInlineMediaPlayback: true,
                mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
              )
            : const PlatformWebViewControllerCreationParams();

    final ctrl = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0D0D12));
    if (ctrl.platform is AndroidWebViewController) {
      (ctrl.platform as AndroidWebViewController).setMediaPlaybackRequiresUserGesture(false);
    }
    ctrl.loadRequest(Uri.parse(widget.media.embedUrlWith(muted: widget.muted)));
    _controller = ctrl;
  }

  @override
  Widget build(BuildContext context) {
    if (_controller != null) {
      return WebViewWidget(
        key: ValueKey('mobile_wv_${widget.media.id}'),
        controller: _controller!,
        // Only claim taps inside the video embed so vertical & horizontal swipes propagate cleanly to Flutter PageViews.
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
        },
      );
    }

    return Center(
      child: ElevatedButton.icon(
        onPressed: () => WebAuthBridge.openExternalUrl(widget.media.mediaUrl),
        icon: const Icon(Icons.open_in_new, size: 16),
        label: Text('Open on ${widget.media.platform.displayName}'),
      ),
    );
  }
}
