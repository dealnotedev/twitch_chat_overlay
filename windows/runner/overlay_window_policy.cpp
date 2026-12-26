#include "overlay_window_policy.h"
#include "overlay_display.h"

OverlayWindowPolicy::~OverlayWindowPolicy() {
  Detach();
}

void OverlayWindowPolicy::Attach(HWND window) {
  if (window_ == window) {
    return;
  }

  Detach();
  window_ = window;
  GetWindowRect(window_, &bounds_);
  SetInteractive(false);
  SetTopmostEnabled(true);
}

void OverlayWindowPolicy::OnFirstFrame() {
  // Do not let the shortcut reveal the temporary startup bounds or bypass
  // the saved capture exclusion before Dart has restored both.
  ready_ = true;
  hotkey_registered_ =
      RegisterHotKey(window_, kInteractionHotkeyId,
                     MOD_CONTROL | MOD_SHIFT | MOD_NOREPEAT, 'O') != FALSE;
  SetVisible(visible_);
  if (interactive_ && visible_) {
    SetForegroundWindow(window_);
  }
}

void OverlayWindowPolicy::Detach() {
  if (window_ == nullptr) {
    return;
  }

  StopTopmostTimer();
  if (hotkey_registered_) {
    UnregisterHotKey(window_, kInteractionHotkeyId);
    hotkey_registered_ = false;
  }
  window_ = nullptr;
  ready_ = false;
  visible_ = true;
  excluded_from_capture_ = false;
}

bool OverlayWindowPolicy::SetExcludedFromCapture(bool excluded) {
  // Display affinity belongs to the top-level host, not the Flutter child.
  if (!SetWindowDisplayAffinity(
          window_, excluded ? WDA_EXCLUDEFROMCAPTURE : WDA_NONE)) {
    return false;
  }
  excluded_from_capture_ = excluded;
  return true;
}

void OverlayWindowPolicy::SetTopmostEnabled(bool enabled) {
  topmost_enabled_ = enabled;
  if (window_ == nullptr) {
    return;
  }

  if (enabled) {
    StartTopmostTimer();
    ForceToTop();
  } else {
    StopTopmostTimer();
    SetWindowPos(window_, HWND_NOTOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  }
}

void OverlayWindowPolicy::ForceToTop() {
  if (window_ == nullptr || !topmost_enabled_) {
    return;
  }

  SetWindowPos(window_, HWND_TOPMOST, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE |
                   SWP_NOSENDCHANGING);
}

void OverlayWindowPolicy::SetVisible(bool visible) {
  visible_ = visible;
  if (window_ == nullptr || !ready_) {
    return;
  }

  ShowWindow(window_, visible ? SW_SHOWNOACTIVATE : SW_HIDE);
  if (visible) {
    ForceToTop();
  }
}

void OverlayWindowPolicy::SetInteractive(bool interactive) {
  interactive_ = interactive;
  if (window_ == nullptr) {
    return;
  }

  LONG_PTR extended_style = GetWindowLongPtr(window_, GWL_EXSTYLE);
  if (interactive) {
    extended_style &= ~(WS_EX_TRANSPARENT | WS_EX_NOACTIVATE);
  } else {
    extended_style |= WS_EX_TRANSPARENT | WS_EX_NOACTIVATE;
  }

  SetWindowLongPtr(window_, GWL_EXSTYLE, extended_style);
  // On lock, keep the existing bounds only until Dart supplies the current
  // placement. In particular, do not jump to a stale pre-drag rectangle.
  if (interactive) {
    bounds_ = GetOverlayDesktopBounds();
  }
  SetWindowPos(window_, topmost_enabled_ ? HWND_TOPMOST : HWND_NOTOPMOST,
               bounds_.left, bounds_.top, bounds_.right - bounds_.left,
               bounds_.bottom - bounds_.top, SWP_NOACTIVATE | SWP_FRAMECHANGED);

  if (interactive) {
    SetVisible(true);
    if (ready_) {
      SetForegroundWindow(window_);
    }
  }
}

bool OverlayWindowPolicy::ApplyBounds(const RECT& bounds) {
  RECT current{};
  if (!GetWindowRect(window_, &current)) {
    return false;
  }
  // WM_WINDOWPOSCHANGING runs synchronously inside SetWindowPos.
  bounds_ = bounds;
  if (EqualRect(&current, &bounds_)) {
    return true;
  }
  if (!SetWindowPos(window_, nullptr, bounds.left, bounds.top,
                    bounds.right - bounds.left, bounds.bottom - bounds.top,
                    SWP_NOACTIVATE | SWP_NOZORDER)) {
    bounds_ = current;
    return false;
  }
  return true;
}

bool OverlayWindowPolicy::SetChatBounds(const RECT& bounds) {
  // Ignore a late response to a lock if the hotkey already reopened the editor.
  if (interactive_) {
    return true;
  }
  const RECT desktop = GetOverlayDesktopBounds();
  // A display change can invalidate a request while it is in transit. Keep
  // the chat visible until Dart resolves the placement on the new desktop.
  if (bounds.left >= desktop.left && bounds.top >= desktop.top &&
      bounds.right <= desktop.right && bounds.bottom <= desktop.bottom &&
      !IsRectEmpty(&bounds) && ApplyBounds(bounds)) {
    return true;
  }
  return ApplyBounds(desktop);
}

void OverlayWindowPolicy::RefreshDesktopBounds() {
  if (interactive_) {
    ApplyBounds(GetOverlayDesktopBounds());
  }
  // While locked, displayChanged makes Dart restore the monitor-relative
  // placement. A DPI change during SetWindowPos must not trigger a nested resize.
}

bool OverlayWindowPolicy::HandleMessage(UINT message,
                                        WPARAM wparam,
                                        LPARAM lparam,
                                        LRESULT* result,
                                        bool* interaction_changed) {
  if (window_ == nullptr) {
    return false;
  }

  if (message == WM_TIMER && wparam == kTopmostTimerId) {
    ForceToTop();
    *result = 0;
    return true;
  }

  if (message == WM_WINDOWPOSCHANGING) {
    auto* position = reinterpret_cast<WINDOWPOS*>(lparam);
    if ((position->flags & SWP_NOMOVE) == 0) {
      position->x = bounds_.left;
      position->y = bounds_.top;
    }
    if ((position->flags & SWP_NOSIZE) == 0) {
      position->cx = bounds_.right - bounds_.left;
      position->cy = bounds_.bottom - bounds_.top;
    }
    if (topmost_enabled_) {
      position->hwndInsertAfter = HWND_TOPMOST;
      position->flags &= ~SWP_NOZORDER;
    }
    position->flags |= SWP_NOACTIVATE;
    *result = 0;
    return true;
  }

  if (message == WM_HOTKEY && ready_ && wparam == kInteractionHotkeyId) {
    if (interactive_) {
      SetVisible(true);
    }
    SetInteractive(!interactive_);
    *interaction_changed = true;
    *result = 0;
    return true;
  }

  return false;
}

void OverlayWindowPolicy::StartTopmostTimer() {
  if (window_ != nullptr) {
    SetTimer(window_, kTopmostTimerId, kTopmostIntervalMs, nullptr);
  }
}

void OverlayWindowPolicy::StopTopmostTimer() {
  if (window_ != nullptr) {
    KillTimer(window_, kTopmostTimerId);
  }
}
