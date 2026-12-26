#ifndef RUNNER_OVERLAY_TRAY_H_
#define RUNNER_OVERLAY_TRAY_H_

#include <windows.h>

#include <functional>
#include <string>

struct TrayLabels {
  std::wstring tooltip;
  std::wstring hide;
  std::wstring show;
  std::wstring configure;
  std::wstring update;
  std::wstring exit;
};

// Lives on the runner thread. Explorer sends callbacks to the overlay HWND,
// even while the overlay itself is hidden or click-through.
class OverlayTray {
 public:
  OverlayTray() = default;
  ~OverlayTray();
  OverlayTray(const OverlayTray&) = delete;
  OverlayTray& operator=(const OverlayTray&) = delete;

  bool Set(HWND window, const TrayLabels& labels,
           std::function<void(const char*)> on_action);
  void Dispose();
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  bool RegisterIcon();
  void ShowMenu(POINT anchor);
  void Dispatch(const char* action);

  HWND window_ = nullptr;
  HWND menu_owner_ = nullptr;
  HICON icon_ = nullptr;
  TrayLabels labels_;
  std::function<void(const char*)> on_action_;
  bool version4_ = false;
  bool menu_open_ = false;
};

#endif  // RUNNER_OVERLAY_TRAY_H_
