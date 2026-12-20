#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Serialize startup until the first instance has a window and channel.
  HANDLE startup = CreateMutexW(nullptr, FALSE, L"Local\\org.xvgviewer.Viewer.Start");
  if (!startup) return EXIT_FAILURE;
  const DWORD wait = WaitForSingleObject(startup, 30000);
  if (wait != WAIT_OBJECT_0 && wait != WAIT_ABANDONED) {
    CloseHandle(startup);
    return EXIT_FAILURE;
  }
  HWND existing = FindWindowW(kWindowClassName, nullptr);
  if (existing) {
    ReleaseMutex(startup);
    CloseHandle(startup);
    if (IsIconic(existing)) ShowWindowAsync(existing, SW_RESTORE);
    SetForegroundWindow(existing);
    for (auto path : GetCommandLineArguments()) {
      COPYDATASTRUCT data{kOpenXvg, static_cast<DWORD>(path.size()), path.data()};
      DWORD_PTR accepted = 0;
      if (!SendMessageTimeoutW(existing, WM_COPYDATA, 0,
                               reinterpret_cast<LPARAM>(&data),
                               SMTO_ABORTIFHUNG, 10000, &accepted) || !accepted) {
        return EXIT_FAILURE;
      }
    }
    return EXIT_SUCCESS;
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"XVG Viewer", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);
  ReleaseMutex(startup);
  CloseHandle(startup);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
