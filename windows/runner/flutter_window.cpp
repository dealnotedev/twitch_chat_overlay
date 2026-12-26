#include "flutter_window.h"

#include <filesystem>
#include <limits>
#include <optional>
#include <shellapi.h>

#include <flutter/method_result_functions.h>

#include "flutter/generated_plugin_registrant.h"
#include "overlay_display.h"

namespace {
constexpr UINT kNotifyDisplayChanged = WM_APP + 1;

bool DecodeTrayLabels(const flutter::EncodableValue* args, TrayLabels& labels) {
  const auto* map = args ? std::get_if<flutter::EncodableMap>(args) : nullptr;
  if (!map) return false;
  const auto read = [map](const char* key, std::wstring& out) {
    const auto it = map->find(flutter::EncodableValue(key));
    if (it == map->end()) return false;
    const auto* text = std::get_if<std::string>(&it->second);
    if (!text || text->empty() || text->find('\0') != std::string::npos ||
        text->size() > std::numeric_limits<int>::max()) {
      return false;
    }
    const int length = static_cast<int>(text->size());
    out.resize(length);
    const int converted = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                              text->data(), length,
                                              out.data(), length);
    if (!converted) return false;
    out.resize(converted);
    return true;
  };
  return read("tooltip", labels.tooltip) && read("hide", labels.hide) &&
         read("show", labels.show) && read("configure", labels.configure) &&
         read("update", labels.update) && read("exit", labels.exit);
}

std::optional<RECT> DecodeChatBounds(const flutter::EncodableValue* args) {
  if (!args || std::holds_alternative<std::monostate>(*args)) {
    return GetOverlayDesktopBounds();
  }
  const auto* map = std::get_if<flutter::EncodableMap>(args);
  if (!map) {
    return std::nullopt;
  }
  const auto read = [map](const char* key) -> const int32_t* {
    const auto it = map->find(flutter::EncodableValue(key));
    return it == map->end() ? nullptr : std::get_if<int32_t>(&it->second);
  };
  const auto* left = read("left");
  const auto* top = read("top");
  const auto* width = read("width");
  const auto* height = read("height");
  if (!left || !top || !width || !height || *width <= 0 || *height <= 0 ||
      *left > std::numeric_limits<LONG>::max() - *width ||
      *top > std::numeric_limits<LONG>::max() - *height) {
    return std::nullopt;
  }
  return RECT{*left, *top, *left + *width, *top + *height};
}
}  // namespace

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
  RegisterOverlayChannel();
  RegisterTrayChannel();
  overlay_policy_.Attach(GetHandle());

  flutter_controller_->ForceRedraw();
  return true;
}

void FlutterWindow::ShowAfterInitialPlacement() {
  if (!awaiting_placement_) {
    return;
  }
  awaiting_placement_ = false;
  // The first Flutter frame may still be the hidden bootstrap size. Only
  // reveal a frame rendered after the saved placement has been applied.
  flutter_controller_->engine()->SetNextFrameCallback(
      [this]() { overlay_policy_.OnFirstFrame(); });
  flutter_controller_->ForceRedraw();
}

void FlutterWindow::RegisterTrayChannel() {
  using Value = flutter::EncodableValue;
  tray_channel_ = std::make_unique<flutter::MethodChannel<Value>>(
      flutter_controller_->engine()->messenger(), "overlay/tray",
      &flutter::StandardMethodCodec::GetInstance());
  tray_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<Value>& call,
             std::unique_ptr<flutter::MethodResult<Value>> result) {
        if (call.method_name() == "disposeTray") {
          tray_.Dispose();
          result->Success();
        } else if (call.method_name() == "setTray") {
          TrayLabels labels;
          if (!DecodeTrayLabels(call.arguments(), labels)) {
            result->Error("INVALID_ARGS", "Invalid tray labels");
            return;
          }
          const bool ready = tray_.Set(GetHandle(), labels, [this](const char* action) {
            tray_channel_->InvokeMethod("trayAction",
                                        std::make_unique<Value>(action));
          });
          if (ready) {
            result->Success();
          } else {
            result->Error("TRAY_FAILED", "Could not register the tray icon");
          }
        } else {
          result->NotImplemented();
        }
      });
}

