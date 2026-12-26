#include "overlay_tray.h"

#include <shellapi.h>
#include <windowsx.h>

#include <utility>

#include "resource.h"

namespace {
constexpr UINT kTrayCallback = WM_APP + 2;
constexpr UINT kTrayIconId = 1;
constexpr UINT_PTR kRestoreTrayTimer = 0x54435259;
enum MenuCommand : UINT { kShow = 1, kHide, kConfigure, kUpdate, kExit };

NOTIFYICONDATAW IconData(HWND window) {
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window;
  data.uID = kTrayIconId;
  return data;
}

void SetTooltip(NOTIFYICONDATAW& data, const std::wstring& tooltip) {
  data.uFlags |= NIF_TIP | NIF_SHOWTIP;
  wcsncpy_s(data.szTip, tooltip.c_str(), _TRUNCATE);
}

bool GetMenuAnchor(HWND window, bool version4, WPARAM coords, POINT& point) {
  if (version4) {
    point = {GET_X_LPARAM(coords), GET_Y_LPARAM(coords)};
    if (point.x != -1 || point.y != -1) return true;
    // A keyboard request need not be on the monitor that has the cursor.
    NOTIFYICONIDENTIFIER id{};
    id.cbSize = sizeof(id);
    id.hWnd = window;
    id.uID = kTrayIconId;
    RECT rect{};
    if (SUCCEEDED(Shell_NotifyIconGetRect(&id, &rect))) {
      point = {(rect.left + rect.right) / 2, (rect.top + rect.bottom) / 2};
      return true;
    }
  }
  return GetCursorPos(&point) != FALSE;
}
}  // namespace

OverlayTray::~OverlayTray() {
  Dispose();
}

bool OverlayTray::Set(HWND window, const TrayLabels& labels,
                      std::function<void(const char*)> on_action) {
  if (!window || !on_action) return false;
  if (window_ && window_ != window) Dispose();
  labels_ = labels;
  on_action_ = std::move(on_action);
  if (window_) {
    auto data = IconData(window_);
    SetTooltip(data, labels_.tooltip);
    if (Shell_NotifyIconW(NIM_MODIFY, &data)) return true;
  } else {
    icon_ = static_cast<HICON>(LoadImageW(
        GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
        GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), 0));
    if (!icon_) {
      Dispose();
      return false;
    }
    window_ = window;
  }
  if (RegisterIcon()) return true;
  Dispose();
  return false;
}

bool OverlayTray::RegisterIcon() {
  auto data = IconData(window_);
  data.uFlags = NIF_MESSAGE | NIF_ICON;
  data.uCallbackMessage = kTrayCallback;
  data.hIcon = icon_;
  SetTooltip(data, labels_.tooltip);
  // TaskbarCreated can also be sent after a DPI change with the icon intact.
  if (!Shell_NotifyIconW(NIM_ADD, &data) &&
      !Shell_NotifyIconW(NIM_MODIFY, &data)) {
    return false;
  }
  data.uVersion = NOTIFYICON_VERSION_4;
  version4_ = Shell_NotifyIconW(NIM_SETVERSION, &data) != FALSE;
  KillTimer(window_, kRestoreTrayTimer);
  return true;
}

void OverlayTray::Dispose() {
  on_action_ = nullptr;
  if (menu_open_) {
    menu_open_ = false;
    EndMenu();
  }
  if (menu_owner_) {
    DestroyWindow(menu_owner_);
    menu_owner_ = nullptr;
  }
  if (window_) {
    KillTimer(window_, kRestoreTrayTimer);
    auto data = IconData(window_);
    Shell_NotifyIconW(NIM_DELETE, &data);
    window_ = nullptr;
  }
  if (icon_) {
    DestroyIcon(icon_);
    icon_ = nullptr;
  }
}

void OverlayTray::Dispatch(const char* action) {
  if (on_action_) on_action_(action);
}

void OverlayTray::ShowMenu(POINT anchor) {
  if (menu_open_) return;
  // A separate, hidden owner can take menu focus without activating or
  // showing the non-activating overlay behind it.
  if (!menu_owner_) {
    menu_owner_ = CreateWindowExW(
        WS_EX_TOOLWINDOW | WS_EX_TOPMOST, L"STATIC", nullptr, WS_POPUP,
        0, 0, 0, 0, nullptr, nullptr, GetModuleHandleW(nullptr), nullptr);
    if (!menu_owner_) return;
  }
  const HMENU menu = CreatePopupMenu();
  if (!menu) return;
  const bool visible = IsWindowVisible(window_) != FALSE;
  if (!AppendMenuW(menu, MF_STRING, visible ? kHide : kShow,
                   (visible ? labels_.hide : labels_.show).c_str()) ||
      !AppendMenuW(menu, MF_STRING, kConfigure, labels_.configure.c_str()) ||
      !AppendMenuW(menu, MF_STRING, kUpdate, labels_.update.c_str()) ||
      !AppendMenuW(menu, MF_SEPARATOR, 0, nullptr) ||
      !AppendMenuW(menu, MF_STRING, kExit, labels_.exit.c_str())) {
    DestroyMenu(menu);
    return;
  }

  menu_open_ = true;
  SetForegroundWindow(menu_owner_);
  const int command = TrackPopupMenuEx(
      menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON | TPM_BOTTOMALIGN,
      anchor.x, anchor.y, menu_owner_, nullptr);
  DestroyMenu(menu);
  // Tracking a menu runs a nested message loop. The overlay can be closed
  // by the updater while the menu is still on screen.
  if (!menu_open_) return;
  menu_open_ = false;
  PostMessageW(menu_owner_, WM_NULL, 0, 0);

  switch (command) {
    case kShow: Dispatch("show"); break;
    case kHide: Dispatch("hide"); break;
    case kConfigure: Dispatch("configure"); break;
    case kUpdate: Dispatch("update"); break;
    case kExit: Dispatch("exit"); break;
    default: {
      auto data = IconData(window_);
      Shell_NotifyIconW(NIM_SETFOCUS, &data);
      break;
    }
  }
}

bool OverlayTray::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (!window_) return false;
  static const UINT taskbar_created = RegisterWindowMessageW(L"TaskbarCreated");
  if ((taskbar_created && message == taskbar_created) ||
      (message == WM_TIMER && wparam == kRestoreTrayTimer)) {
    // Explorer may still be initializing when it broadcasts TaskbarCreated.
    if (!RegisterIcon()) SetTimer(window_, kRestoreTrayTimer, 2000, nullptr);
    return true;
  }
  if (message != kTrayCallback) return false;
  const UINT_PTR id = version4_ ? HIWORD(lparam) : wparam;
  if (id != kTrayIconId || menu_open_) return true;
  const UINT event = LOWORD(lparam);
  const UINT context_event = version4_ ? WM_CONTEXTMENU : WM_RBUTTONUP;
  // Version 4 also delivers the raw mouse messages. Use only the semantic
  // notifications in that mode so a single click fires a single action.
  if (version4_ ? (event == NIN_SELECT || event == NIN_KEYSELECT)
                : event == WM_LBUTTONUP) {
    Dispatch("show");
  } else if (event == context_event) {
    POINT anchor{};
    if (GetMenuAnchor(window_, version4_, wparam, anchor)) ShowMenu(anchor);
  }
  return true;
}
