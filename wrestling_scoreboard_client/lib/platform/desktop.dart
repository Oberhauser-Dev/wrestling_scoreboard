// The windowing APIs of Flutter are experimental and can break with every update (even patch versions).
// Therefore, do not use them outside of this file and retest all desktop platforms after updating Flutter.
// TODO(gustl22): Remove the ignores, when the windowing APIs are stable:
// https://github.com/flutter/flutter/issues/30701
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: implementation_imports

import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/src/foundation/_features.dart' as features;
import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';
import 'package:wrestling_scoreboard_client/platform/interface.dart';

/// The main window, or `null` if the app was not started via [runDesktopApp] (e.g. in tests).
WindowController? _mainWindow;

/// Enables the windowing APIs, which Flutter disables by default in the stable channel.
///
/// Must be called before the [WidgetsBinding] is initialized.
void enableDesktopWindowing() => features.isWindowingEnabled = true;

/// Like [runApp], but creates the window [app] is rendered into, as the native runners do not provide one.
void runDesktopApp(Widget app, {required String title, required Size size}) {
  final window = _mainWindow = WindowController(title: title, size: size, delegate: _ExitOnCloseDelegate());
  runWidget(Window(controller: window, child: app));
}

class _ExitOnCloseDelegate with WindowControllerDelegate {
  @override
  void onWindowDestroyed() {
    super.onWindowDestroyed();
    // The native runners stay alive without a window, so need to exit explicitly.
    ServicesBinding.instance.exitApplication(AppExitType.required);
  }
}

/// Controls the fullscreen state of the main window.
class DesktopWindowStateManager extends WindowStateManager {
  DesktopWindowStateManager({required super.setWindowState});

  @override
  void listenToWindowState() {
    // Notifies about any change of the window (e.g. its size), without telling which one.
    _mainWindow?.addListener(_reportWindowState);
  }

  @override
  Future<WindowState> getInitialState() async => _windowState;

  @override
  Future<void> requestWindowState({required bool isFullscreen}) async {
    _mainWindow?.setFullscreen(isFullscreen);
    // Windows notifies about the resize before it updates the fullscreen state, and not again afterwards.
    _reportWindowState();
  }

  void _reportWindowState() => setWindowState(_windowState);

  WindowState get _windowState {
    final window = _mainWindow;
    if (window == null || window.isDestroyed || !window.isFullscreen) return WindowState.windowed;
    return WindowState.fullscreen;
  }
}
