#include "flutter_window.h"

#include <optional>
#include <variant>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // Register a small native channel for window capabilities that are not
  // exposed by bitsdojo_window (notably always-on-top).
  using DesktopMethodChannel =
      flutter::MethodChannel<flutter::EncodableValue>;
  using DesktopMethodCall = flutter::MethodCall<flutter::EncodableValue>;
  using DesktopMethodResult = flutter::MethodResult<flutter::EncodableValue>;

  desktop_window_channel_ = std::make_unique<DesktopMethodChannel>(
      flutter_controller_->engine()->messenger(),
      "com.moon_tv/desktop_window",
      &flutter::StandardMethodCodec::GetInstance());

  desktop_window_channel_->SetMethodCallHandler(
      [this](const DesktopMethodCall& call,
             std::unique_ptr<DesktopMethodResult> result) {
        if (call.method_name() == "setAlwaysOnTop") {
          bool enabled = false;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it = args->find(flutter::EncodableValue("enabled"));
            if (it != args->end()) {
              const auto* value = std::get_if<bool>(&it->second);
              if (value != nullptr) {
                enabled = *value;
              }
            }
          }

          HWND hwnd = GetHandle();
          if (hwnd == nullptr) {
            result->Error("NO_WINDOW", "Window handle is not ready.", nullptr);
            return;
          }
          ::SetWindowPos(hwnd, enabled ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0,
                         0, 0,
                         SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
          result->Success(flutter::EncodableValue(enabled));
          return;
        }

        if (call.method_name() == "getAlwaysOnTop") {
          HWND hwnd = GetHandle();
          if (hwnd == nullptr) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          const LONG_PTR ex_style = ::GetWindowLongPtr(hwnd, GWL_EXSTYLE);
          result->Success(
              flutter::EncodableValue((ex_style & WS_EX_TOPMOST) != 0));
          return;
        }

        result->NotImplemented();
      });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