void FlutterWindow::RegisterOverlayChannel() {
  overlay_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "overlay/window",
          &flutter::StandardMethodCodec::GetInstance());

  overlay_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const std::string& method = call.method_name();

        if (method == "getAppVersion") {
          result->Success(flutter::EncodableValue(FLUTTER_VERSION));
          return;
        }

        if (method == "getState") {
          flutter::EncodableMap state;
          state[flutter::EncodableValue("topmost")] =
              flutter::EncodableValue(overlay_policy_.topmost_enabled());
          state[flutter::EncodableValue("interactive")] =
              flutter::EncodableValue(overlay_policy_.interactive());
          state[flutter::EncodableValue("excludedFromCapture")] =
              flutter::EncodableValue(overlay_policy_.excluded_from_capture());
          state[flutter::EncodableValue("display")] =
              flutter::EncodableValue(ReadOverlayDisplay());
          result->Success(flutter::EncodableValue(state));
          return;
        }

        if (method == "setChatBounds") {
          const auto bounds = DecodeChatBounds(call.arguments());
          if (!bounds) {
            result->Error("INVALID_ARGS", "Invalid physical chat bounds");
            return;
          }
          const RECT before = GetClientArea();
          const bool applied = overlay_policy_.SetChatBounds(*bounds);
          ShowAfterInitialPlacement();
          if (!applied) {
            result->Error("PLACEMENT_FAILED",
                          "Windows could not position the overlay");
          } else {
            const RECT after = GetClientArea();
            result->Success(flutter::EncodableValue(
                after.right < before.right || after.bottom < before.bottom));
          }
          return;
        }

        if (method == "forceToTop") {
          overlay_policy_.ForceToTop();
          result->Success();
          return;
        }

        if (method == "openUpdater") {
          const auto* requested_locale = call.arguments() ? std::get_if<std::string>(call.arguments()) : nullptr;
          const bool ukrainian = requested_locale && *requested_locale == "uk";
          const std::wstring locale = ukrainian ? L"uk" : L"en";
          wchar_t module_path[32768];
          const DWORD length = GetModuleFileNameW(nullptr, module_path, 32768);
          if (length == 0 || length >= 32768) {
            result->Error("UPDATER_PATH", "Cannot locate the application directory");
            return;
          }
          const auto directory = std::filesystem::path(module_path).parent_path();
          const auto updater = directory / L"updater" / L"overlay_updater.exe";
          const std::wstring arguments = L"--install-dir \"" + directory.wstring() + L"\" --locale " + locale;
          const auto launched = reinterpret_cast<INT_PTR>(
              ShellExecuteW(GetHandle(), L"open", updater.c_str(), arguments.c_str(),
                            directory.c_str(), SW_SHOWNORMAL));
          if (launched <= 32) {
            MessageBoxW(GetHandle(),
                        ukrainian ? L"Не вдалося відкрити апдейтер. Завантажте повний Release.zip "
                        L"зі сторінки релізів і розпакуйте його разом із папкою updater." :
                        L"Cannot open the updater. Download the full Release.zip from GitHub Releases "
                        L"and extract it together with the updater folder.",
                        L"Twitch Chat Overlay", MB_OK | MB_ICONINFORMATION);
            result->Error("UPDATER_LAUNCH", "Cannot launch the updater");
            return;
          }
          result->Success();
          return;
        }

        if (method == "close") {
          result->Success();
          PostMessageW(GetHandle(), WM_CLOSE, 0, 0);
          return;
        }

        const auto* enabled = call.arguments()
                                  ? std::get_if<bool>(call.arguments())
                                  : nullptr;
        if (enabled == nullptr) {
          result->Error("INVALID_ARGS", method + " expects a bool argument");
          return;
        }

        if (method == "setExcludedFromCapture") {
          if (!overlay_policy_.SetExcludedFromCapture(*enabled)) {
            const DWORD error = GetLastError();
            result->Error("DISPLAY_AFFINITY_FAILED",
                          "Windows could not change screen capture visibility",
                          flutter::EncodableValue(static_cast<int64_t>(error)));
            return;
          }
          result->Success();
        } else if (method == "setTopmost") {
          overlay_policy_.SetTopmostEnabled(*enabled);
          result->Success();
        } else if (method == "setVisible") {
          overlay_policy_.SetVisible(*enabled);
          result->Success();
        } else if (method == "setInteractive") {
          overlay_policy_.SetInteractive(*enabled);
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
}

void FlutterWindow::NotifyInteractionChanged() {
  if (overlay_channel_) {
    overlay_channel_->InvokeMethod(
        "interactionChanged",
        std::make_unique<flutter::EncodableValue>(
            overlay_policy_.interactive()));
  }
}

void FlutterWindow::NotifyDisplayChanged() {
  if (overlay_channel_ && flutter_controller_) {
    overlay_channel_->InvokeMethod(
        "displayChanged",
        std::make_unique<flutter::EncodableValue>(ReadOverlayDisplay()));
  }
}

void FlutterWindow::OnDestroy() {
  tray_.Dispose();
  tray_channel_.reset();
  overlay_policy_.Detach();
  overlay_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (tray_.HandleMessage(message, wparam, lparam)) {
    return 0;
  }
  if (message == kNotifyDisplayChanged) {
    overlay_policy_.RefreshDesktopBounds();
    if (wparam == WM_DPICHANGED && flutter_controller_) {
      // PerMonitorV2 updates the child's DPI before the parent. Flutter sends
      // that DPI to Dart on WM_SIZE, which Windows can skip for a scale-only
      // change when the physical dimensions are unchanged.
      const HWND child = flutter_controller_->view()->GetNativeWindow();
      RECT client{};
      if (GetClientRect(child, &client) && !IsRectEmpty(&client)) {
        SendMessageW(child, WM_SIZE, SIZE_RESTORED,
                     MAKELPARAM(client.right, client.bottom));
      }
    }
    NotifyDisplayChanged();
    return 0;
  }

  if (message == WM_DISPLAYCHANGE || message == WM_DPICHANGED) {
    // Publish after the child has processed its new size and DPI as well.
    PostMessageW(hwnd, kNotifyDisplayChanged, message, 0);
  }
  static const UINT update_close_message =
      RegisterWindowMessageW(L"TwitchChatOverlay.PrepareForUpdate");
  if (message == update_close_message && overlay_channel_) {
    overlay_channel_->InvokeMethod("closeRequested", nullptr);
    return 0;
  }

  LRESULT overlay_result = 0;
  bool interaction_changed = false;
  if (overlay_policy_.HandleMessage(message, wparam, lparam, &overlay_result,
                                    &interaction_changed)) {
    if (interaction_changed) {
      NotifyInteractionChanged();
    }
    return overlay_result;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result && message != WM_DISPLAYCHANGE && message != WM_DPICHANGED) {
      return *result;
    }
  }

  switch (message) {
    case WM_DISPLAYCHANGE:
    case WM_DPICHANGED:
      // The suggested DPI rectangle would override the saved chat placement.
      return 0;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
