// Run with tool/test_native_tray.ps1. Exercise the actual HWNDs, app icon and
// HMENUs without showing a window, contacting Explorer or taking focus.
#include "../overlay_tray.h"

#include <shellapi.h>
#include <windowsx.h>

#include <array>
#include <cstdio>
#include <cstdlib>
#include <vector>

namespace test {
#define CHECK(expr)                                                   \
  do {                                                                \
    if (!(expr)) {                                                    \
      std::fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, #expr); \
      std::fflush(stderr);                                            \
      std::_Exit(EXIT_FAILURE);                                       \
    }                                                                 \
  } while (false)

const TrayLabels english{
    L"Overlay",           L"Hide overlay",       L"Show overlay",
    L"Configure overlay", L"Check for updates…", L"Exit"};
const TrayLabels ukrainian{
    L"Оверлей стриму",        L"Приховати", L"Показати", L"Налаштувати",
    L"Перевірити оновлення…", L"Вийти"};
constexpr UINT kTaskbarCreated = 0xc126;
constexpr POINT kCursor = {210, 250};

HWND window = nullptr;
TrayLabels labels;
std::vector<std::string> actions;

struct Explorer {
  bool ready = true;
  bool registered = false;
  bool version4 = true;
  bool version_requested = false;
  bool focus_returned = false;
  UINT callback = 0;
  UINT id = 0;
  UINT_PTR timer = 0;
  HICON icon = nullptr;
  std::wstring tooltip;
} shell;
OverlayTray tray;

BOOL WINAPI Notify(DWORD op, PNOTIFYICONDATAW data) {
  CHECK(data->cbSize == sizeof(*data) && data->hWnd == window);
  if (op == NIM_ADD) {
    constexpr UINT flags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
    CHECK((data->uFlags & flags) == flags);
    CHECK(data->uID <= 0xffff && data->uCallbackMessage >= WM_USER);
    CHECK(data->hIcon && (!shell.icon || data->hIcon == shell.icon));
    shell.icon = data->hIcon;
    shell.id = data->uID;
    shell.callback = data->uCallbackMessage;
    if (!shell.ready || shell.registered) return FALSE;
    shell.registered = true;
    shell.version_requested = false;
  }
  CHECK(data->uID == shell.id);
  switch (op) {
    case NIM_ADD:
    case NIM_MODIFY:
      if (!shell.registered || !shell.ready) return FALSE;
      CHECK((data->uFlags & NIF_TIP) &&
            data->szTip[ARRAYSIZE(data->szTip) - 1] == 0);
      shell.tooltip = data->szTip;
      return TRUE;
    case NIM_SETVERSION:
      CHECK(shell.registered && data->uVersion == NOTIFYICON_VERSION_4);
      shell.version_requested = true;
      return shell.version4;
    case NIM_DELETE:
      shell.registered = false;
      return TRUE;
    case NIM_SETFOCUS:
      shell.focus_returned = true;
      return TRUE;
    default:
      CHECK(false);
      return FALSE;
  }
}

BOOL WINAPI ReleaseIcon(HICON icon) {
  CHECK(icon == shell.icon && DestroyIcon(icon));
  shell.icon = nullptr;
  return TRUE;
}
UINT WINAPI RegisterMessage(LPCWSTR name) {
  CHECK(std::wstring(name) == L"TaskbarCreated");
  return kTaskbarCreated;
}
UINT_PTR WINAPI StartTimer(HWND hwnd, UINT_PTR id, UINT ms, TIMERPROC proc) {
  CHECK(hwnd == window && id && ms == 2000 && !proc);
  shell.timer = id;
  return id;
}
BOOL WINAPI StopTimer(HWND hwnd, UINT_PTR id) {
  CHECK(hwnd == window && (!shell.timer || shell.timer == id));
  shell.timer = 0;
  return TRUE;
}

void SendEvent(UINT event, POINT point = {}, UINT id_offset = 0) {
  const UINT id = shell.id + id_offset;
  if (shell.version4) {
    tray.HandleMessage(shell.callback, MAKEWPARAM(point.x, point.y),
                       MAKELPARAM(event, id));
  } else {
    tray.HandleMessage(shell.callback, id, event);
  }
}

bool visible = true;
bool have_icon_rect = true;
HWND owner = nullptr;
HMENU popup = nullptr;
int selection = -1;
POINT anchor{};
bool ended = false;
std::function<void()> during_menu;

BOOL WINAPI Visible(HWND hwnd) {
  CHECK(hwnd == window);
  return visible;
}
HRESULT WINAPI IconRect(const NOTIFYICONIDENTIFIER* id, RECT* rect) {
  CHECK(id->cbSize == sizeof(*id) && id->hWnd == window && id->uID == shell.id);
  *rect = RECT{-310, 80, -290, 100};
  return have_icon_rect ? S_OK : E_FAIL;
}
BOOL WINAPI Cursor(LPPOINT point) {
  *point = kCursor;
  return TRUE;
}
BOOL WINAPI Foreground(HWND hwnd) {
  CHECK(hwnd != window && IsWindow(hwnd) && !IsWindowVisible(hwnd));
  owner = hwnd;
  return TRUE;
}
BOOL WINAPI End() {
  CHECK(IsMenu(popup));
  ended = true;
  return TRUE;
}

BOOL WINAPI Track(HMENU menu, UINT flags, int x, int y, HWND hwnd,
                  LPTPMPARAMS) {
  CHECK(!popup && hwnd == owner && (flags & TPM_RETURNCMD));
  popup = menu;
  anchor = POINT{x, y};
  const std::array<std::wstring, 5> expected = {
      visible ? labels.hide : labels.show, labels.configure, labels.update, L"",
      labels.exit};
  CHECK(GetMenuItemCount(menu) == static_cast<int>(expected.size()));
  for (UINT i = 0; i < expected.size(); ++i) {
    const UINT state = GetMenuState(menu, i, MF_BYPOSITION);
    CHECK(state != static_cast<UINT>(-1));
    CHECK(((state & MF_SEPARATOR) != 0) == (i == 3));
    if (i == 3) continue;
    CHECK(!(state & (MF_DISABLED | MF_GRAYED)));
    wchar_t text[256]{};
    CHECK(GetMenuStringW(menu, i, text, ARRAYSIZE(text), MF_BYPOSITION));
    CHECK(text == expected[i]);
  }
  const int command =
      selection < 0 ? 0 : static_cast<int>(GetMenuItemID(menu, selection));
  if (during_menu) during_menu();
  return command;
}
}  // namespace test

