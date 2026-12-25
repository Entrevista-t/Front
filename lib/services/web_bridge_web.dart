import 'dart:js_interop';

@JS('matchMedia')
external _MediaQuery _matchMedia(String query);

extension type _MediaQuery(JSObject _) implements JSObject {
  external bool get matches;
  external void addEventListener(String type, JSFunction listener);
}

extension type _Event(JSObject _) implements JSObject {
  external void preventDefault();
}

@JS('onbeforeunload')
external set _onBeforeUnload(JSFunction? listener);

final _reducedMotion = _matchMedia('(prefers-reduced-motion: reduce)');

/// Flutter 3.27 does not map this media query to MediaQueryData.disableAnimations.
bool get prefersReducedMotion => _reducedMotion.matches;

void onReducedMotionChange(void Function() callback) =>
    _reducedMotion.addEventListener('change', ((JSAny _) => callback()).toJS);

/// Asks for confirmation before the tab is closed or reloaded.
void setLeaveWarning(bool on) =>
    _onBeforeUnload = on ? ((_Event e) => e.preventDefault()).toJS : null;
