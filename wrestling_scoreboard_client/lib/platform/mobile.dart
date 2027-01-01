import 'package:flutter/services.dart';
import 'package:wrestling_scoreboard_client/platform/interface.dart';

/// Controls the fullscreen state by hiding and showing the system overlays (status and navigation bar).
class MobileWindowStateManager extends WindowStateManager {
  MobileWindowStateManager({required super.setWindowState});

  @override
  void listenToWindowState() {
    SystemChrome.setSystemUIChangeCallback((systemOverlaysAreVisible) async {
      await setWindowState(systemOverlaysAreVisible ? WindowState.windowed : WindowState.fullscreen);
    });
  }

  @override
  Future<void> requestWindowState({required bool isFullscreen}) async {
    if (isFullscreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    } else {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
      );
    }
  }
}
