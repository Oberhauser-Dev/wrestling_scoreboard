import 'package:wrestling_scoreboard_client/platform/desktop.dart';
import 'package:wrestling_scoreboard_client/platform/interface.dart';
import 'package:wrestling_scoreboard_client/platform/mobile.dart';
import 'package:wrestling_scoreboard_client/view/utils.dart';

WindowStateManager getWindowStateManager({required Future<void> Function(WindowState newState) setWindowState}) =>
    isDesktop
    ? DesktopWindowStateManager(setWindowState: setWindowState)
    : MobileWindowStateManager(setWindowState: setWindowState);
