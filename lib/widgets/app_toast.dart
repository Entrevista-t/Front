import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

OverlayEntry? _current;

/// Says [message] at the bottom of the screen for 3.6 s. It stays when the screen under it changes; a new message
/// takes the place of the old one.
void showToast(BuildContext context, String message) {
  _remove(_current);
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _Toast(message, onTimeout: () => _remove(entry)));
  _current = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

void _remove(OverlayEntry? entry) {
  if (entry == null || entry != _current) return;
  _current = null;
  entry
    ..remove()
    ..dispose();
}

class _Toast extends StatefulWidget {
  final String message;
  final VoidCallback onTimeout;

  const _Toast(this.message, {required this.onTimeout});

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 3600), widget.onTimeout);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned(
      left: kS16,
      right: kS16,
      bottom: 84 + MediaQuery.paddingOf(context).bottom,
      // Never in the way of what lies under it.
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
            curve: Curves.ease,
            builder: (_, opacity, child) => Opacity(opacity: opacity, alwaysIncludeSemantics: true, child: child),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Material(
                color: c.textPrimary,
                borderRadius: BorderRadius.circular(kRadiusPill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: kS12),
                  child: Text(widget.message, textAlign: TextAlign.center, style: appText(16, 500, color: c.bgBase)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
