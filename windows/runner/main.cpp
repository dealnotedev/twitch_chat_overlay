#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // The updater holds this gate only while recovering or replacing app files.
  HANDLE update_mutex = OpenMutexW(
      SYNCHRONIZE, FALSE, L"Local\\TwitchChatOverlay.UpdateInProgress");
  if (update_mutex) {
    CloseHandle(update_mutex);
    return EXIT_FAILURE;
  }

  HANDLE single_instance_mutex =
      CreateMutex(nullptr, TRUE, L"TwitchChatOverlay_SingleInstance");
  if (GetLastError() == ERROR_ALREADY_EXISTS) {
    if (single_instance_mutex) {
      CloseHandle(single_instance_mutex);
    }
    return EXIT_FAILURE;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");
  // Keep the overlay on Skia: Impeller's GPU allocations are excessive on
  // integrated AMD graphics, where shared GPU memory consumes system RAM.
  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // Start hidden with a small surface until Dart restores the saved placement.
  Win32Window::Point origin(0, 0);
  Win32Window::Size size(640, 480);
  if (!window.Create(L"twitch_chat_overlay", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();

  if (single_instance_mutex) {
    ReleaseMutex(single_instance_mutex);
    CloseHandle(single_instance_mutex);
  }
  return EXIT_SUCCESS;
}
