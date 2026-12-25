import 'package:flutter/widgets.dart';

/// Screen shapes the layouts change for.
extension Breakpoints on BuildContext {
  Size get _screen => MediaQuery.sizeOf(this);

  bool get isPhone => _screen.width <= 700;

  bool get isTiny => _screen.width <= 360;

  /// A low desktop or tablet window.
  bool get isShort => _screen.width >= 701 && _screen.height <= 800;

  /// A phone on its side.
  bool get isSide => _screen.height <= 500 && _screen.width >= 480;

  /// Room for the floating cards and words around the landing text.
  bool get showsDecoration => _screen.width > 1160 && _screen.height > 640;
}
