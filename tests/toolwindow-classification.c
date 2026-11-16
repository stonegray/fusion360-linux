/* Run under Wine in a test prefix, or the existing Fusion prefix.
 * Only creates its own off-screen windows; does not enumerate Fusion windows. */
#define WinMain fixer_daemon_main
#include "../src/toolwindow-fixer/fusion-toolwindow-fixer.c"
#undef WinMain
#include <assert.h>

static HWND popup(HWND owner, DWORD ex, int width, int height, BOOL visible)
{
    HWND w = CreateWindowExW(ex, L"STATIC", L"Fixer classification test",
                            WS_POPUP | (visible ? WS_VISIBLE : 0),
                            -10000, -10000, width, height, owner, NULL,
                            GetModuleHandleW(NULL), NULL);
    assert(w);
    return w;
}

int main(void)
{
    HWND owner = popup(NULL, 0, 1920, 1128, TRUE);
    HWND panel = popup(owner, WS_EX_LAYERED | WS_EX_TOOLWINDOW, 300, 928, TRUE);
    HWND overlay = popup(owner, WS_EX_LAYERED | WS_EX_TOOLWINDOW, 1920, 1158, TRUE);
    HWND command = popup(owner, WS_EX_TOOLWINDOW, 366, 772, TRUE);
    HWND strip = popup(owner, WS_EX_TOOLWINDOW, 300, 25, TRUE);
    HWND hidden = popup(owner, WS_EX_TOOLWINDOW, 300, 928, FALSE);
    HWND helper = popup(owner, WS_EX_TOOLWINDOW, 1, 1, TRUE);
    assert(needs_fix(panel));
    assert(!needs_fix(overlay)); /* opacity has not been set yet */
    SetLayeredWindowAttributes(overlay, 0, 128, LWA_ALPHA);
    assert(!needs_fix(overlay));
    assert(needs_fix(command));
    assert(needs_fix(strip));
    assert(!needs_fix(hidden));
    assert(!needs_fix(helper));
    assert(!needs_fix(owner));
    fix_window(panel);
    assert(GetWindowLongPtrW(panel, GWL_EXSTYLE) & WS_EX_APPWINDOW);
    assert(!(GetWindowLongPtrW(panel, GWL_STYLE) & WS_THICKFRAME));
    assert(!needs_fix(panel));
    fix_window(command);
    assert(GetWindowLongPtrW(command, GWL_STYLE) & WS_THICKFRAME);
    fix_window(strip);
    assert(!(GetWindowLongPtrW(strip, GWL_STYLE) & WS_THICKFRAME));
    DestroyWindow(panel);
    DestroyWindow(overlay);
    DestroyWindow(command);
    DestroyWindow(strip);
    DestroyWindow(hidden);
    DestroyWindow(helper);
    DestroyWindow(owner);
    puts("PASS: layered panel, modal overlay before/after opacity, command resize, strip, hidden/helper windows, idempotence");
    return 0;
}
