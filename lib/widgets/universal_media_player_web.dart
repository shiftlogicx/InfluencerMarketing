// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import '../models/platform_media.dart';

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
  late String _viewId;
  static final Set<String> _registeredViews = {};

  @override
  void initState() {
    super.initState();
    _registerWebIFrame();
  }

  @override
  void didUpdateWidget(covariant PlatformEmbeddedMediaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.id != widget.media.id || oldWidget.muted != widget.muted) {
      _registerWebIFrame();
    }
  }

  void _registerWebIFrame() {
    final sanitizedId = widget.media.externalId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final muteTag = widget.muted ? 'muted' : 'sound';
    _viewId = 'player_${widget.media.platform.name}_${widget.media.id}_${sanitizedId}_$muteTag';

    if (!_registeredViews.contains(_viewId)) {
      _registeredViews.add(_viewId);
      final targetSrc = widget.media.embedUrlWith(muted: widget.muted);
      final isInstagram = widget.media.platform == SocialPlatform.instagram;
      ui_web.platformViewRegistry.registerViewFactory(_viewId, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = targetSrc
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..allowFullscreen = true
          ..allow =
              'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share';

        if (isInstagram) {
          iframe.style.overflow = 'hidden';
        }

        return iframe;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(key: ValueKey(_viewId), viewType: _viewId);
  }
}
