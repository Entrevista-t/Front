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

@JS('location.hash')
external String get _hash;

@JS('history.pushState')
external void _pushState(JSAny? state, String title, String url);

@JS('location.reload')
external void _reload();

/// Loads the whole page again at [address], a path of the app. After the back button, or an address typed by the
/// visitor, the browser is already there and gets no second entry in its history.
void reloadAt(String address) {
  setLeaveWarning(false); // the app has asked already
  // Unlike a new `location.hash`, this tells nobody in the old page.
  if (_hash != '#$address') _pushState(null, '', '#$address');
  _reload();
}

/// Whether the last input was a key. Focus shows its ring only then, as with CSS `:focus-visible`. Flutter cannot tell:
/// on the web a click on a control reaches it as an action without a pointer.
bool lastInputWasKey = true;

@JS('addEventListener')
external void _addEventListener(String type, JSFunction listener, bool capture);

void watchInput() {
  _addEventListener('pointerdown', ((JSAny _) { lastInputWasKey = false; }).toJS, true);
  _addEventListener('keydown', ((JSAny _) { lastInputWasKey = true; }).toJS, true);
}