// Confine the Win32 substitutions to this translation unit. Do not link a
// second copy of overlay_tray.cpp or the real Shell notification APIs.
#define Shell_NotifyIconW test::Notify
#define Shell_NotifyIconGetRect test::IconRect
#define TrackPopupMenuEx test::Track
#define RegisterWindowMessageW test::RegisterMessage
#define SetForegroundWindow test::Foreground
#define DestroyIcon test::ReleaseIcon
#define GetCursorPos test::Cursor
#define IsWindowVisible test::Visible
#define EndMenu test::End
#define SetTimer test::StartTimer
#define KillTimer test::StopTimer
#include "../overlay_tray.cpp"
#undef KillTimer
#undef SetTimer
#undef EndMenu
#undef IsWindowVisible
#undef GetCursorPos
#undef DestroyIcon
#undef SetForegroundWindow
#undef RegisterWindowMessageW
#undef TrackPopupMenuEx
#undef Shell_NotifyIconGetRect
#undef Shell_NotifyIconW

namespace test {
bool Set(const TrayLabels& next) {
  labels = next;
  return tray.Set(window, labels,
                  [](const char* action) { actions.emplace_back(action); });
}
void ExpectAction(const char* action) {
  if (action) {
    CHECK(actions.size() == 1 && actions.front() == action);
  } else {
    CHECK(actions.empty());
  }
  actions.clear();
}
void OpenMenu(int index, const char* action, POINT expected = {-177, 325},
              POINT request = {-177, 325}) {
  selection = index;
  SendEvent(shell.version4 ? WM_CONTEXTMENU : WM_RBUTTONUP, request);
  CHECK(popup && !IsMenu(popup));
  CHECK(anchor.x == expected.x && anchor.y == expected.y);
  popup = nullptr;
  during_menu = nullptr;
  ExpectAction(action);
}
void ExpectDisposed() {
  CHECK(!shell.registered && !shell.icon && !shell.timer);
  CHECK(!IsWindow(owner));
  SendEvent(shell.version4 ? NIN_SELECT : WM_LBUTTONUP);
  tray.HandleMessage(kTaskbarCreated, 0, 0);
  CHECK(!shell.registered && !shell.timer && actions.empty());
}

void TestVersion4() {
  CHECK(Set(english));
  CHECK(shell.registered && shell.version_requested &&
        shell.tooltip == english.tooltip);
  SendEvent(WM_LBUTTONUP);
  SendEvent(WM_LBUTTONDBLCLK);
  SendEvent(WM_RBUTTONUP);
  SendEvent(NIN_SELECT, {}, 1);
  CHECK(!popup && actions.empty());
  SendEvent(NIN_SELECT);
  ExpectAction("show");
  SendEvent(NIN_KEYSELECT);
  ExpectAction("show");

  OpenMenu(0, "hide");
  visible = false;
  CHECK(Set(ukrainian) && shell.tooltip == ukrainian.tooltip);
  OpenMenu(0, "show");
  OpenMenu(1, "configure");
  during_menu = [] {
    SendEvent(WM_CONTEXTMENU);
    SendEvent(NIN_SELECT);
  };
  OpenMenu(2, "update");
  OpenMenu(4, "exit");

  OpenMenu(-1, nullptr, {-300, 90}, {-1, -1});
  CHECK(shell.focus_returned);
  have_icon_rect = false;
  OpenMenu(1, "configure", kCursor, {-1, -1});

  auto long_tip = ukrainian;
  long_tip.tooltip.assign(200, L'Я');
  CHECK(Set(long_tip));
  CHECK(shell.tooltip == long_tip.tooltip.substr(0, 127));
  tray.Dispose();
  tray.Dispose();
  ExpectDisposed();
}

void TestLegacy() {
  shell.version4 = false;
  visible = false;
  CHECK(Set(english) && shell.version_requested);
  SendEvent(NIN_SELECT);
  SendEvent(WM_CONTEXTMENU);
  SendEvent(WM_LBUTTONDBLCLK);
  SendEvent(WM_LBUTTONUP, {}, 1);
  CHECK(!popup && actions.empty());
  SendEvent(WM_LBUTTONUP);
  ExpectAction("show");
  OpenMenu(0, "show", kCursor);
  tray.Dispose();
  ExpectDisposed();
}

void TestExplorerRecovery() {
  shell.ready = false;
  CHECK(!Set(english));
  ExpectDisposed();
  shell.ready = true;
  CHECK(Set(ukrainian));

  // DPI changes can broadcast TaskbarCreated with the old icon still present.
  shell.tooltip.clear();
  CHECK(tray.HandleMessage(kTaskbarCreated, 0, 0));
  CHECK(shell.tooltip == ukrainian.tooltip && !shell.timer);

  shell.ready = shell.registered = shell.version_requested = false;
  CHECK(tray.HandleMessage(kTaskbarCreated, 0, 0));
  CHECK(shell.timer && !shell.registered);
  CHECK(!tray.HandleMessage(WM_TIMER, shell.timer + 1, 0));
  CHECK(tray.HandleMessage(WM_TIMER, shell.timer, 0));
  CHECK(shell.timer && !shell.registered);
  shell.ready = true;
  CHECK(tray.HandleMessage(WM_TIMER, shell.timer, 0));
  CHECK(shell.registered && shell.version_requested && !shell.timer);
  SendEvent(NIN_KEYSELECT);
  ExpectAction("show");

  shell.ready = shell.registered = false;
  tray.HandleMessage(kTaskbarCreated, 0, 0);
  const auto pending = shell.timer;
  CHECK(pending);
  tray.Dispose();
  shell.ready = true;
  CHECK(!tray.HandleMessage(WM_TIMER, pending, 0));
  ExpectDisposed();
}

void TestShutdownDuringMenu() {
  CHECK(Set(english));
  during_menu = [] { tray.Dispose(); };
  OpenMenu(4, nullptr);
  CHECK(ended);
  ExpectDisposed();
}
}  // namespace test

int main() {
  using namespace test;
  window = CreateWindowExW(WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, L"STATIC",
                           nullptr, WS_POPUP, 0, 0, 1, 1, nullptr, nullptr,
                           GetModuleHandleW(nullptr), nullptr);
  CHECK(window && !IsWindowVisible(window));
  for (auto run : {TestVersion4, TestLegacy, TestExplorerRecovery,
                   TestShutdownDuringMenu}) {
    shell = Explorer{};
    owner = nullptr;
    visible = have_icon_rect = true;
    run();
  }
  CHECK(DestroyWindow(window));
  std::puts(
      "PASS native tray: version 4, legacy, menus, Explorer recovery, "
      "shutdown");
}
