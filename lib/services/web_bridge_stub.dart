/// Used by the widget tests and by any build that is not for the web.
bool get prefersReducedMotion => false;
void onReducedMotionChange(void Function() callback) {}
void setLeaveWarning(bool on) {}

/// Where a test finds the address that would have been loaded.
String? reloadedAt;
void reloadAt(String address) => reloadedAt = address;

bool lastInputWasKey = true;
void watchInput() {}
