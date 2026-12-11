#include "flutter_window.h"

#include <dwmapi.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"

namespace {

constexpr UINT_PTR kSplashWatchdog = 0x4D44;
constexpr UINT kSplashTimeoutMs = 5000;

// Matches the immersive dark-mode attribute used by the runner window.
constexpr DWORD kImmersiveDarkMode = 20;

void PaintSplash(HWND window, const DRAWITEMSTRUCT& item) {
  BOOL dark = FALSE;
  DwmGetWindowAttribute(window, kImmersiveDarkMode, &dark, sizeof(dark));
  const COLORREF background = dark ? RGB(18, 17, 16) : RGB(244, 241, 236);
  SetDCBrushColor(item.hDC, background);
  FillRect(item.hDC, &item.rcItem,
           static_cast<HBRUSH>(GetStockObject(DC_BRUSH)));

  const int size = MulDiv(144, GetDpiForWindow(window), USER_DEFAULT_SCREEN_DPI);
  HICON icon = static_cast<HICON>(LoadImageW(
      GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      size, size, LR_DEFAULTCOLOR));
  if (icon) {
    const RECT& rect = item.rcItem;
    const int x = rect.left + (rect.right - rect.left - size) / 2;
    const int y = rect.top + (rect.bottom - rect.top - size) / 2;
    DrawIconEx(item.hDC, x, y, icon, size, size, 0, nullptr, DI_NORMAL);
    DestroyIcon(icon);
  }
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
  splash_window_ = CreateWindowExW(
      0, L"STATIC", nullptr, WS_CHILD | WS_VISIBLE | WS_DISABLED | SS_OWNERDRAW,
      0, 0, frame.right - frame.left, frame.bottom - frame.top, GetHandle(),
      nullptr, GetModuleHandle(nullptr), nullptr);
  if (splash_window_) {
    Show();
    UpdateWindow(splash_window_);
  }

  // Use the current bounds in case showing the window changed its size or DPI.
  frame = GetClientArea();
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  if (splash_window_) {
    PositionSplash();
    // Never leave the native splash covering a stalled Flutter startup.
    if (!SetTimer(GetHandle(), kSplashWatchdog, kSplashTimeoutMs, nullptr)) {
      DismissSplash();
    }
  }
  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    DismissSplash();
    Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::PositionSplash() {
  const RECT frame = GetClientArea();
  SetWindowPos(splash_window_, HWND_TOP, 0, 0, frame.right - frame.left,
               frame.bottom - frame.top, SWP_NOACTIVATE);
  InvalidateRect(splash_window_, nullptr, FALSE);
}

void FlutterWindow::DismissSplash() {
  if (splash_window_) {
    HWND splash = splash_window_;
    splash_window_ = nullptr;
    if (GetHandle()) {
      KillTimer(GetHandle(), kSplashWatchdog);
    }
    DestroyWindow(splash);
  }
}

void FlutterWindow::OnDestroy() {
  DismissSplash();
  flutter_controller_.reset();
  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (splash_window_) {
    if (message == WM_DRAWITEM) {
      const auto& item = *reinterpret_cast<const DRAWITEMSTRUCT*>(lparam);
      if (item.hwndItem == splash_window_) {
        PaintSplash(hwnd, item);
        return TRUE;
      }
    } else if (message == WM_SIZE) {
      PositionSplash();
    } else if (message == WM_TIMER && wparam == kSplashWatchdog) {
      DismissSplash();
      return 0;
    }
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
    if (message == WM_FONTCHANGE && flutter_controller_->engine()) {
      flutter_controller_->engine()->ReloadSystemFonts();
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
