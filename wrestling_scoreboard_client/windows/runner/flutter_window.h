#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
//
// CUSTOM: This window is never shown, as the visible one is created in Dart.
// It only provides the implicit view for plugins (file_selector crashes without).
// Keep all CUSTOM parts of the runner when recreating the platform folder.
// Once no plugin needs the implicit view, they can go away together with this
// window, like in the example of Flutter:
// https://github.com/flutter/flutter/blob/493b58a7f990b9f69491a0116208c713946ece77/examples/multiple_windows/windows/runner/main.cpp#L29-L31
// Template: https://github.com/flutter/flutter/blob/493b58a7f990b9f69491a0116208c713946ece77/packages/flutter_tools/templates/app/windows.tmpl/runner/flutter_window.h#L11-L12
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // CUSTOM: The window disabled by a native dialog, null if no dialog is open.
  // Template: https://github.com/flutter/flutter/blob/493b58a7f990b9f69491a0116208c713946ece77/packages/flutter_tools/templates/app/windows.tmpl/runner/flutter_window.h#L29-L31
  HWND disabled_window_ = nullptr;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
