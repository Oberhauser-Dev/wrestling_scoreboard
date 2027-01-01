/// Connects the [WindowState] of the app with the window or system UI of the platform.
///
/// Requesting a state and being notified about it are decoupled: [requestWindowState] only asks the platform for a
/// change, whereas [setWindowState] reports the state, once it actually changed. This way, changes that are not
/// initiated by the app (e.g. leaving fullscreen via the browser or the operating system) are handled the same way.
abstract class WindowStateManager {
  /// Called by the implementations to report the current state of the platform, also if it did not change.
  ///
  /// Implementations only report [WindowState.windowed] and [WindowState.fullscreen], as the visibility of the app bar
  /// is not known to the platform.
  final Future<void> Function(WindowState newState) setWindowState;

  /// Immediately starts to [listenToWindowState].
  WindowStateManager({required this.setWindowState}) {
    listenToWindowState();
  }

  /// Registers the listeners of the platform, which report changes via [setWindowState].
  ///
  /// Called once by the constructor, so implementations must not call it themselves.
  void listenToWindowState();

  /// The state at the time the app starts to observe it, defaults to [WindowState.windowed].
  Future<WindowState> getInitialState() async {
    return WindowState.windowed;
  }

  /// Asks the platform to enter or leave fullscreen.
  ///
  /// The platform may ignore the request, so do not assume the state has changed when the future completes.
  Future<void> requestWindowState({required bool isFullscreen});
}

enum WindowState {
  /// Not in fullscreen, the app bar is always visible.
  windowed,

  /// In fullscreen, screens may hide their app bar.
  fullscreen,

  /// In fullscreen, but the app bar is temporarily visible, e.g. while hovering the top of the screen.
  fullscreenAppbar;

  /// Whether in fullscreen, regardless of the visibility of the app bar.
  bool isFullscreen() {
    return this == WindowState.fullscreen || this == WindowState.fullscreenAppbar;
  }
}
